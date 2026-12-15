// ignore_for_file: depend_on_referenced_packages
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'account_policy.dart';
import 'admin_service.dart';

class AdminActivityPanel extends StatefulWidget {
  const AdminActivityPanel(
      {super.key, required this.uid, required this.service});
  final String uid;
  final AdminService service;
  @override
  State<AdminActivityPanel> createState() => _AdminActivityPanelState();
}

class _AdminActivityPanelState extends State<AdminActivityPanel> {
  final List<Map<String, dynamic>> _events = [];
  DateTimeRange? _custom;
  String _period = '7', _module = 'all';
  String? _cursor, _error;
  bool _loading = false;
  int _generation = 0;
  @override
  void initState() {
    super.initState();
    _load();
  }

  (DateTime, DateTime) get _range {
    if (_period == 'custom' && _custom != null)
      return (
        _custom!.start,
        _custom!.end
            .add(const Duration(days: 1))
            .subtract(const Duration(microseconds: 1))
      );
    final now = DateTime.now();
    final end = DateTime(now.year, now.month, now.day + 1)
        .subtract(const Duration(microseconds: 1));
    return (
      DateTime(now.year, now.month, now.day)
          .subtract(Duration(days: int.parse(_period) - 1)),
      end
    );
  }

  Future<void> _load({bool more = false}) async {
    if (more && _loading) return;
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _error = null;
      if (!more) {
        _events.clear();
        _cursor = null;
      }
    });
    try {
      final (from, to) = _range;
      final result = await widget.service
          .activity(widget.uid, from, to, cursor: more ? _cursor : null);
      if (!mounted || generation != _generation) return;
      setState(() {
        _events.addAll((result['events'] as List)
            .map((e) => Map<String, dynamic>.from(e as Map)));
        _cursor = result['cursor'] as String?;
      });
    } catch (e) {
      if (mounted && generation == _generation)
        setState(() => _error = e.toString());
    } finally {
      if (mounted && generation == _generation)
        setState(() => _loading = false);
    }
  }

  List<Map<String, dynamic>> get _filtered =>
      _events.where((e) => _module == 'all' || e['module'] == _module).toList();
  Future<void> _changePeriod(String value) async {
    if (value == 'custom') {
      final now = DateTime.now();
      final selected = await showDateRangePicker(
          context: context,
          firstDate: DateTime(now.year - 3),
          lastDate: now,
          initialDateRange: _custom);
      if (selected == null || !mounted) return;
      _custom = selected;
    }
    setState(() => _period = value);
    await _load();
  }

  String _action(Map<String, dynamic> e) => switch (e['action']) {
        'comment_open' => 'Abriu comentarios',
        'email_prepare' => 'Preparou e-mail',
        'edesk_horas' => 'Solicitou operacao de horas no E-Desk',
        'edesk_comentarios' => 'Solicitou operacao de comentarios no E-Desk',
        'edesk_fases' => 'Solicitou operacao de fases no E-Desk',
        'screen_open' => 'Acessou o módulo',
        'app_open' => 'Acessou o Gerenciador',
        'hours_saved' => 'Apontamento salvo',
        'hours_updated' => 'Apontamento atualizado',
        'hours_removed' => 'Apontamento excluído',
        'session_started' => 'Sessão de utilização iniciada',
        'session_closed' => 'Sessão de utilização encerrada',
        'project_saved' => 'Projeto salvo',
        'project_completed' => 'Projeto finalizado',
        'project_reopened' => 'Projeto reaberto',
        'project_removed' => 'Projeto excluído',
        'comment_published' => 'Publicação do comentário confirmada pelo fluxo',
        'orientation_saved' => 'Orientação salva',
        'comments_queued' => 'Comentário adicionado à fila',
        _ => e['action']?.toString() ?? 'Atividade',
      };
  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;
    return ListView(padding: const EdgeInsets.all(20), children: [
      const Text('Uso do sistema',
          style: TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      const Text(
          'Eventos do aplicativo são relatos de utilização. Somente registros do servidor identificados como confirmados comprovam uma operação remota.',
          style: TextStyle(fontSize: 11)),
      const SizedBox(height: 12),
      Wrap(spacing: 15, children: [
        DropdownButton<String>(
            value: _period,
            onChanged: _loading ? null : (v) => _changePeriod(v!),
            items: const [
              DropdownMenuItem(value: '1', child: Text('Hoje')),
              DropdownMenuItem(value: '7', child: Text('Últimos 7 dias')),
              DropdownMenuItem(value: '30', child: Text('Últimos 30 dias')),
              DropdownMenuItem(value: 'custom', child: Text('Escolher período'))
            ]),
        DropdownButton<String>(
            value: _module,
            onChanged: (v) => setState(() => _module = v!),
            items: [
              const DropdownMenuItem(
                  value: 'all', child: Text('Todos os módulos')),
              for (final e
                  in {...adminModuleLabels, 'system': 'Sistema'}.entries)
                DropdownMenuItem(value: e.key, child: Text(e.value))
            ])
      ]),
      if (_loading) const LinearProgressIndicator(),
      if (_error != null)
        Text(_error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error)),
      const SizedBox(height: 10),
      Text(
          '${filtered.length} eventos carregados${_cursor != null ? ' · histórico parcial' : ''}',
          style: const TextStyle(fontSize: 11)),
      Row(children: [
        Expanded(
            child: Text(
                '${filtered.map((e) => e['module']).toSet().length} módulos · '
                '${filtered.where((e) => e['outcome'] == 'failure').length} falhas',
                style: const TextStyle(fontSize: 11))),
        TextButton(
            onPressed: filtered.isEmpty
                ? null
                : () async {
                    final text = filtered
                        .map((e) =>
                            '${e['at']} · ${adminModuleLabels[e['module']] ?? 'Sistema'} · ${_action(e)} · ${e['source']}')
                        .join('\n');
                    await Clipboard.setData(ClipboardData(text: text));
                    if (context.mounted)
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text('Histórico exibido copiado.')));
                  },
            child: const Text('Copiar exibidos'))
      ]),
      if (!_loading && _error == null && filtered.isEmpty)
        const Padding(
            padding: EdgeInsets.all(25),
            child: Text('Nenhum evento registrado neste período e módulo.')),
      for (final e in filtered)
        Card(
            child: ExpansionTile(
          leading: Icon(e['outcome'] == 'failure'
              ? Icons.error_outline
              : e['outcome'] == 'opened'
                  ? Icons.visibility_outlined
                  : Icons.check_circle_outline),
          title: Text(_action(e), style: const TextStyle(fontSize: 12)),
          subtitle: Text(
              '${adminModuleLabels[e['module']] ?? 'Sistema'} · ${_date(e['at'])}',
              style: const TextStyle(fontSize: 10)),
          children: [
            ListTile(
                title: Text(
                    e['source'] == 'server'
                        ? 'Registro do servidor'
                        : 'Registro informado pelo aplicativo',
                    style: const TextStyle(fontSize: 11)),
                subtitle: Text(
                    'Resultado: ${e['outcome'] ?? '—'}${e['projectId'] != null ? '\nProjeto: ${e['projectId']}' : ''}',
                    style: const TextStyle(fontSize: 11)))
          ],
        )),
      if (_cursor != null)
        TextButton(
            onPressed: _loading ? null : () => _load(more: true),
            child: const Text('Carregar mais eventos')),
    ]);
  }

  String _date(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    return date == null
        ? 'Data não informada'
        : DateFormat('dd/MM/yyyy HH:mm').format(date.toLocal());
  }
}
