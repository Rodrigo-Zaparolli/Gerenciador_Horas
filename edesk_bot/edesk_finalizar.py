"""Finish one reviewed work: Terminar, Voltar, then verify its saved status.

Never use the next-work Save action or the link that concludes a request.
"""
import json
import re
import sys


def validate_finish_request(data):
    if not isinstance(data, dict):
        raise ValueError('Pedido de finalização inválido.')
    for key in ('solicitacao', 'idTrabalho'):
        if not re.fullmatch(r'[1-9]\d{0,11}', str(data.get(key, '')).strip()):
            raise ValueError('Informe a solicitação e o número do trabalho.')
    if data.get('confirmed') is not True:
        raise ValueError('Confirme o trabalho antes de finalizar.')


def work_status(page):
    """Read the labeled status, never infer completion from an absent grid row."""
    return page.evaluate(r'''() => {
      const norm = s => (s||'').normalize('NFD').replace(/[\u0300-\u036f]/g,'').replace(/\s+/g,' ').trim().toLowerCase();
      const visible = e => e.getClientRects().length && getComputedStyle(e).visibility !== 'hidden';
      const values=[];
      for(const e of document.querySelectorAll('td,label')) {
        if(!visible(e) || norm(e.textContent).replace(/:$/,'')!=='situacao do trabalho')continue;
        const target=e.control || e.nextElementSibling;
        if(target && visible(target))values.push(norm(target.value || target.innerText));
      }
      const unique=[...new Set(values.filter(Boolean))];
      if(unique.length!==1)throw new Error('Situacao do trabalho ausente ou ambigua.');
      return unique[0];
    }''')


def completed(status):
    return status in {'concluido', 'concluida', 'finalizado', 'finalizada', 'terminado', 'terminada'}


def finish_work(page, data):
    validate_finish_request(data)
    if __package__:
        from .edesk_horas import validar_tela_trabalho
        from .edesk_mensal import action_control
        from .edesk_adv import request_identity
    else:
        from edesk_horas import validar_tela_trabalho
        from edesk_mensal import action_control
        from edesk_adv import request_identity
    number, work = str(data['solicitacao']).strip(), str(data['idTrabalho']).strip()
    if not validar_tela_trabalho(page, number, work):
        raise RuntimeError('A tela não corresponde ao trabalho escolhido. Nada foi finalizado.')
    receipt = {'ok': True, 'operation': 'finalizar', 'solicitacao': number,
               'workId': work, 'finished': True}
    if completed(work_status(page)):
        return {**receipt, 'alreadyFinished': True,
                'message': f'O trabalho {number}/{work} já está finalizado no E-Desk.'}
    original = page.url
    terminate = action_control(page, 'Terminar')
    # One mutation only. A missing receipt must never repeat Terminar automatically.
    try:
        terminate.click(timeout=15000)
        page.wait_for_url('**/TrabalhoProximo.aspx*', timeout=30000)
        request_identity(page, number)
        action_control(page, 'Voltar').click(timeout=15000)
        page.wait_for_function("() => document.readyState!=='loading' && !window.Sys?.WebForms?.PageRequestManager?.getInstance?.()?.get_isInAsyncPostBack?.()")
        page.goto(original, wait_until='domcontentloaded', timeout=30000)
        if not validar_tela_trabalho(page, number, work) or not completed(work_status(page)):
            raise RuntimeError('Situação final do trabalho não confirmada.')
    except Exception as error:
        raise RuntimeError('Não foi possível confirmar a finalização. Confira o trabalho no E-Desk antes de tentar novamente.') from error
    return {**receipt, 'alreadyFinished': False,
            'message': f'Trabalho {number}/{work} finalizado e conferido no E-Desk.'}


def main():
    from edesk_comentario import (carregar_request, obter_credenciais_edesk, obter_url,
        aguardar_login, obter_guid_da_url, acessar_minha_grid, localizar_solicitacao_validada)
    from edesk_horas import abrir_trabalho, abrir_trabalho_na_solicitacao
    from edesk_conferencia import show_works
    from config import PROFILE_DIR, HEADLESS, restore_session_cookies, save_session_cookies
    from playwright.sync_api import sync_playwright
    data = carregar_request()
    validate_finish_request(data)
    if data.get('enviar') is not True:
        raise ValueError('A finalização exige confirmação.')
    with sync_playwright() as p:
        context = p.chromium.launch_persistent_context(str(PROFILE_DIR), headless=HEADLESS, viewport=None)
        try:
            restore_session_cookies(context)
            page = context.pages[0] if context.pages else context.new_page()
            page.goto(obter_url(data), wait_until='domcontentloaded', timeout=60000)
            aguardar_login(page, credenciais=obter_credenciais_edesk(data))
            save_session_cookies(context)
            guid = obter_guid_da_url(page.url)
            if not guid:
                raise RuntimeError('Sessão do E-Desk não identificada.')
            acessar_minha_grid(page, guid)
            source, row, opened = localizar_solicitacao_validada(page, context, str(data['solicitacao']))
            selected = abrir_trabalho(source, context, row, str(data['solicitacao']), '',
                pagina_solicitacao_preaberta=opened, abrir_retroativo=False,
                somente_solicitacao=True, validar_solicitacao=show_works)
            work_page = abrir_trabalho_na_solicitacao(selected, context,
                str(data['solicitacao']), str(data['idTrabalho']))
            result = finish_work(work_page, data)
        finally:
            context.close()
    print(json.dumps(result, ensure_ascii=False), flush=True)
    return 0


if __name__ == '__main__':
    try:
        sys.exit(main())
    except Exception as error:
        print(json.dumps({'ok': False, 'operation': 'finalizar', 'message': str(error)}, ensure_ascii=False), flush=True)
        sys.exit(1)
