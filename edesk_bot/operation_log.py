"""Shared log formatting; progress and delivery receipts stay with the caller."""
import os
from pathlib import Path


def emit_log(message, prefix, path=None):
    text = str(message)
    # Decorative lines add volume without diagnostic evidence. DEBUG keeps the
    # original detail. Never suppress repeated operational or receipt messages.
    if os.environ.get('EDESK_LOG_LEVEL', 'INFO').upper() != 'DEBUG':
        stripped = text.strip()
        if not stripped or set(stripped) <= set('=-*_# '):
            return
    line = f'{prefix} {text}'
    print(line, flush=True)
    if path is not None:
        try:
            with Path(path).open('a', encoding='utf-8') as stream:
                stream.write(line + '\n')
        except OSError:
            pass  # Logging failure cannot cause a repeated delivery.


def log_ignored_exception(log, context, exc, seen):
    """Log a tolerated exception once per context and error.

    Polling loops swallow transient failures on purpose; reporting each
    repetition would bury the log, but silence hides real regressions.
    """
    key = (context, type(exc).__name__, str(exc)[:120])
    if key in seen:
        return
    seen.add(key)
    log(f"Exceção tolerada em {context}: {type(exc).__name__}: {str(exc)[:200]}")
