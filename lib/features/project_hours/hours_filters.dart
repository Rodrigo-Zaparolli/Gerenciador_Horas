import 'package:flutter/material.dart';
import 'hours_data.dart';

/// Calendar ranges are local dates; inclusive end is used by HoursFilter.
({DateTime? start, DateTime? end}) hoursPeriod(String key, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final week = today.subtract(Duration(days: today.weekday - 1));
  return switch (key) {
    'Hoje' => (start: today, end: today),
    'Ontem' => (
        start: today.subtract(const Duration(days: 1)),
        end: today.subtract(const Duration(days: 1))
      ),
    'Esta semana' => (start: week, end: week.add(const Duration(days: 6))),
    'Semana anterior' => (
        start: week.subtract(const Duration(days: 7)),
        end: week.subtract(const Duration(days: 1))
      ),
    'Este mês' => (
        start: DateTime(now.year, now.month),
        end: DateTime(now.year, now.month + 1, 0)
      ),
    'Mês anterior' => (
        start: DateTime(now.year, now.month - 1),
        end: DateTime(now.year, now.month, 0)
      ),
    'Últimos 30 dias' => (
        start: today.subtract(const Duration(days: 29)),
        end: today
      ),
    'Este ano' => (start: DateTime(now.year), end: DateTime(now.year, 12, 31)),
    _ => (start: null, end: null),
  };
}

class HoursFilters extends StatelessWidget {
  const HoursFilters(
      {super.key,
      required this.snapshot,
      required this.filter,
      required this.search,
      required this.onChanged,
      required this.onSearch,
      required this.onClear});
  final HoursSnapshot snapshot;
  final HoursFilter filter;
  final TextEditingController search;
  final VoidCallback onChanged, onClear;
  final ValueChanged<String> onSearch;
  Widget _select(String label, String? value, Iterable<String> values,
      ValueChanged<String?> changed,
      {double width = 190}) {
    final sorted = values.toSet().toList()..sort();
    return SizedBox(
        width: width,
        child: DropdownButtonFormField<String>(
            key: ValueKey('$label/$value/${sorted.join('|')}'),
            isExpanded: true,
            initialValue: value,
            decoration: InputDecoration(
                labelText: label,
                isDense: true,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 12)),
            items: [
              const DropdownMenuItem(value: null, child: Text('Todos')),
              for (final v in sorted)
                DropdownMenuItem(
                    value: v,
                    child:
                        Text(v, maxLines: 1, overflow: TextOverflow.ellipsis))
            ],
            onChanged: changed));
  }

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Wrap(
            spacing: 10,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                  width: 280,
                  child: TextField(
                      controller: search,
                      onChanged: onSearch,
                      decoration: const InputDecoration(
                          isDense: true,
                          prefixIcon: Icon(Icons.search),
                          hintText: 'ID, cliente, trabalho ou descrição…'))),
              SizedBox(
                  width: 180,
                  child: DropdownButtonFormField<String>(
                      initialValue: filter.lifecycle,
                      key: ValueKey(filter.lifecycle),
                      isExpanded: true,
                      decoration: const InputDecoration(
                          labelText: 'Status', isDense: true),
                      items: [
                        const DropdownMenuItem(
                            value: 'all', child: Text('Todos os projetos')),
                        const DropdownMenuItem(
                            value: 'active', child: Text('Ativos')),
                        const DropdownMenuItem(
                            value: 'completed', child: Text('Finalizados')),
                        for (final status in {
                          ...snapshot.projects.map((p) => p.project.status),
                          if (!['all', 'active', 'completed']
                              .contains(filter.lifecycle))
                            filter.lifecycle
                        })
                          DropdownMenuItem(value: status, child: Text(status))
                      ],
                      onChanged: (v) {
                        filter.lifecycle = v!;
                        onChanged();
                      })),
              _select('Cliente', filter.client,
                  snapshot.projects.map((p) => p.project.client), (v) {
                filter.client = v;
                onChanged();
              }),
              PopupMenuButton<String>(
                  tooltip: 'Atalhos de período',
                  onSelected: (key) {
                    if (key == 'Personalizado') {
                      _customPeriod(context);
                    } else {
                      final range = hoursPeriod(key, DateTime.now());
                      filter.start = range.start;
                      filter.end = range.end;
                      onChanged();
                    }
                  },
                  itemBuilder: (_) => [
                        for (final key in [
                          'Hoje',
                          'Ontem',
                          'Esta semana',
                          'Semana anterior',
                          'Este mês',
                          'Mês anterior',
                          'Últimos 30 dias',
                          'Este ano',
                          'Todo o período',
                          'Personalizado'
                        ])
                          PopupMenuItem(value: key, child: Text(key))
                      ],
                  child: Chip(
                      avatar: const Icon(Icons.calendar_month, size: 18),
                      label: Text(filter.start == null
                          ? 'Todo o período'
                          : '${_date(filter.start!)} – ${_date(filter.end!)}'))),
              OutlinedButton.icon(
                  onPressed: () => _advanced(context),
                  icon: const Icon(Icons.tune, size: 18),
                  label: const Text('Filtros')),
              TextButton.icon(
                  onPressed: onClear,
                  icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
                  label: const Text('Limpar'))
            ]),
        const SizedBox(height: 8),
        Text(
            'Planejamento total dos projetos/trabalhos selecionados × realizadas no período. Consumo não representa conclusão física.',
            style: Theme.of(context).textTheme.bodySmall),
        if (filter.project != null ||
            filter.work != null ||
            filter.phase != null ||
            filter.workItem != null ||
            filter.balance != 'all' ||
            filter.registration != 'registered')
          Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                  'Filtros ativos: ${[
                    filter.project,
                    filter.work,
                    filter.phase,
                    filter.workItem,
                    if (filter.balance != 'all')
                      filter.balance == 'positive'
                          ? 'Com saldo'
                          : 'Com excedentes',
                    if (filter.registration != 'registered')
                      filter.registration == 'all'
                          ? 'Incluindo elaboração'
                          : 'Somente em elaboração'
                  ].whereType<String>().join(' · ')}',
                  style: Theme.of(context).textTheme.bodySmall))
      ]);
  String _date(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  Future<void> _customPeriod(BuildContext context) async {
    final range = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2000),
        lastDate: DateTime(2100),
        initialDateRange: filter.start == null
            ? null
            : DateTimeRange(start: filter.start!, end: filter.end!));
    if (range != null) {
      filter.start = range.start;
      filter.end = range.end;
      onChanged();
    }
  }

  Future<void> _advanced(BuildContext context) async {
    final draft = HoursFilter()
      ..project = filter.project
      ..work = filter.work
      ..phase = filter.phase
      ..workItem = filter.workItem
      ..balance = filter.balance
      ..registration = filter.registration;
    final saved = await showDialog<bool>(
        context: context,
        builder: (context) => StatefulBuilder(
            builder: (context, setState) => AlertDialog(
                    title: const Text('Filtros da Central de Horas'),
                    content: SizedBox(
                        width: 500,
                        child: SingleChildScrollView(
                            child: Wrap(spacing: 12, runSpacing: 20, children: [
                          _select(
                              'Projeto',
                              draft.project,
                              snapshot.projects.map((p) => p.project.id),
                              (v) => setState(() => draft.project = v)),
                          _select(
                              'Trabalho',
                              draft.work,
                              snapshot.projects
                                  .expand((p) => p.project.subTasks ?? [])
                                  .map((t) => t.stage),
                              (v) => setState(() => draft.work = v)),
                          _select(
                              'Fase vinculada',
                              draft.phase,
                              snapshot.projects
                                  .expand((p) => p.project.subTasks ?? [])
                                  .map((t) => t.phaseSendName),
                              (v) => setState(() => draft.phase = v)),
                          _select(
                              'Vínculo / WorkItem',
                              draft.workItem,
                              snapshot.logs.map((l) => l.targetId),
                              (v) => setState(() => draft.workItem = v)),
                          SizedBox(
                              width: 200,
                              child: DropdownButtonFormField<String>(
                                  initialValue: draft.balance,
                                  isExpanded: true,
                                  decoration:
                                      const InputDecoration(labelText: 'Saldo'),
                                  items: const [
                                    DropdownMenuItem(
                                        value: 'all', child: Text('Todos')),
                                    DropdownMenuItem(
                                        value: 'positive',
                                        child: Text('Saldo positivo')),
                                    DropdownMenuItem(
                                        value: 'excess',
                                        child: Text('Horas excedentes'))
                                  ],
                                  onChanged: (v) =>
                                      setState(() => draft.balance = v!))),
                          SizedBox(
                              width: 200,
                              child: DropdownButtonFormField<String>(
                                  initialValue: draft.registration,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                      labelText: 'Registro no sistema'),
                                  items: const [
                                    DropdownMenuItem(
                                        value: 'registered',
                                        child: Text('Registrados')),
                                    DropdownMenuItem(
                                        value: 'draft',
                                        child: Text('Em elaboração')),
                                    DropdownMenuItem(
                                        value: 'all', child: Text('Todos'))
                                  ],
                                  onChanged: (v) =>
                                      setState(() => draft.registration = v!))),
                          const Text(
                              'WorkItem usa o vínculo original salvo no apontamento, não um novo nível de cadastro.\nSituação individual de envio ao E-Desk indisponível neste modelo; não será deduzida do registro local.')
                        ]))),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Cancelar')),
                      FilledButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('Aplicar'))
                    ])));
    if (saved == true) {
      filter.project = draft.project;
      filter.work = draft.work;
      filter.phase = draft.phase;
      filter.workItem = draft.workItem;
      filter.balance = draft.balance;
      filter.registration = draft.registration;
      onChanged();
    }
  }
}
