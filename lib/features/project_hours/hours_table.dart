import 'package:flutter/material.dart';
import '../../core/theme/app_palette.dart';
import '../../domain/models/dashboard_models.dart';
import '../../domain/models/project_hours_summary.dart';
import '../../domain/models/work_duration.dart';
import 'hours_data.dart';

String hoursDate(DateTime? date) => date == null
    ? '—'
    : '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

class HoursTable extends StatefulWidget {
  const HoursTable({super.key, required this.rows});
  final List<HoursRow> rows;
  @override
  State<HoursTable> createState() => _HoursTableState();
}

class _HoursTableState extends State<HoursTable> {
  final _horizontal = ScrollController(), _vertical = ScrollController();
  final _expanded = <String>{};
  final _widths = <double>[
    48,
    112,
    290,
    85,
    120,
    120,
    115,
    115,
    180,
    130,
    120,
    80
  ];
  final _titles = [
    '',
    'Projeto',
    'Cliente / nome do projeto',
    'Trabalhos',
    'Planejadas',
    'Realizadas',
    'Saldo',
    'Excedentes',
    'Consumo',
    'Status',
    'Último registro',
    'Detalhes'
  ];
  final _visible = <int>{0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11};
  int _page = 0, _size = 10, _sort = 1;
  bool _ascending = true;
  @override
  void dispose() {
    _horizontal.dispose();
    _vertical.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant HoursTable oldWidget) {
    super.didUpdateWidget(oldWidget);
    _page = _page.clamp(0, (widget.rows.length - 1).clamp(0, 1 << 30) ~/ _size);
  }

  Comparable<Object> _value(HoursRow row) => switch (_sort) {
        2 => row.source.project.client as Comparable<Object>,
        3 => row.matchedTasks.length as Comparable<Object>,
        4 => row.planned as Comparable<Object>,
        5 => row.actual as Comparable<Object>,
        6 => row.balance as Comparable<Object>,
        7 => row.excess as Comparable<Object>,
        8 => (row.ratio ?? -1) as Comparable<Object>,
        9 => row.source.project.status as Comparable<Object>,
        10 => (row.last?.millisecondsSinceEpoch ?? 0) as Comparable<Object>,
        _ => row.source.project.id as Comparable<Object>,
      };
  Widget _cell(int i, Widget child) => SizedBox(
      width: _widths[i],
      child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: child));
  Widget _text(String s, {Color? color, bool bold = false}) => Text(s,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
          fontSize: 12,
          color: color ?? AppPalette.text,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w400));
  void _toggle(String id) => setState(
      () => _expanded.contains(id) ? _expanded.remove(id) : _expanded.add(id));

  @override
  Widget build(BuildContext context) {
    final sorted = [...widget.rows]..sort((a, b) => _ascending
        ? _value(a).compareTo(_value(b))
        : _value(b).compareTo(_value(a)));
    final columns = _visible.toList()..sort();
    final width = columns.fold<double>(0, (n, i) => n + _widths[i]);
    final totals = HoursTotals(sorted);
    final count = (sorted.length / _size).ceil().clamp(1, 1 << 30);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(
            child: Text(
                '${sorted.length} projetos · arraste as divisórias para ajustar colunas',
                style: TextStyle(fontSize: 11, color: AppPalette.secondary))),
        PopupMenuButton<int>(
            tooltip: 'Colunas visíveis',
            icon: const Icon(Icons.view_column_outlined),
            onSelected: (i) => setState(() =>
                _visible.contains(i) ? _visible.remove(i) : _visible.add(i)),
            itemBuilder: (_) => [
                  for (var i = 3; i < 11; i++)
                    CheckedPopupMenuItem(
                        value: i,
                        checked: _visible.contains(i),
                        child: Text(_titles[i]))
                ])
      ]),
      Expanded(
          child: Scrollbar(
              controller: _horizontal,
              thumbVisibility: true,
              notificationPredicate: (n) => n.metrics.axis == Axis.horizontal,
              child: SingleChildScrollView(
                  controller: _horizontal,
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                      width: width,
                      child: Column(children: [
                        Container(
                            color: AppPalette.header,
                            child: Row(children: [
                              for (final i in columns)
                                SizedBox(
                                    width: _widths[i],
                                    height: 42,
                                    child: Stack(children: [
                                      Positioned.fill(
                                          child: InkWell(
                                              onTap: i == 0 || i == 11
                                                  ? null
                                                  : () => setState(() {
                                                        if (_sort == i) {
                                                          _ascending =
                                                              !_ascending;
                                                        } else {
                                                          _sort = i;
                                                          _ascending = true;
                                                        }
                                                      }),
                                              child: Padding(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                      horizontal: 10),
                                                  child: Align(
                                                      alignment:
                                                          Alignment.centerLeft,
                                                      child: _text(
                                                          '${_titles[i]}${_sort == i ? (_ascending ? ' ↑' : ' ↓') : ''}',
                                                          bold: true))))),
                                      Positioned(
                                          right: 0,
                                          top: 0,
                                          bottom: 0,
                                          child: MouseRegion(
                                              cursor: SystemMouseCursors
                                                  .resizeColumn,
                                              child: GestureDetector(
                                                  behavior:
                                                      HitTestBehavior.opaque,
                                                  onHorizontalDragUpdate: (d) =>
                                                      setState(() => _widths[
                                                          i] = (_widths[i] +
                                                              d.delta.dx)
                                                          .clamp(48, 600)),
                                                  child: const SizedBox(
                                                      width: 8))))
                                    ]))
                            ])),
                        Expanded(
                            child: sorted.isEmpty
                                ? const Center(
                                    child: Text(
                                        'Nenhum projeto corresponde aos filtros.'))
                                : ListView.builder(
                                    controller: _vertical,
                                    itemCount: sorted
                                        .skip(_page * _size)
                                        .take(_size)
                                        .length,
                                    itemBuilder: (context, index) {
                                      final row = sorted[_page * _size + index];
                                      final p = row.source.project;
                                      final color = row.excess > 0
                                          ? AppPalette.danger
                                          : AppPalette.success;
                                      final cells = <Widget>[
                                        Icon(
                                            _expanded.contains(p.id)
                                                ? Icons.expand_more
                                                : Icons.chevron_right,
                                            size: 18,
                                            color: AppPalette.accent),
                                        _text(p.id,
                                            bold: true,
                                            color: AppPalette.accent),
                                        _text(p.client, bold: true),
                                        _text('${row.matchedTasks.length}'),
                                        _text(WorkDuration.format(row.planned)),
                                        _text(WorkDuration.format(row.actual),
                                            color: AppPalette.accent,
                                            bold: true),
                                        _text(WorkDuration.format(row.balance),
                                            color: color),
                                        _text(WorkDuration.format(row.excess),
                                            color: row.excess > 0
                                                ? AppPalette.danger
                                                : AppPalette.secondary),
                                        Row(children: [
                                          Expanded(
                                              child: LinearProgressIndicator(
                                                  value: (row.ratio ?? 0)
                                                      .clamp(0, 1),
                                                  minHeight: 6,
                                                  color: color,
                                                  backgroundColor:
                                                      AppPalette.border)),
                                          const SizedBox(width: 8),
                                          _text(row.ratio == null
                                              ? '—'
                                              : '${(row.ratio! * 100).toStringAsFixed(1)}%')
                                        ]),
                                        _text(row.source.archived
                                            ? 'Finalizado'
                                            : p.status),
                                        _text(hoursDate(row.last)),
                                        IconButton(
                                            tooltip:
                                                'Ver trabalhos e lançamentos',
                                            onPressed: () => _toggle(p.id),
                                            icon: const Icon(
                                                Icons.account_tree_outlined,
                                                size: 18))
                                      ];
                                      return Column(children: [
                                        Material(
                                            color: index.isEven
                                                ? AppPalette.subtle
                                                : Colors.transparent,
                                            child: InkWell(
                                                hoverColor: AppPalette.accent
                                                    .withValues(alpha: .09),
                                                onTap: () => _toggle(p.id),
                                                child: Row(children: [
                                                  for (final i in columns)
                                                    _cell(i, cells[i])
                                                ]))),
                                        if (_expanded.contains(p.id))
                                          Container(
                                              width: width,
                                              padding: const EdgeInsets.all(14),
                                              color: AppPalette.accent
                                                  .withValues(alpha: .04),
                                              child: Material(
                                                  color: Colors.transparent,
                                                  child: HoursWorkDetails(
                                                      row: row)))
                                      ]);
                                    }))
                      ]))))),
      Container(
          padding: const EdgeInsets.all(10),
          color: AppPalette.accent.withValues(alpha: .08),
          child: Wrap(spacing: 24, runSpacing: 6, children: [
            _text('Totais · ${totals.projects} projetos', bold: true),
            _text('Planejadas ${WorkDuration.format(totals.planned)}'),
            _text('Realizadas ${WorkDuration.format(totals.actual)}',
                bold: true),
            _text('Saldo ${WorkDuration.format(totals.balance)}',
                color: totals.balance < 0
                    ? AppPalette.danger
                    : AppPalette.success),
            _text('Excedentes ${WorkDuration.format(totals.excess)}')
          ])),
      Wrap(
          alignment: WrapAlignment.end,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text('Por página ', style: TextStyle(fontSize: 11)),
            DropdownButton<int>(
                value: _size,
                items: [
                  for (final n in [10, 25, 50, 100])
                    DropdownMenuItem(value: n, child: Text('$n'))
                ],
                onChanged: (n) => setState(() {
                      _size = n!;
                      _page = 0;
                    })),
            IconButton(
                tooltip: 'Página anterior',
                onPressed: _page > 0 ? () => setState(() => _page--) : null,
                icon: const Icon(Icons.chevron_left)),
            Text('${_page + 1} / $count'),
            IconButton(
                tooltip: 'Próxima página',
                onPressed:
                    _page + 1 < count ? () => setState(() => _page++) : null,
                icon: const Icon(Icons.chevron_right))
          ])
    ]);
  }
}

class HoursWorkDetails extends StatelessWidget {
  const HoursWorkDetails({super.key, required this.row});
  final HoursRow row;
  @override
  Widget build(BuildContext context) {
    final resolve = ProjectHoursSummary.taskResolver(row.source.project);
    final grouped = <String, List<TimeLog>>{};
    for (final log in row.logs) {
      grouped.putIfAbsent(resolve(log) ?? '', () => []).add(log);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Trabalhos de ${row.source.project.id}',
          style: const TextStyle(fontWeight: FontWeight.bold)),
      for (final task in row.matchedTasks)
        ExpansionTile(
            key: PageStorageKey('${row.source.project.id}/${task.subId}'),
            title: Text('${task.subId} · ${task.stage}',
                style:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            subtitle: Text(
                'Fase: ${task.phaseSendName} · Previsto: ${task.estimatedHours} · Realizado: ${WorkDuration.format((grouped[task.subId] ?? []).fold(0, (n, l) => n + WorkDuration.minutes(l)))}',
                style: const TextStyle(fontSize: 11)),
            children: [_activities(grouped[task.subId] ?? [])]),
      if (grouped.containsKey(''))
        ExpansionTile(
            title: const Text('Lançamentos sem trabalho atual identificado'),
            subtitle: const Text(
                'Incluídos nos totais do projeto; o vínculo original foi preservado.'),
            children: [_activities(grouped['']!)])
    ]);
  }

  Widget _activities(List<TimeLog> logs) => Material(
      color: AppPalette.surface,
      child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Atividades registradas · ${logs.length} apontamentos',
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
            const SizedBox(height: 8),
            SizedBox(
                height:
                    logs.isEmpty ? 48 : (logs.length * 100.0).clamp(100, 300),
                child: HoursLogList(logs: logs)),
          ])));
}

class HoursLogList extends StatelessWidget {
  const HoursLogList({super.key, required this.logs});
  final List<TimeLog> logs;
  @override
  Widget build(BuildContext context) {
    final sorted = [...logs]..sort((a, b) => b.date.compareTo(a.date));
    return sorted.isEmpty
        ? const Center(child: Text('Nenhum lançamento neste filtro.'))
        : ListView.builder(
            primary: false,
            // ExpansionTile stores a bool in PageStorage; do not reuse it
            // as this nested list's scroll offset.
            key: PageStorageKey<String>(
                'hours-logs-${sorted.first.projectId}-${sorted.first.targetId}'),
            itemCount: sorted.length,
            itemBuilder: (context, i) {
              final l = sorted[i];
              return Material(
                  color: Colors.transparent,
                  child: ListTile(
                      dense: true,
                      leading: Icon(l.isRegistered ? Icons.check_circle_outline : Icons.pending_outlined,
                          color: l.isRegistered
                              ? AppPalette.success
                              : AppPalette.warning),
                      title: Text(
                          '${l.dateFormatted} · ${l.startTime} – ${l.endTime} · ${WorkDuration.format(WorkDuration.minutes(l))}',
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.bold)),
                      subtitle: Text(
                          '${l.projectId} · ${l.taskName ?? l.targetId}\n${l.description ?? ''}',
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis),
                      trailing: Tooltip(
                          message: l.isRegistered
                              ? 'Registrado no sistema; não comprova envio ao E-Desk.'
                              : 'Apontamento em elaboração.',
                          child: Text(l.isRegistered ? 'Registrado' : 'Em elaboração',
                              style: const TextStyle(fontSize: 10))),
                      onTap: () => showDialog<void>(
                          context: context,
                          builder: (_) => AlertDialog(title: Text('${l.projectId} · ${l.taskName ?? l.targetId}'), content: SingleChildScrollView(child: SelectableText('${l.dateFormatted} · ${l.startTime} – ${l.endTime}\nDuração: ${WorkDuration.format(WorkDuration.minutes(l))}\nTipo: ${l.typeHs ?? 'Não informado'}\nVínculo original: ${l.targetId}\n\n${l.description ?? ''}')), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Fechar'))]))));
            });
  }
}
