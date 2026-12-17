"""Read-only work inspection. Never fill a work field or invoke Save."""
import json
import re
import sys
import time
import uuid
from urllib.parse import parse_qs

from config import HEADLESS, PROFILE_DIR, restore_session_cookies, save_session_cookies
from send_progress import completed, stage


def mutation_request(request):
    if request.method != 'POST':
        return False
    data = parse_qs(request.post_data or '', keep_blank_values=True)
    commands = list(data) + data.get('__EVENTTARGET', []) + data.get('__EVENTARGUMENT', [])
    return any(re.search(r'btatu|btsalv|btexc|btdelete|salvar|excluir|gravar|(?:^|\$)save(?:$|\$)', item, re.I)
               for item in commands)


def protect_read_only(route):
    if mutation_request(route.request):
        route.abort('blockedbyclient')
    else:
        route.fallback()


READ_FIELDS = r'''() => {
  const visible=e=>e&&e.getClientRects().length&&getComputedStyle(e).visibility!=='hidden';
  const norm=s=>(s||'').normalize('NFD').replace(/[\u0300-\u036f]/g,'').toLowerCase().replace(/[^a-z0-9%]/g,'');
  const aliases={name:['trabalho','nomedotrabalho','descricao','descricaodotrabalho','atividade'],
    phase:['fase','fasedotrabalho'],
    status:['situacao','situacaodotrabalho','status','statusdotrabalho'],
    start:['inicioajustado','datadeinicioajustada','datainicialajustada','inicioprevisto','datainicialprevista'],
    end:['terminoajustado','datafinalajustada','datadeterminoajustada','terminoprevisto','datafinalprevista'],
    percentage:['%realizado','percentualrealizado','percentualdeconclusao'],
    estimatedHours:['horasprevistas','horasestimadas','tempoprevisto','tempoestimado','horasprevistashhmm','horasestimadashhmm','tempoprevistohhmm','tempoestimadohhmm'],
    leader:['lider','liderdoprojeto','liderprojeto'],
    serviceType:['tipodeservico','servico','produto'],client:['cliente','empresa','razaosocial','nomedocliente','clienteempresa']};
  const values={};
  for(const [field,labels] of Object.entries(aliases)){
    const found=new Set();
    for(const label of document.querySelectorAll('label,td,span')){
      if(!visible(label)||!labels.includes(norm(label.textContent)))continue;
      const controls=new Set();
      if(label.htmlFor)controls.add(document.getElementById(label.htmlFor));
      const cell=label.closest('td');
      if(cell?.nextElementSibling)controls.add(cell.nextElementSibling);
      if(label.parentElement&&!['BODY','TABLE','TR'].includes(label.parentElement.tagName))
        for(const e of label.parentElement.querySelectorAll('input,select,textarea'))controls.add(e);
      for(const e of controls){
        if(!visible(e))continue;
        const inputs=e.matches('input,select,textarea')?[e]:[...e.querySelectorAll('input,select,textarea')].filter(visible);
        for(const item of inputs){
          const value=item.tagName==='SELECT'?item.selectedOptions[0]?.textContent:item.value;
          if(value?.trim())found.add(value.trim());
        }
        if(!inputs.length&&e.textContent.trim())found.add(e.textContent.trim());
      }
    }
    if(found.size===1)values[field]=[...found][0];
  }
  return values;
}'''


class AuditLookupError(RuntimeError):
    MESSAGES = {
        'grid': 'Nao foi possivel abrir a Minha Grid do E-Desk.',
        'search_request': 'Nao foi possivel localizar a solicitacao na Minha Grid.',
        'open_request': 'A solicitacao nao terminou de abrir no E-Desk.',
        'work_tab': 'A solicitacao abriu, mas a aba Trabalhos nao ficou disponivel.',
        'work_table': 'A aba Trabalhos foi acionada, mas a tabela de etapas nao carregou.',
        'work_pagination': 'A lista de trabalhos esta paginada. A importacao foi interrompida para nao omitir etapas.',
        'work_numbers': 'Nenhum numero real de trabalho foi reconhecido na tabela da solicitacao.',
    }

    def __init__(self, code):
        self.code = code
        super().__init__(self.MESSAGES[code])


def show_works(page, *, require_rows=True):
    page.wait_for_load_state('domcontentloaded', timeout=15000)
    page.wait_for_function("() => !window.Sys?.WebForms?.PageRequestManager?.getInstance?.()?.get_isInAsyncPostBack?.()", timeout=15000)
    table = page.locator('#cph1_gvwTra')
    # A visible container can still contain an inactive/hidden Telerik tab.
    # Only the actual work table proves that the tab has finished opening.
    if not table.count() or not table.first.is_visible():
        deadline = time.monotonic() + 15
        tabs = []
        while time.monotonic() < deadline:
            name = re.compile(r'^\s*Trabalhos\s*(?:\(\d+\))?\s*$', re.I)
            # Prefer the main Telerik anchor. Other panels may repeat the same
            # text, and nested spans are not independent navigation targets.
            tabs = [tab for tab in page.locator('div.rtsLevel1 a.rtsLink').filter(has_text=name).all() if tab.is_visible()]
            if not tabs:
                tabs = [tab for tab in page.get_by_role('tab', name=name).all() if tab.is_visible()]
            if not tabs:
                tabs = [tab for tab in page.get_by_text(name).all() if tab.is_visible()]
            if tabs:
                break
            page.wait_for_timeout(100)
        if len(tabs) != 1:
            raise AuditLookupError('work_tab')
        try:
            tabs[0].click(timeout=15000)
        except Exception as error:
            raise AuditLookupError('work_tab') from error
    if not require_rows:
        # ADV must first clear the work filters and press Localizar. In this
        # view E-Desk can show the filters while no work table exists yet.
        if __package__:
            from .edesk_mensal import action_control
        else:
            from edesk_mensal import action_control
        panel = page.locator('#cph1_rpvTrabalhos')
        action_control(page, 'Localizar', panel if panel.count() == 1 and panel.is_visible() else None)
        return
    try:
        table.wait_for(state='visible', timeout=15000)
        # A header-only table may already be visible before Telerik delivers
        # its rows. Do not interpret that transient state as an empty request.
        page.wait_for_function(r'''() => {
          const busy=window.Sys?.WebForms?.PageRequestManager?.getInstance?.()?.get_isInAsyncPostBack?.();
          const table=document.querySelector('#cph1_gvwTra');
          return !busy&&table&&[...table.querySelectorAll('[onclick*="btnSelTra"],a[href*="btnSelTra"]')]
            .some(e=>e.getClientRects().length);
        }''', timeout=20000)
    except Exception as error:
        raise AuditLookupError('work_table') from error


def work_numbers(page):
    show_works(page)
    # Unknown pagination must never be reported as a complete request.
    table = page.locator('#cph1_gvwTra')
    if table.locator('a[href*="Page$"],.rgPager').count():
        raise AuditLookupError('work_pagination')
    return table.evaluate(r'''table => {
      const ids=[];
      for(const row of table.rows){
        if(row.closest('table')!==table||!row.getClientRects().length)continue;
        const links=[...row.querySelectorAll('[onclick*="btnSelTra"],a[href*="btnSelTra"]')];
        if(!links.length)continue;
        const exact=links.map(e=>e.innerText.trim()).filter(v=>/^\d+$/.test(v));
        const id=exact[0]||[...row.cells].map(e=>e.innerText.trim()).find(v=>/^\d+$/.test(v));
        if(id)ids.push(id);
      }
      return [...new Set(ids)];
    }''')


REQUEST_METADATA = r'''() => {
  const visible=e=>e&&e.getClientRects().length&&getComputedStyle(e).visibility!=='hidden';
  const norm=s=>(s||'').normalize('NFD').replace(/[\u0300-\u036f]/g,'').toLowerCase().replace(/[^a-z0-9]/g,'');
  const text=document.body.innerText;
  const heading=text.match(/(?:^|\n)\s*Solicita[c\u00e7][a\u00e3]o:\s*(\d+)\s*-\s*([^\r\n]+)/i);
  const requester=text.match(/(?:^|\n)\s*Solicitante:\s*([^\r\n]+)/i);
  const result={};
  if(heading){result.request=heading[1];result.requestTitle=heading[2].trim();}
  if(requester)result.requestClient=requester[1].split(/\s+\/\s+/)[0].trim();
  const names=new Set();
  const value=e=>{
    if(!visible(e))return;
    const controls=e.matches('input,select,textarea')?[e]:[...e.querySelectorAll('input,select,textarea')].filter(visible);
    if(controls.length){
      for(const c of controls){
        const v=c.tagName==='SELECT'?c.selectedOptions[0]?.textContent:c.value;
        if(v?.trim())names.add(v.trim());
      }
    }else if(e.textContent.trim())names.add(e.textContent.trim());
  };
  for(const label of document.querySelectorAll('label,td,span,th')){
    if(!visible(label)||norm(label.textContent)!=='responsavel')continue;
    result.responsibleVisible=true;
    const before=names.size;
    if(label.htmlFor)value(document.getElementById(label.htmlFor));
    if(names.size>before)continue;
    if(label.nextElementSibling)value(label.nextElementSibling);
    if(names.size>before)continue;
    const cell=label.closest('td,th');
    if(cell?.nextElementSibling)value(cell.nextElementSibling);
  }
  if(names.size===1)result.requestLeader=[...names][0];
  return result;
}'''


def read_request_metadata(page, solicitation, *, open_request=True):
    data = page.evaluate(REQUEST_METADATA) or {}
    if data.get('request') and str(data['request']) != str(solicitation):
        raise RuntimeError('O cabecalho pertence a outra solicitacao.')
    if open_request and not data.get('responsibleVisible'):
        name = re.compile(r'^\s*Solicita[c\u00e7][a\u00e3]o\s*$', re.I)
        tabs = [tab for tab in page.locator('div.rtsLevel1 a.rtsLink').filter(has_text=name).all() if tab.is_visible()]
        if not tabs:
            tabs = [tab for tab in page.get_by_role('tab', name=name).all() if tab.is_visible()]
        if len(tabs) == 1:
            try:
                tabs[0].click(timeout=10000)
                page.wait_for_function('() => (' + REQUEST_METADATA + ')().responsibleVisible && !window.Sys?.WebForms?.PageRequestManager?.getInstance?.()?.get_isInAsyncPostBack?.()', timeout=8000)
                data = page.evaluate(REQUEST_METADATA) or data
            except Exception:
                # Missing optional metadata must not invent a client or leader.
                data = page.evaluate(REQUEST_METADATA) or data
    if data.get('request') and str(data['request']) != str(solicitation):
        raise RuntimeError('O cabecalho pertence a outra solicitacao.')
    return {key: data[key] for key in ('requestTitle', 'requestClient', 'requestLeader') if data.get(key)} if data.get('request') else {}


def import_work_rows(page, solicitation, *, include_metadata=True):
    """Read the request's visible work grid; never infer IDs from Ordem."""
    metadata = read_request_metadata(page, solicitation, open_request=include_metadata)
    show_works(page)
    table = page.locator('#cph1_gvwTra')
    if table.locator('a[href*="Page$"],.rgPager').count():
        raise AuditLookupError('work_pagination')
    result = table.evaluate(r'''table => {
      const norm=s=>(s||'').normalize('NFD').replace(/[\u0300-\u036f]/g,'').toLowerCase().replace(/[^a-z0-9]/g,'');
      const rows=[...table.rows].filter(r=>r.closest('table')===table&&r.getClientRects().length);
      const header=rows.find(r=>[...r.cells].some(c=>norm(c.innerText)==='tipodetrabalho'));
      if(!header)return {error:'Nao foi encontrada a coluna Tipo de Trabalho.'};
      const labels=[...header.cells].map(c=>norm(c.innerText));
      const column=aliases=>labels.map((v,i)=>aliases.includes(v)?i:-1).filter(i=>i>=0);
      const name=column(['tipodetrabalho']);
      const hours=column(['tpestimado','tempoestimado','horasprevistas','horasestimadas']);
      const start=column(['inicio']),end=column(['termino','fim']);
      const phase=column(['fase']);
      const idColumns=column(['id','numero','numerodotrabalho','idtrabalho','iddotrabalho','n']);
      if(name.length!==1||hours.length!==1)return {error:'As colunas Tipo de Trabalho e Tempo Estimado nao foram reconhecidas sem ambiguidade.'};
      const output=[];
      for(const row of rows){
        const links=[...row.querySelectorAll('[onclick*="btnSelTra"],a[href*="btnSelTra"]')];
        if(!links.length)continue;
        // E-Desk makes Ordem and other cells clickable with btnSelTra too.
        // The real number is in the labeled ID column or an unnamed ID cell;
        // never collect arbitrary numeric cells from the whole row.
        const candidates=idColumns.length===1
          ? [row.cells[idColumns[0]]]
          : idColumns.length===0
            ? [...row.cells].filter((cell,i)=>labels[i]===''&&
                (cell.matches('[onclick*="btnSelTra"]')||cell.querySelector('a[href*="btnSelTra"],[onclick*="btnSelTra"]')))
            : [];
        const ids=[...new Set(candidates.filter(Boolean).map(e=>e.innerText.trim()).filter(v=>/^\d+$/.test(v)))];
        if(ids.length!==1)return {error:'O ID real de um trabalho nao foi reconhecido; Ordem nao sera usada como ID.'};
        const text=i=>row.cells[i]?.innerText.trim()||'';
        const title=text(name[0]),estimated=text(hours[0]);
        if(!title||!/^\d{1,5}:[0-5]\d$/.test(estimated))return {error:'Confira o tipo e o tempo estimado do trabalho '+ids[0]+'.'};
        const date=indices=>indices.length===1?(text(indices[0]).match(/^\d{2}\/\d{2}\/\d{4}/)?.[0]||''):'';
        output.push({idTrabalho:ids[0],values:{name:title,estimatedHours:estimated,start:date(start),end:date(end),
          ...(phase.length===1?{phase:text(phase[0])}:{})}});
      }
      return {rows:output};
    }''')
    if result.get('error'):
        raise RuntimeError(result['error'])
    rows = result.get('rows', [])
    if not rows:
        raise AuditLookupError('work_numbers')
    if len({row['idTrabalho'] for row in rows}) != len(rows):
        raise RuntimeError('A tabela retornou IDs de trabalho repetidos.')
    for row in rows:
        row['values'].update(metadata)
        if metadata.get('requestClient'):
            row['values']['client'] = metadata['requestClient']
        if metadata.get('requestLeader'):
            row['values']['leader'] = metadata['requestLeader']
    return [{**row, 'solicitacao': solicitation} for row in rows]


def read_request_title(page, solicitation):
    """Read the header/Assunto only, independent of the work grid."""
    page.wait_for_function('() => (' + REQUEST_METADATA + ')().request', timeout=15000)
    metadata = read_request_metadata(page, solicitation, open_request=False)
    title = str(metadata.get('requestTitle') or '').strip()
    # Assunto, demonstrated in the request tab, is a full editable value and
    # does not depend on the visible width of the header. Never fill or save it.
    subjects = page.evaluate(r'''() => {
      const visible=e=>e&&e.getClientRects().length&&getComputedStyle(e).visibility!=='hidden';
      const values=new Set();
      for(const label of document.querySelectorAll('label,td,th,span')){
        if(!visible(label)||label.textContent.trim().replace(/:$/, '').toLowerCase()!=='assunto')continue;
        const target=label.htmlFor?document.getElementById(label.htmlFor):null;
        const cell=label.closest('td,th');
        const candidates=target?[target]:[...(cell?.nextElementSibling?.querySelectorAll('input,textarea')||[])];
        for(const field of candidates)if(visible(field)&&field.value?.trim())values.add(field.value.trim());
      }
      return [...values];
    }''') or []
    if len(subjects) == 1:
        title = subjects[0]
    if not title:
        raise RuntimeError('O titulo nao foi identificado no cabecalho da solicitacao.')
    return [{'solicitacao': str(solicitation), 'idTrabalho': '',
             'values': {'requestTitle': title}}]


def audit_request(context, grid, target, guid, include_hours=False, import_grid=False, title_only=False):
    from edesk_comentario import (acessar_minha_grid, abrir_solicitacao_para_comentario,
                                  localizar_solicitacao_validada)
    from edesk_horas import abrir_trabalho_na_solicitacao, validar_tela_trabalho, abrir_trabalho_retroativo, extrair_dados_url
    from hour_receipt import read_hours
    solicitation = target['solicitacao']
    phase = 'grid'
    try:
        acessar_minha_grid(grid, guid)
        phase = 'search_request'
        page, row, opened = localizar_solicitacao_validada(grid, context, solicitation)
        phase = 'open_request'
        if import_grid or title_only:
            from edesk_horas import abrir_trabalho
            request_page = abrir_trabalho(page, context, row, solicitation, '',
                pagina_solicitacao_preaberta=opened, abrir_retroativo=False,
                somente_solicitacao=True, validar_solicitacao=(
                    (lambda candidate: read_request_title(candidate, solicitation)) if title_only else show_works))
        else:
            request_page = abrir_solicitacao_para_comentario(page, context, row, solicitation, opened)
        request_url = request_page.url
        numbers = [] if import_grid or title_only else target.get('trabalhos') or work_numbers(request_page)
    except AuditLookupError:
        raise
    except Exception as error:
        raise AuditLookupError(phase) from error
    if title_only:
        return read_request_title(request_page, solicitation)
    if import_grid:
        # Keep column/ID diagnostics instead of replacing them with open_request.
        return import_work_rows(request_page, solicitation)
    if not numbers:
        raise AuditLookupError('work_numbers')
    grid_values = {}
    try:
        grid_values = {str(row['idTrabalho']): row['values'] for row in import_work_rows(request_page, solicitation, include_metadata=False)}
    except Exception:
        pass  # A missing grid estimate is never guessed from an unrelated work.
    from phase_audit import read_phases, phase_dates, summarize_work, PhaseReadError
    phases = {}
    phase_error = None
    try:
        phases = read_phases(request_page)
    except PhaseReadError as error:
        phase_error = str(error)
    except Exception:
        phase_error = 'Nao foi possivel consultar as datas ajustadas em Fases.'
    rows = []
    for number in numbers:
        result = {'solicitacao': solicitation, 'idTrabalho': str(number), 'values': {}}
        try:
            if request_page.is_closed():
                request_page = context.new_page()
            request_page.goto(request_url, wait_until='domcontentloaded', timeout=30000)
            show_works(request_page)
            work = abrir_trabalho_na_solicitacao(request_page, context, solicitation, number)
            if work is None or not validar_tela_trabalho(work, solicitation, number):
                raise RuntimeError('O trabalho solicitado nao foi localizado com sua chave exata.')
            result['values'] = {k:v for k,v in grid_values.get(str(number), {}).items() if k in {'name','estimatedHours'}}
            result['values'].update(work.evaluate(READ_FIELDS))
            # Dates on the Work screen are not the adjusted project phase dates.
            result['values'].pop('start', None)
            result['values'].pop('end', None)
            try:
                result['values'].update(phase_dates(phases, result['values']))
            except ValueError:
                result['phaseError'] = phase_error or 'A fase deste trabalho nao foi identificada sem ambiguidade.'
            if include_hours:
                try:
                    retro = abrir_trabalho_retroativo(work, extrair_dados_url(work.url))
                    receipt = read_hours(retro)
                    if receipt.get('complete') is True:
                        total = 0
                        for hour in receipt['rows']:
                            start = [int(x) for x in hour['inicio'].split(':')[:2]]
                            end = [int(x) for x in hour['fim'].split(':')[:2]]
                            minutes = end[0]*60+end[1]-start[0]*60-start[1]
                            if minutes <= 0:
                                raise ValueError('Intervalo de horas invalido.')
                            total += minutes
                        result['values']['hours'] = f'{total//60:02}:{total%60:02}'
                    else:
                        result['hoursError'] = 'A listagem de horas nao foi lida integralmente.'
                except Exception:
                    result['hoursError'] = 'Nao foi possivel consultar todas as horas do retroativo.'
            summarize_work(result['values'])
        except AuditLookupError as error:
            result.update(error=str(error), errorCode=error.code)
        except Exception:
            result['error'] = 'Nao foi possivel abrir e conferir este trabalho. Confira o vinculo e o acesso no E-Desk.'
        rows.append(result)
    return rows


def main():
    from edesk_comentario import (carregar_request, obter_credenciais_edesk, obter_url,
                                 aguardar_login, obter_guid_da_url, instalar_monitor_requests)
    from playwright.sync_api import sync_playwright
    data = carregar_request()
    if data.get('enviar') is not False:
        raise ValueError('A conferencia aceita somente consulta.')
    credentials = obter_credenciais_edesk(data)
    rows = []
    with sync_playwright() as p:
        context = p.chromium.launch_persistent_context(str(PROFILE_DIR), headless=HEADLESS, viewport=None)
        try:
            context.route('**/*', protect_read_only)
            restore_session_cookies(context)
            grid = context.pages[0] if context.pages else context.new_page()
            instalar_monitor_requests(grid)
            stage('login')
            grid.goto(obter_url(data), wait_until='domcontentloaded', timeout=60000)
            aguardar_login(grid, credenciais=credentials)
            guid = obter_guid_da_url(grid.url)
            if not guid:
                raise RuntimeError('Sessao do E-Desk nao identificada.')
            save_session_cookies(context)
            for index, target in enumerate(data['solicitacoes']):
                stage('auditing')
                try:
                    if grid.is_closed():
                        grid = context.new_page()
                    rows.extend(audit_request(context, grid, target, guid,
                        data.get('includeHours') is True, data.get('importWorkGrid') is True,
                        title_only=data.get('requestTitleOnly') is True))
                except AuditLookupError as error:
                    rows.append({'solicitacao': target['solicitacao'], 'idTrabalho': '', 'values': {},
                        'error': str(error), 'errorCode': error.code})
                except Exception as error:
                    rows.append({'solicitacao': target['solicitacao'], 'idTrabalho': '', 'values': {},
                        'error': str(error) if data.get('importWorkGrid') is True or data.get('requestTitleOnly') is True else 'Solicitacao nao consultada. Confira o acesso, o numero e a janela do E-Desk.'})
                completed(index)
                stage('auditing')
        finally:
            context.close()
    counts = {'complete': 0, 'partial': 0, 'failed': 0}
    for row in rows:
        outcome = ('failed' if not row.get('values') else
                   'partial' if any(row.get(key) for key in ('error', 'phaseError', 'hoursError')) else 'complete')
        row['consultationStatus'] = outcome
        counts[outcome] += 1
    print(json.dumps({'ok': True, 'operation': 'conferencia', 'rows': rows,
        'summary': counts,
        'message': f"Consulta encerrada: {counts['complete']} completos, {counts['partial']} parciais, {counts['failed']} falharam. Nenhum dado foi alterado."}, ensure_ascii=False), flush=True)
    return 0


if __name__ == '__main__':
    try:
        sys.exit(main())
    except Exception as error:
        diagnostic = uuid.uuid4().hex[:12]
        print(f'conferencia_failed id={diagnostic} type={type(error).__name__}', file=sys.stderr, flush=True)
        print(json.dumps({'ok': False, 'operation': 'conferencia',
            'errorCode': getattr(error, 'code', 'consultation_failed'), 'diagnosticId': diagnostic,
            'message': (str(error) if isinstance(error, AuditLookupError) or str(getattr(error, 'code', '')).startswith('auth_') else
                        'A consulta ao E-Desk falhou. Informe o codigo de diagnostico para identificar a etapa.') + f' Diagnostico: {diagnostic}.'}), flush=True)
        sys.exit(1)
