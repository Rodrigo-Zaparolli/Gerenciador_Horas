"""Verificacao de saude da automacao do E-Desk: SOMENTE CONSULTA.

Abre a sessao como os demais scripts de leitura, chega na Minha Grid e confere se os
elementos de edesk_bot/screen_map.py (tela 'grid') ainda existem. Nao preenche campos,
nao clica, nao grava e bloqueia qualquer requisicao de escrita (protect_read_only).

Uso (mesmo formato dos outros scripts): edesk_saude.py request.json
O request.json precisa de {"url": "...", "edeskCredenciais": {...}, "enviar": false}.

Saida (JSON, sem GUID, cookies ou credenciais):
  {"ok": true|false, "operation": "saude", "screens": {"grid": {"present": [...], "missing": [...]}}}
Codigo de saida: 0 tudo presente, 2 elementos ausentes, 1 falha ao abrir a sessao.
"""
import json
import sys

import screen_map


def check_screens(page, names=None):
    """Confere os elementos de cada tela. `page` so precisa de page.locator(sel).count()."""
    result = {}
    for name in names or screen_map.SELF_CONTAINED:
        present, missing = [], []
        for selector in screen_map.SCREENS[name]['elements']:
            try:
                found = page.locator(selector).count() > 0
            except Exception:
                found = False
            (present if found else missing).append(selector)
        result[name] = {'title': screen_map.SCREENS[name]['title'], 'present': present, 'missing': missing}
    return result


def summarize(screens):
    return all(not screen['missing'] for screen in screens.values())


def main():
    from edesk_comentario import (carregar_request, obter_credenciais_edesk, obter_url,
                                 aguardar_login, obter_guid_da_url, acessar_minha_grid)
    from config import PROFILE_DIR, HEADLESS, restore_session_cookies, save_session_cookies
    from edesk_conferencia import protect_read_only
    from playwright.sync_api import sync_playwright
    data = carregar_request()
    if data.get('enviar') is not False:
        raise ValueError('A verificacao de saude permite apenas consulta.')
    with sync_playwright() as p:
        context = p.chromium.launch_persistent_context(str(PROFILE_DIR), headless=HEADLESS, viewport=None)
        try:
            context.route('**/*', protect_read_only)
            restore_session_cookies(context)
            page = context.pages[0] if context.pages else context.new_page()
            page.goto(obter_url(data), wait_until='domcontentloaded', timeout=60000)
            aguardar_login(page, credenciais=obter_credenciais_edesk(data))
            guid = obter_guid_da_url(page.url)
            if not guid:
                raise RuntimeError('Sessao nao identificada.')
            save_session_cookies(context)
            try:
                acessar_minha_grid(page, guid)
            except RuntimeError:
                pass  # A tela nao ficou pronta: a conferencia abaixo diz quais elementos faltam.
            screens = check_screens(page)
        finally:
            context.close()
    ok = summarize(screens)
    print(json.dumps({'ok': ok, 'operation': 'saude', 'screens': screens}, ensure_ascii=False), flush=True)
    return 0 if ok else 2


if __name__ == '__main__':
    try:
        sys.exit(main())
    except Exception:
        print(json.dumps({'ok': False, 'operation': 'saude',
                          'message': 'Nao foi possivel verificar o E-Desk. Confira a integracao e o login.'},
                         ensure_ascii=False), flush=True)
        sys.exit(1)
