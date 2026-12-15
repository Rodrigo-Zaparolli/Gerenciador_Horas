import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/theme/app_appearance.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_visuals.dart';
import '../../domain/models/work_duration.dart';
import '../admin/account_access_controller.dart';
import 'hours_charts.dart';
import 'hours_data.dart';
import 'hours_export.dart';
import 'hours_filters.dart';
import 'hours_query_service.dart';
import 'hours_table.dart';
import '../project_deadlines/deadline_central.dart';

typedef HoursLoader = Future<HoursSnapshot> Function(
    bool Function() alive, void Function(int, int) progress);

class HoursCentralDialog extends StatefulWidget {
  const HoursCentralDialog(
      {super.key, required this.load, required this.authorized});
  final HoursLoader load;
  final bool Function(bool needsCompleted) authorized;

  static Future<void> show(BuildContext context) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final policy = AccountAccessController.instance;
    if (uid == null || !policy.allows('projects') || !policy.allows('hours')) {
      return;
    }
    final service = HoursQueryService();
    try {
      await showDialog<void>(
          context: context,
          barrierDismissible: false,
          barrierColor: Colors.black.withValues(alpha: .3),
          builder: (_) => HoursCentralDialog(
              authorized: (completed) =>
                  FirebaseAuth.instance.currentUser?.uid == uid &&
                  policy.allows('projects') &&
                  policy.allows('hours') &&
                  (!completed || policy.allows('completed')),
              load: (alive, progress) =>
                  service.load(uid: uid, alive: alive, progress: progress)));
    } finally {
      service.dispose();
    }
  }

  @override
  State<HoursCentralDialog> createState() => _HoursCentralDialogState();
}

class _HoursCentralDialogState extends State<HoursCentralDialog> {
  final _search = TextEditingController(), _scroll = ScrollController();
  HoursFilter _filter = HoursFilter();
  HoursSnapshot? _snapshot;
  List<HoursRow> _rows = [];
  Timer? _debounce;
  bool _busy = true, _maximized = false, _exporting = false, _detailed = false;
  int _generation = 0, _done = 0, _total = 0;
  String? _error;
  String _tab = 'Visão Geral', _bucket = 'Mês';
  static const _tabs = [
    'Visão Geral',
    'Por Projeto',
    'Por Cliente',
    'Por Trabalho',
    'Por Fase',
    'Por Período',
    'Lançamentos',
    'Análises'
  ];
  bool get _allowed =>
      widget.authorized(_snapshot?.projects.any((p) => p.archived) ?? false);
  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _generation++;
    _debounce?.cancel();
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final generation = ++_generation;
    setState(() {
      _busy = true;
      _error = null;
      _snapshot = null;
      _rows = [];
      _done = 0;
      _total = 0;
    });
    try {
      final snapshot = await widget.load(
          () =>
              mounted && generation == _generation && widget.authorized(false),
          (done, total) {
        if (mounted && generation == _generation) {
          setState(() {
            _done = done;
            _total = total;
          });
        }
      });
      if (!mounted ||
          generation != _generation ||
          !widget.authorized(snapshot.projects.any((p) => p.archived))) {
        return;
      }
      setState(() {
        _snapshot = snapshot;
        _rows = consolidateHours(snapshot, _filter);
      });
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() => _error =
            'Não foi possível concluir a leitura. Confira a conexão e suas permissões e tente atualizar.');
      }
    } finally {
      if (mounted && generation == _generation) setState(() => _busy = false);
    }
  }

  void _apply() {
    _debounce?.cancel();
    if (_snapshot != null) {
      setState(() => _rows = consolidateHours(_snapshot!, _filter));
    }
  }

  void _searchChanged(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      if (mounted) {
        _filter.search = text;
        _apply();
      }
    });
  }

  void _clear() {
    _search.clear();
    _filter = HoursFilter();
    _apply();
  }

  String get _description =>
      '${_rows.length} projetos · ${_filter.start == null ? 'Todo o período' : '${hoursDate(_filter.start)} a ${hoursDate(_filter.end)}'} · '
      'Planejamento total × realizadas no filtro · ${_filter.registration} · Pesquisa: ${_filter.search} · '
      'Cliente: ${_filter.client ?? 'Todos'} · Trabalho: ${_filter.work ?? 'Todos'} · Fase: ${_filter.phase ?? 'Todas'} · '
      '${_snapshot?.warnings.isNotEmpty == true ? 'RESULTADO PARCIAL: ${_snapshot!.warnings.join(' ')}' : 'Leitura completa'}';

  Future<void> _export(String format) async {
    if (_exporting || _busy || !_allowed || _snapshot == null) return;
    _filter.search = _search.text;
    _apply();
    setState(() => _exporting = true);
    try {
      await exportHours(List.unmodifiable(_rows),
          format: format,
          detailed: _detailed,
          description: _description,
          authorized: () => mounted && _allowed);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'Não foi possível gerar o relatório. Confira a conta e tente novamente.')));
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    final viewport = MediaQuery.sizeOf(context);
    final totals = HoursTotals(_rows);
    return BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 3, sigmaY: 3),
        child: Dialog(
            insetPadding: EdgeInsets.all(_maximized ? 8 : 16),
            backgroundColor: Colors.transparent,
            child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: viewport.width * (_maximized ? 0.99 : 0.93),
                height: viewport.height * (_maximized ? 0.98 : 0.92),
                decoration: AppVisuals.panel(radius: 22)
                    .copyWith(boxShadow: AppVisuals.shadows),
                child: ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: ListenableBuilder(
                        listenable: AccountAccessController.instance,
                        builder: (context, _) => Column(children: [
                              _header(),
                              Expanded(
                                  child: !_allowed
                                      ? Center(
                                          child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                              const Text(
                                                  'A conta ou as permissões mudaram. Recarregue a consulta.'),
                                              TextButton(
                                                  onPressed: _reload,
                                                  child:
                                                      const Text('Recarregar'))
                                            ]))
                                      : _busy
                                          ? Center(
                                              child: Column(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                  const CircularProgressIndicator(),
                                                  const SizedBox(height: 16),
                                                  Text(_total == 0
                                                      ? 'Lendo projetos e histórico…'
                                                      : 'Lendo histórico: $_done de $_total projetos')
                                                ]))
                                          : _error != null
                                              ? Center(
                                                  child: SingleChildScrollView(
                                                      child: Column(
                                                          mainAxisSize:
                                                              MainAxisSize.min,
                                                          children: [
                                                      Text(_error!),
                                                      const SizedBox(
                                                          height: 12),
                                                      FilledButton.icon(
                                                          onPressed: _reload,
                                                          icon: const Icon(
                                                              Icons.refresh),
                                                          label: const Text(
                                                              'Tentar novamente'))
                                                    ])))
                                              : _snapshot == null
                                                  ? const Center(
                                                      child: Text(
                                                          'Consulta indisponível.'))
                                                  : SingleChildScrollView(
                                                      controller: _scroll,
                                                      padding: const EdgeInsets
                                                          .fromLTRB(
                                                          18, 8, 18, 16),
                                                      child: Column(
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment
                                                                  .stretch,
                                                          children: [
                                                            _metrics(totals),
                                                            const SizedBox(
                                                                height: 14),
                                                            SingleChildScrollView(
                                                                scrollDirection:
                                                                    Axis
                                                                        .horizontal,
                                                                child: Row(
                                                                    children: [
                                                                      for (final tab
                                                                          in _tabs)
                                                                        Padding(
                                                                            padding:
                                                                                const EdgeInsets.only(right: 5),
                                                                            child: ChoiceChip(selected: _tab == tab, onSelected: (_) => setState(() => _tab = tab), label: Text(tab), avatar: Icon(_tabIcon(tab), size: 17)))
                                                                    ])),
                                                            const SizedBox(
                                                                height: 14),
                                                            HoursFilters(
                                                                snapshot:
                                                                    _snapshot!,
                                                                filter: _filter,
                                                                search: _search,
                                                                onChanged:
                                                                    _apply,
                                                                onSearch:
                                                                    _searchChanged,
                                                                onClear:
                                                                    _clear),
                                                            const SizedBox(
                                                                height: 14),
                                                            if (_tab ==
                                                                'Por Período') ...[
                                                              HoursCharts(
                                                                  rows: _rows,
                                                                  bucket:
                                                                      _bucket,
                                                                  onBucket: (v) =>
                                                                      setState(() =>
                                                                          _bucket =
                                                                              v)),
                                                              const SizedBox(
                                                                  height: 14)
                                                            ],
                                                            if (_tab ==
                                                                'Visão Geral')
                                                              _overview()
                                                            else if (_tab ==
                                                                'Por Projeto')
                                                              SizedBox(
                                                                  height: 440,
                                                                  child: HoursTable(
                                                                      rows:
                                                                          _rows))
                                                            else if (_tab ==
                                                                'Lançamentos')
                                                              SizedBox(
                                                                  height: 440,
                                                                  child: HoursPanel(
                                                                      child: HoursLogList(
                                                                          logs: _rows
                                                                              .expand((r) => r
                                                                                  .logs)
                                                                              .toList())))
                                                            else if (_tab ==
                                                                'Análises')
                                                              _analysis(totals)
                                                            else
                                                              _groups(),
                                                            const SizedBox(
                                                                height: 14),
                                                            _edesk(),
                                                          ]))),
                              _footer(),
                            ]))))));
  }

  /// Keep the working table first; supporting charts occupy the right rail.
  Widget _overview() => LayoutBuilder(builder: (context, constraints) {
        final charts = HoursCharts(
            rows: _rows,
            bucket: _bucket,
            onBucket: (value) => setState(() => _bucket = value));
        final table = SizedBox(height: 560, child: HoursTable(rows: _rows));
        if (constraints.maxWidth < 1000) {
          return Column(children: [table, const SizedBox(height: 14), charts]);
        }
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: table),
          const SizedBox(width: 14),
          SizedBox(width: 310, child: charts),
        ]);
      });

  IconData _tabIcon(String tab) => switch (tab) {
        'Por Cliente' => Icons.people_outline,
        'Por Trabalho' => Icons.layers_outlined,
        'Por Fase' => Icons.account_tree_outlined,
        'Por Período' => Icons.calendar_month_outlined,
        'Lançamentos' => Icons.list_alt,
        'Análises' => Icons.analytics_outlined,
        _ => Icons.dashboard_outlined
      };
  Widget _header() => Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: AppVisuals.panel(waves: true, radius: 0),
      child: Row(children: [
        Container(
            padding: const EdgeInsets.all(10),
            decoration: AppVisuals.iconTile(),
            child: Icon(Icons.access_time, color: AppPalette.accent, size: 26)),
        const SizedBox(width: 14),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Central de Horas dos Projetos',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: MediaQuery.sizeOf(context).width < 650 ? 16 : 22,
                  fontWeight: FontWeight.w800)),
          Text('Consulta consolidada de horas, trabalhos e desempenho.',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: AppPalette.secondary, fontSize: 11))
        ])),
        if (MediaQuery.sizeOf(context).width >= 800)
          OutlinedButton.icon(
              onPressed: _allowed ? _monthDeadlines : null,
              icon: const Icon(Icons.event_outlined, size: 18),
              label: const Text('Prazos do mês'))
        else
          IconButton(
              tooltip: 'Prazos do mês',
              onPressed: _allowed ? _monthDeadlines : null,
              icon: const Icon(Icons.event_outlined)),
        IconButton(
            tooltip: 'Atualizar dados',
            onPressed: _busy ? null : _reload,
            icon: const Icon(Icons.refresh)),
        IconButton(
            tooltip: _maximized ? 'Restaurar tamanho' : 'Maximizar',
            onPressed: () => setState(() => _maximized = !_maximized),
            icon: Icon(_maximized ? Icons.fullscreen_exit : Icons.fullscreen)),
        IconButton(
            tooltip: 'Fechar Central de Horas',
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close))
      ]));
  void _monthDeadlines() => showDialog<void>(
      context: context, builder: (_) => const DeadlineCentral(monthOnly: true));

  Widget _metrics(HoursTotals t) {
    final entries = <({
      String label,
      String value,
      String sub,
      IconData icon,
      Color color
    })>[
      (
        label: 'Projetos',
        value: '${t.projects}',
        sub: '${t.active} ativos · ${t.completed} finalizados',
        icon: Icons.folder_outlined,
        color: AppPalette.accent
      ),
      (
        label: 'Trabalhos',
        value: '${t.works}',
        sub: 'Vínculos existentes',
        icon: Icons.layers_outlined,
        color: AppVisuals.violet
      ),
      (
        label: 'Planejadas',
        value: WorkDuration.format(t.planned),
        sub: 'Orçamento total selecionado',
        icon: Icons.calendar_month,
        color: AppPalette.primary
      ),
      (
        label: 'Realizadas',
        value: WorkDuration.format(t.actual),
        sub: 'No período e filtros',
        icon: Icons.task_alt,
        color: AppPalette.success
      ),
      (
        label: 'Saldo de horas',
        value: WorkDuration.format(t.balance),
        sub: 'Excedentes: ${WorkDuration.format(t.excess)}',
        icon: Icons.hourglass_empty,
        color: t.balance < 0 ? AppPalette.danger : AppPalette.warning
      ),
      (
        label: 'Consumo de horas',
        value: t.ratio == null
            ? 'Sem previsão'
            : '${(t.ratio! * 100).toStringAsFixed(1)}%',
        sub: 'Não é conclusão física',
        icon: Icons.donut_large,
        color: t.actual > t.planned ? AppPalette.danger : AppPalette.accent
      )
    ];
    return LayoutBuilder(builder: (context, c) {
      final width = c.maxWidth >= 1100
          ? (c.maxWidth - 50) / 6
          : c.maxWidth >= 700
              ? (c.maxWidth - 20) / 3
              : (c.maxWidth - 10) / 2;
      return Wrap(spacing: 10, runSpacing: 10, children: [
        for (final e in entries)
          SizedBox(
              width: width,
              height: 88,
              child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: AppVisuals.panel(accent: e.color, radius: 13),
                  child: Row(children: [
                    Icon(e.icon, color: e.color, size: 27),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                          Text(e.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style:
                                  const TextStyle(fontSize: 11, height: 1.2)),
                          FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(e.value,
                                  style: TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                      color: e.color))),
                          Text(e.sub,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 9, color: AppPalette.secondary))
                        ]))
                  ])))
      ]);
    });
  }

  Widget _groups() {
    final dimension = _tab == 'Por Período' ? 'Por Período' : _tab;
    final groups = hoursGroups(_rows, dimension);
    final sorted = groups.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Column(children: [
      HoursRanking(
          groups: groups,
          title: 'Horas realizadas · $dimension',
          onSelect: _selectGroup),
      const SizedBox(height: 12),
      SizedBox(
          height: 300,
          child: ListView.builder(
              itemCount: sorted.length,
              itemBuilder: (context, i) => ListTile(
                  dense: true,
                  title: Text(sorted[i].key),
                  trailing: Text(WorkDuration.format(sorted[i].value)),
                  onTap: () => _selectGroup(sorted[i].key))))
    ]);
  }

  void _selectGroup(String label) {
    if (_tab == 'Por Cliente') {
      _filter.client = label;
      _apply();
    } else if (_tab == 'Por Trabalho') {
      _filter.work = label;
      _apply();
    } else if (_tab == 'Por Fase' && label != 'Sem vínculo de fase') {
      _filter.phase = label;
      _apply();
    } else if (_tab == 'Por Período') {
      final parts = label.split('-');
      final y = int.parse(parts[0]), m = int.parse(parts[1]);
      _filter.start = DateTime(y, m);
      _filter.end = DateTime(y, m + 1, 0);
      _apply();
    }
  }

  Widget _analysis(HoursTotals totals) {
    final usage = {
      for (final r in _rows)
        '${r.source.project.id} · ${r.source.project.client}': r.actual
    };
    final excess = {
      for (final r in _rows.where((r) => r.excess > 0))
        '${r.source.project.id} · ${r.source.project.client}': r.excess
    };
    final balance = {
      for (final r in _rows.where((r) => r.balance > 0))
        '${r.source.project.id} · ${r.source.project.client}': r.balance
    };
    void select(String label) {
      _filter.project = label.split(' · ').first;
      _apply();
      setState(() => _tab = 'Por Projeto');
    }

    return Column(children: [
      HoursRanking(
          groups: usage, title: 'Maiores volumes realizados', onSelect: select),
      const SizedBox(height: 12),
      HoursRanking(
          groups: excess,
          title: 'Projetos com horas excedentes',
          onSelect: select),
      const SizedBox(height: 12),
      HoursRanking(
          groups: balance,
          title: 'Saldo disponível por projeto',
          onSelect: select)
    ]);
  }

  Widget _edesk() {
    final ids = _rows.map((r) => r.source.project.id).toSet();
    final operations = _snapshot!.operations
        .where((op) =>
            op['action'] == 'horas' &&
            op['sending'] == true &&
            op['project']
                .toString()
                .split(',')
                .map((s) => s.trim())
                .any(ids.contains))
        .toList();
    return HoursPanel(
        child: ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: const Text('Consulta E-Desk',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
            subtitle: const Text(
                'Registro local não comprova envio. Operações recentes não equivalem a horas sincronizadas.',
                style: TextStyle(fontSize: 11)),
            children: [
          const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                  'Até 200 operações recentes da conta; sem alteração ou envio. Filtro por projeto. Não há comprovante individual de horas neste modelo.')),
          if (operations.isEmpty)
            const Padding(
                padding: EdgeInsets.all(12),
                child: Text(
                    'Nenhuma operação de horas disponível para estes projetos.')),
          for (final op in operations.take(20))
            ListTile(
                dense: true,
                title: Text(
                    'Solicitação ${op['project']} · ${op['entries']} lançamentos na operação'),
                subtitle: Text('${op['created']}'),
                trailing: Text(switch (op['state']) {
                  'confirmed' => 'Confirmada',
                  'failed' => 'Não confirmada',
                  'uncertain' => 'Conferir no E-Desk',
                  _ => 'Pendente / conferir'
                }))
        ]));
  }

  Widget _footer() => Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      decoration: BoxDecoration(
          color: AppPalette.accent.withValues(alpha: .04),
          border: Border(top: BorderSide(color: AppPalette.border))),
      child: Wrap(
          spacing: 10,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (_snapshot != null && _allowed)
              Text(
                  'Leitura ${hoursDate(_snapshot!.loadedAt)} · ${_snapshot!.loadedAt.hour.toString().padLeft(2, '0')}:${_snapshot!.loadedAt.minute.toString().padLeft(2, '0')}',
                  style: const TextStyle(fontSize: 10)),
            if (_snapshot?.warnings.isNotEmpty == true && _allowed)
              TextButton.icon(
                  onPressed: () => showDialog<void>(
                      context: context,
                      builder: (_) => AlertDialog(
                              title: const Text('Consulta parcial / avisos'),
                              content: SingleChildScrollView(
                                  child: SelectableText(
                                      _snapshot!.warnings.join('\n\n'))),
                              actions: [
                                TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: const Text('Fechar'))
                              ])),
                  icon: Icon(Icons.warning_amber, color: AppPalette.warning),
                  label: const Text('Ver avisos')),
            DropdownButton<bool>(
                value: _detailed,
                isDense: true,
                items: const [
                  DropdownMenuItem(value: false, child: Text('Consolidado')),
                  DropdownMenuItem(value: true, child: Text('Lançamentos'))
                ],
                onChanged:
                    _exporting ? null : (v) => setState(() => _detailed = v!)),
            PopupMenuButton<String>(
                enabled: !_busy && !_exporting && _allowed && _snapshot != null,
                onSelected: _export,
                itemBuilder: (_) => [
                      const PopupMenuItem(
                          value: 'xlsx', child: Text('Exportar Excel')),
                      const PopupMenuItem(
                          value: 'csv', child: Text('Exportar CSV'))
                    ],
                child: const Chip(
                    avatar: Icon(Icons.download_outlined, size: 18),
                    label: Text('Exportar'))),
            OutlinedButton.icon(
                onPressed: _busy || _exporting || !_allowed || _snapshot == null
                    ? null
                    : () => _export('pdf'),
                icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                label: Text(_exporting ? 'Gerando…' : 'Gerar PDF')),
            OutlinedButton.icon(
                onPressed: _busy || _exporting || !_allowed || _snapshot == null
                    ? null
                    : () => _export('print'),
                icon: const Icon(Icons.print_outlined, size: 18),
                label: const Text('Imprimir')),
            FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Fechar'))
          ]));
}
