"""Keep the local batch browser in a dedicated process, isolated by account/profile.

Each job retains the existing script's receipts. No automatic job replay occurs.
"""
import atexit
import contextlib
import io
import multiprocessing
import os
from pathlib import Path
import runpy
import signal
import subprocess
import sys
import traceback


def _worker(connection):
    if os.name != 'nt':
        os.setsid()
    browser = playwright = previous_keeper = None
    try:
        while connection.poll(120):
            job = connection.recv()
            if job is None:
                break
            script, request_file, environment = job
            output, errors = io.StringIO(), io.StringIO()
            code = 0
            with contextlib.redirect_stdout(output), contextlib.redirect_stderr(errors):
                try:
                    os.environ.clear()
                    os.environ.update(environment)
                    bot = str(Path(script).parent.resolve())
                    if bot not in sys.path:
                        sys.path.insert(0, bot)
                    # Request files and progress paths change for every comment.
                    for name, module in list(sys.modules.items()):
                        location = getattr(module, '__file__', None)
                        if location and Path(location).resolve().parent == Path(bot):
                            sys.modules.pop(name, None)
                    if browser is None:
                        from playwright.sync_api import sync_playwright
                        playwright = sync_playwright().start()
                        browser = playwright.chromium.launch_persistent_context(
                            user_data_dir=environment['EDESK_PROFILE_DIR'],
                            headless=False, args=['--start-maximized'], viewport=None)
                    keeper = browser.new_page()
                    if previous_keeper is not None and not previous_keeper.is_closed():
                        previous_keeper.close()
                    previous_keeper = keeper
                    sys.argv = [script, request_file]
                    runpy.run_path(script, run_name='__main__', init_globals={
                        '_EDESK_BATCH_BROWSER': (playwright, browser),
                        '_EDESK_BATCH_KEEPER': keeper})
                except SystemExit as error:
                    code = error.code if isinstance(error.code, int) else 1
                except BaseException:
                    code = 1
                    traceback.print_exc()
            # Only one result per accepted job. On failure the caller stops the batch.
            connection.send((code, output.getvalue(), errors.getvalue()))
    except (EOFError, BrokenPipeError):
        pass
    finally:
        if browser is not None:
            try:
                browser.close()
            except Exception:
                pass
        if playwright is not None:
            playwright.stop()
        connection.close()


class BatchProcess:
    def __init__(self, owner):
        self.owner = owner
        self.pid = owner.process.pid
        self.returncode = None

    def communicate(self, timeout=None):
        if not self.owner.connection.poll(timeout):
            raise subprocess.TimeoutExpired('comment-batch', timeout)
        try:
            self.returncode, output, errors = self.owner.connection.recv()
        except (EOFError, OSError):
            self.returncode, output, errors = -1, '', 'Batch worker disconnected; do not replay automatically.'
        return output, errors


class BrowserWorker:
    def __init__(self, key):
        self.key = key
        parent, child = multiprocessing.get_context('spawn').Pipe()
        self.connection = parent
        self.process = multiprocessing.get_context('spawn').Process(target=_worker, args=(child,), daemon=True)
        self.process.start()
        child.close()

    def stop(self):
        try:
            self.connection.send(None)
        except (BrokenPipeError, OSError):
            pass
        self.process.join(5)
        if self.process.is_alive():
            if os.name == 'nt':
                subprocess.run(['taskkill', '/PID', str(self.process.pid), '/T', '/F'],
                               stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                               creationflags=subprocess.CREATE_NO_WINDOW)
            else:
                os.killpg(self.process.pid, signal.SIGKILL)
            self.process.join(5)
        self.connection.close()


_current = None


def stop():
    global _current
    if _current is not None:
        _current.stop()
        _current = None


def start(uid, script, request_file, environment):
    global _current
    key = (uid, environment['EDESK_PROFILE_DIR'])
    if _current is not None and (_current.key != key or not _current.process.is_alive()):
        stop()
    if _current is None:
        _current = BrowserWorker(key)
    _current.connection.send((str(script), str(request_file), environment))
    return BatchProcess(_current)


atexit.register(stop)


def finish(uid):
    """Close only the browser owned by the authenticated account."""
    if _current is None or _current.key[0] != uid:
        return False
    stop()
    return True
