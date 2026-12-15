"""User-operated E-Desk viewer, isolated from automation's browser profile.

Only navigation is automated. No business field is filled or saved. The viewer
stays open after the HTTP response, without holding the automation lock.
"""
import atexit
import contextlib
import io
import json
import multiprocessing
import os
from pathlib import Path
import re
import signal
import subprocess
import sys


def validate_request(data):
    if not isinstance(data, dict) or not re.fullmatch(r'\d{1,12}', str(data.get('solicitacao', ''))):
        raise ValueError('Informe um ID de solicitacao valido.')
    if data.get('enviar') is not False:
        raise ValueError('Abrir solicitacao permite somente navegacao, sem envio.')
    return str(data['solicitacao'])


def navigate(context, data):
    """Search with the current session; never navigate to a saved opaque URL."""
    number = validate_request(data)
    from edesk_comentario import aguardar_login, obter_credenciais_edesk
    from edesk_horas import (obter_guid_da_url, acessar_minha_grid,
                             localizar_solicitacao, abrir_trabalho)
    from edesk_conferencia import protect_read_only, read_request_title
    page = context.new_page()
    context.route('**/*', protect_read_only)
    try:
        page.goto('https://promob.e-desk.com.br/', wait_until='domcontentloaded', timeout=60000)
        aguardar_login(page, credenciais=obter_credenciais_edesk(data))
        guid = obter_guid_da_url(page.url)
        if not guid:
            raise RuntimeError('Session not identified')
        acessar_minha_grid(page, guid)
        grid, row, opened = localizar_solicitacao(page, context, number)
        destination = abrir_trabalho(grid, context, row, number, '',
            pagina_solicitacao_preaberta=opened, abrir_retroativo=False,
            somente_solicitacao=True,
            validar_solicitacao=lambda candidate: read_request_title(candidate, number))
        # Verify again before reporting success; another request is not success.
        read_request_title(destination, number)
        destination.bring_to_front()
        return {'confirmed': True, 'solicitacao': number,
                'message': 'Solicitacao localizada e aberta no E-Desk.'}
    finally:
        # After hand-off the user may operate the page normally. This is not a
        # restriction of the user's browser, only of automated navigation.
        context.unroute('**/*', protect_read_only)


def _worker(connection, profile):
    if os.name != 'nt':
        os.setsid()
    browser = playwright = None
    try:
        bot = str(Path(__file__).resolve().parents[1] / 'edesk_bot')
        sys.path.insert(0, bot)
        os.environ['EDESK_PROFILE_DIR'] = str(profile) + '-viewer'
        os.environ['EDESK_HEADLESS'] = 'false'
        # Suppress legacy scripts' URL/credential diagnostics in server output.
        with contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
            from playwright.sync_api import sync_playwright
            playwright = sync_playwright().start()
            browser = playwright.chromium.launch_persistent_context(
                os.environ['EDESK_PROFILE_DIR'], headless=False,
                args=['--start-maximized'], viewport=None)
            from config import restore_session_cookies, save_session_cookies
            restore_session_cookies(browser)
            if not (Path(os.environ['EDESK_PROFILE_DIR']) / 'session-cookies.json').exists():
                cookies = Path(profile) / 'session-cookies.json'
                if cookies.is_file():
                    try:
                        browser.add_cookies(json.loads(cookies.read_text(encoding='utf-8')))
                    except (ValueError, OSError):
                        pass  # Normal login remains available.
        while True:
            if connection.poll(.25):
                data = connection.recv()
                if data is None:
                    break
                try:
                    with contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
                        result = navigate(browser, data)
                        save_session_cookies(browser)
                    connection.send(result)
                except Exception:
                    connection.send({'confirmed': False,
                        'message': 'Nao foi possivel localizar a solicitacao. Confira o login e o acesso na janela do E-Desk e tente novamente.'})
                finally:
                    data = None
            # Pump Playwright events while idle; no page refresh or polling HTTP.
            pages = browser.pages
            if not pages:
                break
            pages[0].wait_for_timeout(100)
    except (EOFError, OSError):
        pass
    except Exception:
        try:
            connection.send({'confirmed': False, 'message':
                'Nao foi possivel iniciar o navegador. Confira a instalacao da integracao.'})
        except (EOFError, OSError):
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


_current = None


def stop():
    global _current
    if _current is None:
        return
    _, process, connection = _current
    try:
        connection.send(None)
    except (OSError, EOFError):
        pass
    process.join(5)
    if process.is_alive():
        # Only terminate the tree owned by this viewer, never other browsers.
        if os.name == 'nt':
            subprocess.run(['taskkill', '/PID', str(process.pid), '/T', '/F'],
                stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                creationflags=subprocess.CREATE_NO_WINDOW)
        else:
            os.killpg(process.pid, signal.SIGKILL)
        process.join(5)
    connection.close()
    _current = None


def execute(uid, profile, data):
    """Called only under the server's automation lock and verified account."""
    global _current
    validate_request(data)
    key = (uid, profile)
    if _current is not None and (_current[0] != key or not _current[1].is_alive()):
        stop()
    if _current is None:
        ctx = multiprocessing.get_context('spawn')
        parent, child = ctx.Pipe()
        process = ctx.Process(target=_worker, args=(child, profile), daemon=True)
        process.start()
        child.close()
        _current = (key, process, parent)
    connection = _current[2]
    try:
        connection.send(data)
        if not connection.poll(180):
            raise TimeoutError('A abertura demorou demais. Confira a janela do E-Desk antes de tentar novamente.')
        return connection.recv()
    except (TimeoutError, OSError, EOFError):
        stop()
        raise


atexit.register(stop)
