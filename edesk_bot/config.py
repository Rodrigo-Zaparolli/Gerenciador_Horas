import os
from pathlib import Path

_DATA_DIR = Path(
    os.environ.get("EDESK_DATA_DIR") or Path(__file__).resolve().parent
).resolve()

EDESK_URL = "https://promob.e-desk.com.br"

PROFILE_DIR = Path(os.environ.get("EDESK_PROFILE_DIR") or _DATA_DIR / "perfil").resolve()
SCREENSHOTS_DIR = _DATA_DIR / "screenshots"
LOGS_DIR = _DATA_DIR / "logs"
HEADLESS = os.environ.get("EDESK_HEADLESS", "").lower() in {
    "1",
    "true",
    "yes",
}

COMENTARIO_TIPOS = {
    "Interno": "0",
    "Externo": "1",
    "Padrão": "3",
    "Padrão (Interno)": "4",
}

def restore_session_cookies(context):
    if not os.environ.get('EDESK_PROFILE_DIR'):
        return
    import json
    try:
        path = PROFILE_DIR / 'session-cookies.json'
        if path.exists():
            context.add_cookies(json.loads(path.read_text(encoding='utf-8')))
    except Exception:
        pass  # An unavailable session falls back to normal authentication.


def save_session_cookies(context):
    if not os.environ.get('EDESK_PROFILE_DIR'):
        return
    import json
    try:
        path = PROFILE_DIR / 'session-cookies.json'
        temporary = path.with_suffix('.tmp')
        temporary.write_text(json.dumps(context.cookies()), encoding='utf-8')
        temporary.chmod(0o600)
        temporary.replace(path)
    except Exception:
        pass  # Session caching cannot change delivery confirmation.


class AuthenticationSessionError(RuntimeError):
    """Public diagnostic without authentication URLs, cookies or tokens."""
    def __init__(self, code, message):
        super().__init__(message)
        self.code = code


def check_authentication_page(page, recovered=False):
    """Recover one rejected Promob session, only before any business action."""
    from urllib.parse import urlsplit
    import re
    if page.is_closed():
        raise AuthenticationSessionError('auth_window_closed',
            'A janela de autenticacao foi fechada. A consulta foi interrompida; tente novamente.')
    host = (urlsplit(page.url).hostname or '').lower()
    if host not in {'promobid.promob.com', 'identity.promob.com'}:
        return recovered
    rejected = page.evaluate("""() => {
      const text = document.body?.innerText || '';
      return /ID4028|ID1014|EncryptedTokenDecryptionFailedException/.test(text);
    }""")
    if rejected is not True:
        return recovered
    if recovered:
        raise AuthenticationSessionError('auth_session_rejected',
            'O Promob ID rejeitou novamente a autenticacao. Entre no E-Desk e tente a consulta outra vez.')
    # Clear only this automation profile's Promob identity cookies. Other sites,
    # Firebase login, project links and delivery receipts are not touched.
    page.context.clear_cookies(domain=re.compile(r'^(?:\.)?(?:promobid\.promob\.com|identity\.promob\.com)$', re.I))
    save_session_cookies(page.context)
    page.goto(EDESK_URL, wait_until='domcontentloaded', timeout=60000)
    return True
