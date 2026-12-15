import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../account_access_controller.dart';
import '../account_policy.dart';
import '../admin_service.dart';
import '../ratings/rating_repository.dart';
import '../ratings/rating_labels.dart';
import '../services/admin_dashboard_repository.dart';
import '../services/feedback_service.dart';
import '../services/experience_store.dart';
import '../models/admin_experience.dart';
import '../feedback/feedback_labels.dart';
import 'admin_panel.dart';

class AdminOverview extends StatefulWidget {
  const AdminOverview(
      {super.key,
      required this.days,
      this.service,
      required this.onUsers,
      required this.onFeedback,
      required this.onExport,
      this.repository,
      this.ratings,
      this.feedback});
  final AdminDashboardRepository? repository;
  final RatingRepository? ratings;
  final FeedbackService? feedback;
  final int days;
  final AdminService? service;
  final VoidCallback onUsers, onFeedback;
  final ValueChanged<List<List<Object?>>> onExport;
  @override
  State<AdminOverview> createState() => _AdminOverviewState();
}

class _AdminOverviewState extends State<AdminOverview> {
  late final AdminService _service;
  List<Map<String, dynamic>> _users = [];
  AdminUsageSnapshot? _usage;
  RatingSummary? _ratings;
  List<SystemFeedback> _feedbacks = [];
  bool _loading = true, _partial = false, _registryLoaded = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _service = widget.service ?? AdminService();
    _load();
  }

  @override
  void dispose() {
    if (widget.service == null) _service.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final result = await _service.users();
      if (!mounted || !AccountAccessController.instance.administrator) return;
      _users = (result['users'] as List)
          .map((u) => Map<String, dynamic>.from(u as Map))
          .toList();
      _partial = result['cursor'] != null;
      _registryLoaded = true;
      setState(() {});
      // Each source fails independently; a ratings outage cannot hide users.
      await Future.wait([
        () async {
          try {
            final page =
                await (widget.feedback ?? FeedbackService(ExperienceStore()))
                    .feedbacks();
            if (mounted && AccountAccessController.instance.administrator) {
              setState(() => _feedbacks = page.items);
            }
          } catch (_) {
            if (mounted)
              setState(() => _error =
                  'Há fontes indisponíveis. Confira a conexão, permissões e índices.');
          }
        }(),
        () async {
          try {
            final data = await (widget.repository ?? AdminDashboardRepository())
                .usage(_service, _users, widget.days);
            if (mounted && AccountAccessController.instance.administrator)
              setState(() => _usage = data);
          } catch (_) {
            if (mounted)
              setState(() => _error =
                  'Utilização indisponível. Confira as permissões e a conexão.');
          }
        }(),
        () async {
          try {
            final data = await (widget.ratings ?? RatingRepository()).summary(
                RatingFilter(
                    since: DateTime.now()
                        .toUtc()
                        .subtract(Duration(days: widget.days))));
            if (mounted && AccountAccessController.instance.administrator)
              setState(() => _ratings = data);
          } catch (_) {
            if (mounted)
              setState(() => _error =
                  'Há indicadores indisponíveis. Confira as permissões e os índices.');
          }
        }(),
      ]);
      if (!mounted || !AccountAccessController.instance.administrator) return;
      widget.onExport([
        ['Data UTC', 'Usuário', 'Módulo', 'Ação', 'Resultado'],
        for (final e in _usage?.events ?? <Map<String, dynamic>>[])
          [e['at'], e['userName'], e['module'], e['action'], e['outcome']]
      ]);
    } catch (_) {
      if (mounted)
        setState(() => _error =
            'Não foi possível carregar o painel. Use Atualizar para tentar novamente.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  DateTime? _last(Map<String, dynamic> u) =>
      DateTime.tryParse('${u['lastActivityAt']}');
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now().toUtc();
    final today = DateTime.utc(now.year, now.month, now.day);
    int active(DateTime start) => _users.where((u) {
          final d = _last(u);
          return d != null && !d.isBefore(start) && !d.isAfter(now);
        }).length;
    final metrics = [
      AdminMetric(
          explanation:
              'Quantidade de perfis identificados pelo sistema e carregados nesta consulta. Não representa a lista completa do Firebase Authentication. A lista pode ser parcial quando houver mais páginas.',
          label: 'Usuários identificados',
          value: !_registryLoaded ? '—' : '${_users.length}',
          icon: Icons.people_outline,
          color: Colors.blue),
      AdminMetric(
          explanation:
              'Usuários cuja última atividade registrada ocorreu hoje, considerando o dia em UTC. Atividade recente não significa que estejam online neste momento.',
          label: 'Ativos hoje · UTC',
          value: !_registryLoaded ? '—' : '${active(today)}',
          icon: Icons.monitor,
          color: Colors.teal),
      AdminMetric(
          explanation:
              'Usuários com última atividade registrada desde o início do dia UTC de seis dias atrás, incluindo hoje. Não é uma contagem de sessões nem de usuários online.',
          label: 'Ativos (7 dias)',
          value: !_registryLoaded
              ? '—'
              : '${active(today.subtract(const Duration(days: 6)))}',
          icon: Icons.date_range,
          color: Colors.cyan),
      AdminMetric(
          explanation:
              'Soma do tempo de utilização monitorado no período de ${widget.days} dias, em horas decimais. Considera atividade e visibilidade da aplicação. Não corresponde às horas de trabalho lançadas nos projetos. Fontes indisponíveis podem deixar a consulta parcial.',
          label: 'Tempo de uso',
          value: _usage == null
              ? '—'
              : '${(_usage!.seconds / 3600).toStringAsFixed(1)} h',
          icon: Icons.schedule,
          color: Colors.purple),
      AdminMetric(
          explanation:
              'Quantidade de eventos de utilização carregados no período de ${widget.days} dias. Inclui ações registradas nos módulos. A consulta carrega até 100 eventos por usuário; portanto, este valor pode ser parcial e não representa necessariamente todas as ações do período.',
          label: 'Ações registradas',
          value: _usage == null ? '—' : '${_usage!.events.length}',
          icon: Icons.layers_outlined,
          color: Colors.orange),
      AdminMetric(
          explanation:
              'Média das avaliações gerais, de 1 a 5, atualizadas no período de ${widget.days} dias. Cada usuário possui uma avaliação atual. O traço indica ausência de nota disponível; não significa nota zero. Se houver aviso de falha na consulta, não é possível concluir que não existam avaliações.',
          label: 'Nota média',
          value: _ratings?.means['overall']?.toStringAsFixed(1) ?? '—',
          icon: Icons.star_outline,
          color: Colors.amber),
    ];
    final modules = <String, int>{};
    for (final e in _usage?.events ?? <Map<String, dynamic>>[]) {
      final key = '${e['module']}';
      modules.update(key, (v) => v + 1, ifAbsent: () => 1);
    }
    final sorted = modules.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final dates = _usage?.secondsByDay.entries.toList() ?? [];
    dates.sort((a, b) => a.key.compareTo(b.key));
    final usagePanel = AdminPanel(
        title: 'Uso do sistema · UTC',
        icon: Icons.timeline,
        child: SizedBox(
            height: 168,
            child: dates.isEmpty
                ? const Center(
                    child: Text('Sem tempo de uso registrado no período.'))
                : LineChart(LineChartData(
                    minY: 0,
                    titlesData: FlTitlesData(
                        leftTitles: const AxisTitles(
                            sideTitles:
                                SideTitles(showTitles: true, reservedSize: 40)),
                        topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                                showTitles: true,
                                interval: dates.length > 7
                                    ? (dates.length / 5).ceilToDouble()
                                    : 1,
                                getTitlesWidget: (v, m) {
                                  final i = v.round();
                                  return i >= 0 && i < dates.length
                                      ? Text(
                                          '${dates[i].key.day}/${dates[i].key.month}',
                                          style: const TextStyle(fontSize: 10))
                                      : const SizedBox.shrink();
                                }))),
                    borderData: FlBorderData(show: false),
                    lineBarsData: [
                        LineChartBarData(
                            color: Theme.of(context).colorScheme.primary,
                            barWidth: 2,
                            belowBarData: BarAreaData(
                                show: true,
                                color: Theme.of(context)
                                    .colorScheme
                                    .primary
                                    .withValues(alpha: .12)),
                            spots: [
                              for (var i = 0; i < dates.length; i++)
                                FlSpot(i.toDouble(), dates[i].value / 3600)
                            ])
                      ]))));
    final distribution = AdminPanel(
        title: 'Distribuição das funcionalidades',
        icon: Icons.donut_large,
        child: SizedBox(
            height: 168,
            child: sorted.isEmpty
                ? const Center(child: Text('Sem ações registradas.'))
                : Row(children: [
                    SizedBox(
                        width: 125,
                        child: PieChart(PieChartData(
                            centerSpaceRadius: 30,
                            sectionsSpace: 2,
                            sections: [
                              for (var i = 0; i < sorted.length; i++)
                                PieChartSectionData(
                                    value: sorted[i].value.toDouble(),
                                    radius: 22,
                                    showTitle: false,
                                    color: Colors
                                        .primaries[i % Colors.primaries.length])
                            ]))),
                    const SizedBox(width: 8),
                    Expanded(
                        child: ListView(children: [
                      for (final item in sorted)
                        Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(children: [
                              Expanded(
                                  child: Text(
                                      adminModuleLabels[item.key] ?? 'Sistema',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 11))),
                              Text(
                                  '${(100 * item.value / _usage!.events.length).toStringAsFixed(0)}%',
                                  style: const TextStyle(fontSize: 11))
                            ]))
                    ]))
                  ])));
    final satisfaction = AdminPanel(
        title: 'Satisfação por critério',
        icon: Icons.workspace_premium_outlined,
        child: SizedBox(
            height: 168,
            child: ListView(children: [
              for (final entry in ratingLabels.entries)
                Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(children: [
                      Expanded(
                          flex: 5,
                          child: Text(entry.value,
                              style: const TextStyle(fontSize: 11))),
                      Expanded(
                          flex: 4,
                          child: LinearProgressIndicator(
                              value: (_ratings?.means[entry.key] ?? 0) / 5)),
                      const SizedBox(width: 8),
                      Text(
                          _ratings?.means[entry.key]?.toStringAsFixed(1) ?? '—')
                    ]))
            ])));
    return ListView(children: [
      if (_loading) const LinearProgressIndicator(),
      if (_error != null)
        Padding(
            padding: const EdgeInsets.all(8),
            child: Text(_error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error))),
      LayoutBuilder(builder: (context, box) {
        final count = box.maxWidth >= 1180
            ? 6
            : box.maxWidth >= 700
                ? 3
                : 2;
        return Wrap(spacing: 10, runSpacing: 10, children: [
          for (final metric in metrics)
            SizedBox(
                width: (box.maxWidth - 10 * (count - 1)) / count, child: metric)
        ]);
      }),
      const SizedBox(height: 14),
      LayoutBuilder(
          builder: (context, box) => box.maxWidth >= 1050
              ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(flex: 5, child: usagePanel),
                  const SizedBox(width: 12),
                  Expanded(flex: 4, child: distribution),
                  const SizedBox(width: 12),
                  Expanded(flex: 4, child: satisfaction)
                ])
              : Column(children: [
                  usagePanel,
                  const SizedBox(height: 12),
                  distribution,
                  const SizedBox(height: 12),
                  satisfaction
                ])),
      const SizedBox(height: 14),
      LayoutBuilder(builder: (context, box) {
        final recent = AdminPanel(
            title: 'Atividades recentes',
            icon: Icons.history,
            child: Column(children: [
              for (final e
                  in (_usage?.events ?? <Map<String, dynamic>>[]).take(5))
                SizedBox(
                    height: 38,
                    child: InkWell(
                        onTap: widget.onUsers,
                        child: Row(children: [
                          const Icon(Icons.bolt_outlined, size: 16),
                          const SizedBox(width: 8),
                          Expanded(
                              flex: 3,
                              child: Text('${e['userName']}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12))),
                          Expanded(
                              flex: 2,
                              child: Text(
                                  adminModuleLabels[e['module']] ?? 'Sistema',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 11))),
                          Expanded(
                              flex: 3,
                              child: Text(_action('${e['action']}'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 11)))
                        ]))),
              if (_usage?.events.isEmpty ?? true)
                const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('Nenhuma atividade disponível neste período.')),
              TextButton(
                  onPressed: widget.onUsers,
                  child: const Text('Ver todas as atividades')),
            ]));
        final feedback = AdminPanel(
            title: 'Feedbacks e melhorias',
            icon: Icons.chat_bubble_outline,
            child: Column(children: [
              for (final f in _feedbacks.take(3))
                ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(f.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12)),
                    subtitle: Text(
                        '${feedbackCategoryLabels[f.category]} · ${feedbackStatusLabels[f.status]}',
                        style: const TextStyle(fontSize: 11)),
                    onTap: widget.onFeedback),
              if (_feedbacks.isEmpty)
                const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('Nenhum feedback disponível.')),
              TextButton(
                  onPressed: widget.onFeedback,
                  child: const Text('Acompanhar melhorias'))
            ]));
        return box.maxWidth >= 900
            ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(flex: 6, child: recent),
                const SizedBox(width: 12),
                Expanded(flex: 4, child: feedback)
              ])
            : Column(children: [recent, const SizedBox(height: 12), feedback]);
      }),
      const SizedBox(height: 8),
      Text(
          'Base: ${_users.length} usuários identificados · ${_ratings?.count ?? '—'} avaliações no período. '
          '${_partial || (_usage?.partial ?? false) ? 'Histórico parcial: existem outras páginas. ' : ''}'
          '${(_usage?.failedUsers ?? 0) > 0 ? 'Utilização indisponível para ${_usage!.failedUsers} contas. ' : ''}'
          'Telemetria começa na implantação e não confirma presença online. Distribuição calculada sobre ações carregadas; tempo em horas, por dia UTC.',
          style: const TextStyle(fontSize: 11)),
    ]);
  }

  String _action(String value) =>
      const {
        'app_open': 'Acesso ao sistema',
        'module_access': 'Abriu o módulo',
        'hours_saved': 'Apontamento salvo',
        'project_saved': 'Projeto salvo',
        'comment_open': 'Abriu comentários',
        'comment_sent': 'Comentário enviado',
        'email_prepare': 'Preparou e-mail',
        'hours_updated': 'Apontamento alterado',
        'hours_deleted': 'Apontamento excluído',
        'project_completed': 'Projeto concluído',
      }[value] ??
      value;
}
