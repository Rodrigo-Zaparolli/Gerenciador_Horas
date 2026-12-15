// Demonstration only: these events are not collected from real accounts.
function activityPanel() {
  return `<section class="profile-section" id="p-activity" role="tabpanel" aria-labelledby="p-activity-tab" hidden>
    <div class="activity-intro"><h3>Uso do sistema</h3><span class="chip">Dados demonstrativos</span></div>
    <p>Consulte os módulos acessados e as ações realizadas por este consultor.</p>
    <div class="activity-filters">
      <label>Período<select id="activity-period" onchange="changeActivityPeriod()"><option value="today">Hoje</option><option value="7" selected>Últimos 7 dias</option><option value="30">Últimos 30 dias</option><option value="custom">Escolher período</option></select></label>
      <label>Módulo<select id="activity-module" onchange="renderUserActivity()"><option value="all">Todos os módulos</option><option>Projetos</option><option>Horas</option><option>Comentários</option><option>Planilhas</option><option>E-mails</option><option>E-Desk</option><option>Sistema</option></select></label>
    </div>
    <div class="activity-dates" id="activity-dates" hidden><label>De<input id="activity-from" type="date" value="2026-11-24" onchange="renderUserActivity()"></label><label>Até<input id="activity-to" type="date" value="2026-11-30" onchange="renderUserActivity()"></label></div>
    <div id="activity-error" role="alert"></div>
    <div class="activity-totals" id="activity-totals"></div>
    <div class="activity-legend"><span>◉ Navegação</span><span>✓ Ação concluída</span><span>! Falha registrada</span></div>
    <div class="activity-result"><strong id="activity-result-label"></strong><button class="view" onclick="exportUserActivity()">↓ Exportar histórico</button></div>
    <div id="user-activity-list"></div>
    <div class="permission-note">Esta prévia usa eventos fictícios. No sistema real, o histórico começará a ser registrado após a implementação. Abrir uma tela não significa concluir uma ação.</div>
  </section>`;
}

function demoUserEvents(user) {
  if (user.minutes === null) return [];
  const baseline = Math.floor(user.minutes / 1440);
  const definitions = [
    [0, '09:42', 'Projetos', 'navigation', 'opened', 'Consultou a lista de projetos', 'Abertura de tela; nenhum projeto foi alterado.'],
    [0, '09:28', 'Horas', 'action', 'success', 'Registrou um apontamento', 'Projeto Demonstração A · 08:00–09:00 · duração 01:00.'],
    [0, '09:19', 'Comentários', 'action', 'success', 'Adicionou um comentário à fila', 'Rascunho preparado. Este evento não confirma envio ao E-Desk.'],
    [0, '09:08', 'Sistema', 'navigation', 'opened', 'Acessou o Gerenciador', 'Acesso à aplicação.'],
    [1, '16:30', 'E-Desk', 'action', 'success', 'Envio de horas confirmado', 'Exemplo de confirmação retornada pela integração; nenhum envio real.'],
    [1, '16:12', 'Planilhas', 'action', 'success', 'Salvou ajustes na planilha', 'Projeto Demonstração A · conferência de gravação ilustrativa.'],
    [1, '15:48', 'Planilhas', 'navigation', 'opened', 'Abriu o editor de planilha', 'Consulta ao documento do Projeto Demonstração A.'],
    [3, '14:50', 'E-mails', 'action', 'success', 'Preparou um e-mail de encerramento', 'Rascunho gerado; não confirma que o e-mail foi enviado pelo Outlook.'],
    [3, '14:22', 'E-Desk', 'action', 'failed', 'Consulta ao E-Desk falhou', 'Falha demonstrativa de autenticação. Nenhum cadastro confirmado.'],
    [6, '10:35', 'Projetos', 'action', 'success', 'Alterou dados de um trabalho', 'Projeto Demonstração B · datas planejadas ajustadas.'],
    [13, '11:10', 'Comentários', 'action', 'success', 'Envio de comentário confirmado', 'Exemplo de confirmação da integração para o Projeto Demonstração B.'],
    [21, '08:34', 'Sistema', 'navigation', 'opened', 'Acessou o Gerenciador', 'Acesso à aplicação.']
  ];
  return definitions.map(([offset, time, module, kind, outcome, title, detail]) => {
    const day = new Date(Date.UTC(2026, 10, 30 - baseline - offset)).toISOString().slice(0, 10);
    return {day, time, module, kind, outcome, title, detail};
  });
}

function changeActivityPeriod() {
  $('activity-dates').hidden = $('activity-period').value !== 'custom';
  renderUserActivity();
}

function selectedActivity() {
  const period = $('activity-period').value;
  let from = period === 'today' ? '2026-11-30' : period === '7' ? '2026-11-24' : '2026-11-01';
  let to = '2026-11-30';
  if (period === 'custom') {
    from = $('activity-from').value;
    to = $('activity-to').value;
    if (!from || !to || from > to) {
      $('activity-error').textContent = 'Informe um período válido: a data inicial deve ser anterior ou igual à final.';
      return [];
    }
  }
  $('activity-error').textContent = '';
  const module = $('activity-module').value;
  return demoUserEvents(selectedUser).filter(e => e.day >= from && e.day <= to && (module === 'all' || e.module === module));
}

function renderUserActivity() {
  if (!$('activity-period')) return;
  const events = selectedActivity();
  const modules = new Set(events.map(e => e.module)).size;
  const actions = events.filter(e => e.kind === 'action' && e.outcome === 'success').length;
  const failures = events.filter(e => e.outcome === 'failed').length;
  $('activity-totals').innerHTML = [[modules, 'Módulos utilizados'], [actions, 'Ações concluídas'], [failures, 'Falhas registradas']]
    .map(([n, label]) => `<div><b>${n}</b><span>${label}</span></div>`).join('');
  $('activity-result-label').textContent = `${events.length} eventos no período`;
  let previousDay = '';
  $('user-activity-list').innerHTML = events.map(e => {
    const header = e.day === previousDay ? '' : `<h4 class="activity-day">${e.day.split('-').reverse().join('/')}${e.day === '2026-11-30' ? ' · Hoje' : ''}</h4>`;
    previousDay = e.day;
    const label = e.outcome === 'failed' ? 'Falha' : e.kind === 'navigation' ? 'Navegação' : 'Concluída';
    return `${header}<details class="usage-event ${e.outcome}"><summary><span class="event-symbol" aria-hidden="true">${e.outcome === 'failed' ? '!' : e.kind === 'navigation' ? '◉' : '✓'}</span><div><strong>${esc(e.title)}</strong><small>${esc(e.module)} · ${e.time}</small></div><span class="event-outcome">${label}</span><span class="event-chevron" aria-hidden="true">⌄</span></summary><p>${esc(e.detail)}</p></details>`;
  }).join('') || '<div class="activity-empty">Nenhum evento registrado neste período e módulo.</div>';
}

function exportUserActivity() {
  const events = selectedActivity();
  if ($('activity-error').textContent) return;
  const rows = [['Usuário', 'E-mail', 'Data', 'Hora', 'Módulo', 'Tipo', 'Resultado', 'Descrição'],
    ...events.map(e => [selectedUser.name, selectedUser.email, e.day, e.time, e.module, e.kind === 'navigation' ? 'Navegação' : 'Ação', e.outcome === 'failed' ? 'Falha' : e.kind === 'navigation' ? 'Tela acessada' : 'Concluída', e.title])];
  const csv = '\ufeff' + rows.map(r => r.map(c => '"' + String(c).replaceAll('"', '""') + '"').join(';')).join('\r\n');
  const url = URL.createObjectURL(new Blob([csv], {type: 'text/csv;charset=utf-8'}));
  const a = document.createElement('a');
  a.href = url; a.download = `atividade-demonstrativa-usuario-${selectedUser.id}.csv`; a.click();
  setTimeout(() => URL.revokeObjectURL(url), 1000);
  notice('Histórico demonstrativo exportado. Nenhum registro real foi consultado.');
}
