"""Create one reviewed monthly work; never borrow another attendant's work."""
import json
import re
import sys
import time
from urllib.parse import urlsplit
if __package__:
    from .edesk_adv import (control, choose_lookup, request_identity, save_and_confirm_work)
else:
    from edesk_adv import (control, choose_lookup, request_identity, save_and_confirm_work)

def read_request_metadata(*args, **kwargs):
    # Validation runs inside the HTTP server. Browser/config imports belong
    # exclusively to the spawned automation process, not package validation.
    from edesk_conferencia import read_request_metadata as read
    return read(*args, **kwargs)


GROUP = 'FLUXO INVESTIMENTO ATENDIMENTO'
TEAM = 'Consultoria Promob'
ACTIVITIES = (
 'PS - Apoio comercial', 'PS - Apoio outras áreas', 'PS - Atividades Internas',
 'PS - Deslocamento não cobrado (DN)', 'PS - Investimento (Inteligência Artificial)',
 'PS - Investimento Estratégica/Novos Serv./Produto',
 'PS - Investimento Limitação de Produto', 'PS - Investimento Projeto Corporativo',
 'PS - Investimento Serviços / Retrabalho', 'PS - Mercado Externo - Distribuidores',
 'PS - Reuniões não cobráveis', 'PS - Treinamentos internos',
)


def validate_monthly_request(data):
    if not isinstance(data, dict) or not re.fullmatch(r'\d{1,12}', str(data.get('solicitacao', ''))):
        raise ValueError('Informe a solicitação interna do mês.')
    if data.get('activity') not in ACTIVITIES:
        raise ValueError('Escolha uma atividade do fluxo de investimento.')
    for key, limit in [('attendant', 150), ('subject', 200), ('description', 10000)]:
        value = data.get(key)
        if not isinstance(value, str) or not value.strip() or len(value) > limit:
            raise ValueError('Confira atendente, assunto e detalhamento.')
    if data.get('confirmed') is not True or data.get('enviar') is not True:
        raise ValueError('Revise e confirme a criação do trabalho mensal.')


def _find_action_control(page, label, scope=None):
    """Select one visible native action, regardless of ASP.NET rendering type."""
    container = scope if scope is not None else page.locator('body')
    selector = 'button,a,input[type=submit],input[type=button],input[type=image],[role=button]'
    matches = container.evaluate(r"""(root,args) => {
      const norm=s=>(s||'').normalize('NFD').replace(/[\u0300-\u036f]/g,'')
        .toLowerCase().replace(/[^a-z0-9]/g,'');
      const controls=[...root.querySelectorAll(args.selector)];
      return controls.flatMap((e,i)=>{
        if(!e.getClientRects().length||getComputedStyle(e).visibility==='hidden'
           ||e.matches(':disabled')||e.getAttribute('aria-disabled')==='true')return [];
        const names=[e.textContent,e.getAttribute('value'),e.getAttribute('aria-label'),
          e.getAttribute('title'),e.getAttribute('alt'),
          ...[...e.querySelectorAll('img')].flatMap(n=>[n.alt,n.title])];
        if(!names.some(n=>norm(n)===norm(args.label)))return [];
        // A nested element with role=button is still the same clickable action.
        if(controls.some(p=>p!==e&&p.contains(e)&&
           [p.textContent,p.getAttribute('aria-label'),p.title].some(n=>norm(n)===norm(args.label))))return [];
        return [i];
      });
    }""", {'selector': selector, 'label': label})
    if not matches:
        return None
    if len(matches) != 1:
        raise RuntimeError(f'O controle {label} não foi identificado de forma única. Nada foi salvo.')
    return container.locator(selector).nth(matches[0])


def action_control(page, label, scope=None, timeout=15000):
    """Wait for the actual ASP.NET action after a filter postback, never click twice."""
    deadline = time.monotonic() + timeout / 1000
    while True:
        page.wait_for_function("""() => document.readyState!=='loading'
          && !window.Sys?.WebForms?.PageRequestManager?.getInstance?.()?.get_isInAsyncPostBack?.()""",
          timeout=max(1, int((deadline-time.monotonic())*1000)))
        found = _find_action_control(page, label, scope)
        if found is not None:
            return found
        if time.monotonic() >= deadline:
            raise RuntimeError(f'O controle {label} nao ficou disponivel na tela de trabalhos. Nada foi salvo.')
        page.wait_for_timeout(150)


def show_monthly_works(page):
    """An empty attendant grid is valid when preparing a new monthly work."""
    page.wait_for_load_state('domcontentloaded', timeout=15000)
    tabs = page.locator('div.rtsLevel1 a.rtsLink').filter(
        has_text=re.compile(r'^\s*Trabalhos\s*(?:\(\d+\))?\s*$', re.I))
    visible = [tab for tab in tabs.all() if tab.is_visible()]
    if not visible:
        visible = [tab for tab in page.get_by_text(
            re.compile(r'^\s*Trabalhos\s*(?:\(\d+\))?\s*$', re.I)).all() if tab.is_visible()]
    if len(visible) != 1:
        raise RuntimeError('A aba Trabalhos não foi identificada. Nada foi salvo.')
    visible[0].click(timeout=15000)
    page.wait_for_function("""() => document.readyState!=='loading'
      && !window.Sys?.WebForms?.PageRequestManager?.getInstance?.()?.get_isInAsyncPostBack?.()""", timeout=15000)
    action_control(page, 'Inserir')


def existing_monthly_work(page, data):
    """Read every work for this attendant, including completed ones."""
    show_monthly_works(page)
    # Selecting the exact attendant prevents taking a colleague's monthly work.
    states = [item for item in page.locator('select').all() if item.is_visible()
              and 'Todas as situações' in item.locator('option').all_text_contents()]
    if len(states) != 1:
        raise RuntimeError('Não foi possível conferir todas as situações. Nada foi salvo.')
    states[0].select_option(label='Todas as situações')
    page.wait_for_function("() => !window.Sys?.WebForms?.PageRequestManager?.getInstance?.()?.get_isInAsyncPostBack?.()")
    # Inspect the grid without opening the attendant lookup before Inserir.
    current_attendant = control(page, 'Atendente').input_value().strip()
    if current_attendant and current_attendant != data['attendant'].strip():
        clear_previous_group(page, 'Atendente', '')
    panel = page.locator('#cph1_rpvTrabalhos')
    locate = action_control(page, 'Localizar',
        panel if panel.count() == 1 and panel.is_visible() else None)
    locate.click()
    page.wait_for_function("""() => document.readyState!=='loading'
      && !window.Sys?.WebForms?.PageRequestManager?.getInstance?.()?.get_isInAsyncPostBack?.()""")
    table = page.locator('#cph1_gvwTra')
    if not table.count() or not table.is_visible():
        # ASP.NET may omit an empty GridView. Only its empty-state message proves absence.
        if page.get_by_text(re.compile(r'nenhum.*(?:trabalho|registro)|não.*(?:trabalhos|registros).*encontrad', re.I)).count():
            return None
        # A blank grid is the state shown in the video after filtering the attendant.
        # Verify the selected attendant and the explicit zero in Trabalhos (0).
        if page.get_by_text(re.compile(r'^Trabalhos\s*\(0\)$')).count():
            return None
        panel = page.locator('#cph1_rpvTrabalhos')
        grid = page.get_by_role('radio', name=re.compile(r'^Grid$', re.I))
        if (panel.count() == 1 and panel.is_visible() and grid.count() == 1
                and grid.is_checked() and control(page, 'Atendente').input_value().strip() == data['attendant'].strip()
                and states[0].input_value() == states[0].locator('option').filter(has_text='Todas as situações').get_attribute('value')):
            return None
        raise RuntimeError('Não foi possível comprovar se já existe trabalho seu. Nada foi salvo.')
    if table.locator('a[href*="Page$"],.rgPager').count():
        raise RuntimeError('A lista está paginada. Confira os trabalhos antes de cadastrar.')
    rows = table.evaluate(r"""table => {
      const norm=s=>(s||'').normalize('NFD').replace(/[\u0300-\u036f]/g,'').toLowerCase().replace(/[^a-z0-9]/g,'');
      const rows=[...table.rows].filter(r=>r.closest('table')===table&&r.getClientRects().length);
      const header=rows.find(r=>[...r.cells].some(c=>norm(c.innerText)==='tipodetrabalho'));
      if(!header)throw Error('Cabeçalho da tabela de trabalhos ausente.');
      const labels=[...header.cells].map(c=>norm(c.innerText));
      const col=name=>{const p=labels.map((s,i)=>s===name?i:-1).filter(i=>i>=0);
        if(p.length!==1)throw Error('Coluna de trabalho ambígua: '+name);return p[0]};
      const type=col('tipodetrabalho'),team=col('equipedetrabalho'),attendant=col('atendente'),subject=col('assunto');
      return rows.filter(r=>r!==header&&r.cells.length===header.cells.length).flatMap(r=>{
        const ids=[...r.cells].filter((c,i)=>['','id','numero','n'].includes(labels[i]))
           .map(c=>c.innerText.trim()).filter(v=>/^\d+$/.test(v));
        if(!ids.length)return [];
        if(new Set(ids).size!==1)throw Error('ID real de trabalho ambíguo; Ordem não será utilizada.');
        const text=i=>r.cells[i].innerText.trim();
        return [{id:ids[0],type:text(type),team:text(team),attendant:text(attendant),subject:text(subject)}];
      });
    }""")
    matches = [r for r in rows if r['type'] == data['activity'] and r['team'] == TEAM
               and r['attendant'] == data['attendant'].strip()]
    if len(matches) > 1:
        raise RuntimeError('Existe mais de um trabalho seu dessa atividade. Confira no E-Desk; nada foi salvo.')
    return matches[0]['id'] if matches else None


def clear_previous_group(page, label='Grupo de Tipos de Trabalho', expected=GROUP):
    """The recorded form starts with the implantation group; clear its lookup."""
    field = control(page, label)
    actual = field.evaluate('(e)=>e.tagName==="SELECT"?e.selectedOptions[0]?.textContent:e.value')
    if not actual or actual.strip() == expected or field.evaluate('(e)=>e.tagName') == 'SELECT':
        return
    actions = []
    for item in field.locator('xpath=ancestor::td[1]').locator('input[type=image],a,button,img').all():
        if not item.is_visible():
            continue
        signature = item.evaluate("""e=>[e,...e.querySelectorAll('img')].map(n=>
          ['id','title','alt','src','onclick','href'].map(a=>n.getAttribute(a)||'').join(' ')).join(' ')""")
        if re.search(r'limp|clear|borracha|delete|del|remove|eras|apagar|excluir', signature, re.I):
            if not item.evaluate("e=>e.tagName==='IMG'&&!!e.closest('a,button')"):
                actions.append(item)
    if len(actions) == 1:
        actions[0].click()
        page.wait_for_function("""() => !window.Sys?.WebForms?.PageRequestManager?.getInstance?.()?.get_isInAsyncPostBack?.()""")
        if control(page, label).input_value().strip():
            raise RuntimeError(f'O campo {label} não ficou vazio. Nada foi salvo.')
    elif field.is_editable() and not field.locator('xpath=ancestor::td[1]').locator('input[type=hidden]').count():
        field.fill('')
        field.press('Tab')
    else:
        raise RuntimeError(f'Não foi possível limpar o campo {label}. Nada foi salvo.')


def create_monthly_work(page, data):
    validate_monthly_request(data)
    number = str(data['solicitacao'])
    request_identity(page, number)
    metadata = read_request_metadata(page, number)
    if not re.search(r'atividades\s+internas', metadata.get('requestTitle', ''), re.I):
        raise RuntimeError('A solicitação não foi reconhecida como Atividades Internas. Nada foi salvo.')
    existing = existing_monthly_work(page, data)
    if existing:
        return receipt(data, existing, metadata, True)
    request_url = page.url
    if not urlsplit(request_url).path.casefold().endswith('/solicitacao.aspx'):
        raise RuntimeError('Abra o Inserir dentro da solicitacao mensal. Nada foi salvo.')
    action_control(page, 'Inserir').click()
    page.wait_for_url('**/TrabalhoProximo.aspx*', timeout=15000)
    request_identity(page, number)
    fields = [('Grupo de Tipos de Trabalho', GROUP), ('Tipo de Trabalho', data['activity']),
              ('Equipe de Trabalho', TEAM), ('Atendente', data['attendant'].strip())]
    clear_previous_group(page)
    for label, value in fields:
        choose_lookup(page, label, value)
    clear_previous_group(page, 'Motivo de Retrabalho', '')
    control(page, 'Assunto do trabalho').fill(data['subject'].strip())
    control(page, 'Detalhamento do trabalho').fill(data['description'].strip())
    request_identity(page, number)
    for label, value in fields:
        actual = control(page, label).evaluate('(e)=>e.tagName==="SELECT"?e.selectedOptions[0]?.textContent:e.value')
        if (actual or '').strip() != value:
            raise RuntimeError('Os campos do trabalho mudaram. Nada foi salvo.')
    for label, key in [('Assunto do trabalho', 'subject'), ('Detalhamento do trabalho', 'description')]:
        if control(page, label).input_value().strip() != data[key].strip():
            raise RuntimeError('O assunto ou detalhamento mudou. Nada foi salvo.')
    if control(page, 'Motivo de Retrabalho').input_value().strip():
        raise RuntimeError('O Motivo de Retrabalho deve ficar em branco. Nada foi salvo.')
    save = action_control(page, 'Salvar')
    # Once Save starts, failure is uncertain. The caller must not automatically retry.
    with page.expect_response(lambda r: r.request.method == 'POST'
            and '/Portal/TrabalhoProximo.aspx' in r.url, timeout=45000) as saved:
        save_and_confirm_work(page, save)
    saved.value.body()
    page.goto(request_url, wait_until='domcontentloaded', timeout=30000)
    request_identity(page, number)
    work = existing_monthly_work(page, data)
    if not work:
        raise RuntimeError('Salvar foi acionado, mas o trabalho não foi confirmado. Confira o E-Desk antes de repetir.')
    return receipt(data, work, metadata, False)


def receipt(data, work, metadata, existing):
    return {'ok': True, 'operation': 'mensal', 'solicitacao': str(data['solicitacao']),
            'workId': work, 'activity': data['activity'], 'attendant': data['attendant'].strip(),
            'alreadyExists': existing, **metadata,
            'message': ('Trabalho já existente localizado' if existing else 'Trabalho mensal criado')
                       + f" e confirmado no E-Desk: {data['solicitacao']}/{work}."}


def main():
    from edesk_comentario import (carregar_request, obter_credenciais_edesk, obter_url,
        aguardar_login, obter_guid_da_url, acessar_minha_grid, localizar_solicitacao_validada)
    from edesk_horas import abrir_trabalho
    from config import PROFILE_DIR, HEADLESS, restore_session_cookies, save_session_cookies
    from playwright.sync_api import sync_playwright
    data = carregar_request()
    validate_monthly_request(data)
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
                raise RuntimeError('Sessão E-Desk não identificada.')
            acessar_minha_grid(page, guid)
            source, row, opened = localizar_solicitacao_validada(page, context, str(data['solicitacao']))
            selected = abrir_trabalho(source, context, row, str(data['solicitacao']), '',
                pagina_solicitacao_preaberta=opened, abrir_retroativo=False,
                somente_solicitacao=True, validar_solicitacao=show_monthly_works)
            result = create_monthly_work(selected, data)
        finally:
            context.close()
    print(json.dumps(result, ensure_ascii=False), flush=True)
    return 0


if __name__ == '__main__':
    try:
        sys.exit(main())
    except Exception as error:
        print(json.dumps({'ok': False, 'operation': 'mensal', 'message': str(error)}, ensure_ascii=False), flush=True)
        sys.exit(1)
