import 'spreadsheet_mirror.dart';
import 'package:flutter/material.dart';
import 'catalog_panel_settings.dart';
import 'catalog_attendance_editor.dart';

/// Reads the configured attendance area, without interpreting checklist cells.
class CatalogScheduleTasks extends StatefulWidget {
  const CatalogScheduleTasks(
      {super.key,
      required this.call,
      required this.allowed,
      required this.identity,
      required this.sheet,
      required this.range,
      required this.search,
      required this.filter,
      this.onSaved,
      this.mirrorOwner,
      this.mirrorProject,
      this.mirrorRevision});
  final Future<Map<String, dynamic>> Function(Map<String, dynamic>) call;
  final bool Function() allowed;
  final String identity, sheet, range, search, filter;
  final VoidCallback? onSaved;
  final String? mirrorOwner, mirrorProject, mirrorRevision;
  String get mirrorSection => 'catalog-attendance|$sheet|$range';
  @override
  State<CatalogScheduleTasks> createState() => CatalogScheduleTasksState();
}

List<List<String>> catalogAttendanceRows(List<Map<String, dynamic>> fields,
    String range, String search, String filter) {
  if (!validCatalogRange(range)) {
    return [];
  }
  final bounds =
      RegExp(r'^([A-Z]+)(\d+):([A-Z]+)(\d+)$').firstMatch(range.toUpperCase())!;
  int column(String s) => s.codeUnits.fold(0, (a, b) => a * 26 + b - 64);
  final left = column(bounds[1]!), right = column(bounds[3]!);
  final rows = <int, Map<int, String>>{};
  for (final field in fields) {
    final match = RegExp(r'^([A-Z]+)(\d+)$').firstMatch('${field['cell']}');
    if (match == null) {
      continue;
    }
    final r = int.parse(match[2]!), c = column(match[1]!);
    if (r < int.parse(bounds[2]!) ||
        r > int.parse(bounds[4]!) ||
        c < left ||
        c > right) {
      continue;
    }
    (rows[r] ??= {})[c] = '${field['display'] ?? field['value'] ?? ''}';
  }
  return (rows.keys.toList()..sort())
      .map((r) => [for (int c = left; c <= right; c++) rows[r]![c] ?? ''])
      .where((r) {
    // Date rows only: exclude headings, empty areas and the Excel total row.
    if (r.length != 8 || !RegExp(r'\d{1,2}/\d{1,2}/\d{2,4}').hasMatch(r[0])) {
      return false;
    }
    final status = r[6].trim().toLowerCase();
    final done = status.startsWith('realiz') || status.startsWith('conclu');
    return r.join(' ').toLowerCase().contains(search.toLowerCase()) &&
        (filter == 'Todas' || (filter == 'Pendentes' ? !done : done));
  }).toList();
}

class CatalogScheduleTasksState extends State<CatalogScheduleTasks> {
  List<Map<String, dynamic>> fields = [];
  bool loading = false, fromSavedCopy = false;
  String? error;
  int epoch = 0;
  String? loadedRevision;
  @override
  void initState() {
    super.initState();
    load(useSaved: true);
  }

  @override
  void didUpdateWidget(covariant CatalogScheduleTasks oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.identity != widget.identity ||
        oldWidget.mirrorRevision != widget.mirrorRevision ||
        oldWidget.mirrorOwner != widget.mirrorOwner) {
      load(useSaved: true);
    }
  }

  Future<void> load({bool useSaved = false}) async {
    final current = ++epoch;
    if (!widget.allowed()) return;
    if (useSaved) {
      final cached = SpreadsheetMirror.read(widget.mirrorOwner,
          widget.mirrorProject ?? '', widget.identity, widget.mirrorSection,
          revision: widget.mirrorRevision);
      if (cached?['fields'] is List) {
        setState(() {
          loadedRevision = cached!['revision'] as String?;
          fields = (cached['fields'] as List)
              .whereType<Map>()
              .map((f) => Map<String, dynamic>.from(f))
              .toList();
          loading = false;
          fromSavedCopy = true;
          error = null;
        });
        return;
      }
    }
    setState(() {
      loading = true;
      error = null;
      fields = [];
    });
    try {
      if (!validCatalogRange(widget.range)) {
        throw StateError('Confira o intervalo dos atendimentos.');
      }
      final match =
          RegExp(r'^([A-Z]+)(\d+):([A-Z]+)(\d+)$').firstMatch(widget.range)!;
      final column =
          match[1]!.codeUnits.fold<int>(0, (a, b) => a * 26 + b - 64);
      if (match[1] != 'B' || match[3] != 'I') {
        throw StateError(
            'Selecione as oito colunas dos atendimentos: B at\u00e9 I.');
      }
      final result = <Map<String, dynamic>>[];
      String? revision;
      for (int row = int.parse(match[2]!);
          row <= int.parse(match[4]!);
          row += 25) {
        if (!widget.allowed()) throw StateError('A conta ou o arquivo mudou.');
        final page = await widget.call({
          'action': 'excel-editor-read',
          'worksheet': widget.sheet,
          'firstRow': row,
          'firstColumn': column
        });
        if (!mounted || current != epoch) return;
        if (!widget.allowed() ||
            page['worksheet'] != widget.sheet ||
            page['firstRow'] != row ||
            page['fields'] is! List) {
          throw StateError(
              'N\u00e3o foi poss\u00edvel conferir os atendimentos da aba selecionada.');
        }
        if (revision != null && page['revision'] != revision) {
          throw StateError(
              'A planilha mudou durante a leitura. Recarregue os atendimentos.');
        }
        revision = page['revision'] as String?;
        result.addAll((page['fields'] as List)
            .whereType<Map>()
            .map((f) => Map<String, dynamic>.from(f)));
      }
      SpreadsheetMirror.save(
          widget.mirrorOwner,
          widget.mirrorProject ?? '',
          widget.identity,
          widget.mirrorSection,
          {'fields': result, 'revision': revision},
          revision: widget.mirrorRevision);
      setState(() {
        fields = result;
        loadedRevision = revision;
        fromSavedCopy = false;
        loading = false;
      });
    } catch (e) {
      if (!mounted || current != epoch) return;
      setState(() {
        error = '$e';
        loading = false;
      });
    }
  }

  Future<void> openSchedule() async {
    if (loading || error != null || !widget.allowed()) return;
    await open(catalogAttendanceRows(
        fields, widget.range, widget.search, widget.filter));
  }

  Future<void> open(List<List<String>> rows) async {
    if (!widget.allowed()) return;
    final saved = await showDialog<bool>(
        barrierDismissible: false,
        context: context,
        builder: (_) => CatalogAttendanceEditor(
            fields: fields,
            visibleRows: rows,
            sheet: widget.sheet,
            range: widget.range,
            revision: loadedRevision,
            call: widget.call,
            allowed: widget.allowed));
    if (saved == true && mounted && widget.allowed()) {
      await load();
      if (mounted && widget.allowed()) widget.onSaved?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = catalogAttendanceRows(
        fields, widget.range, widget.search, widget.filter);
    return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            const Expanded(
                child: Text('Treinamento Catalog',
                    style: TextStyle(fontWeight: FontWeight.bold))),
            IconButton(
                onPressed: loading || !widget.allowed() ? null : load,
                icon: const Icon(Icons.refresh))
          ]),
          Text('${widget.sheet} \u00b7 ${widget.range}',
              style: Theme.of(context).textTheme.bodySmall),
          if (fromSavedCopy)
            const Text(
                'Espelho salvo. Atualize para buscar mudan\u00e7as no Excel.',
                style: TextStyle(fontSize: 11)),
          if (loading) const LinearProgressIndicator(),
          if (error != null)
            Text(error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
          if (!loading && error == null)
            Card(
                child: ListTile(
                    leading: const Icon(Icons.school_outlined),
                    title: const Text('Treinamento / Acompanhamento'),
                    subtitle: Text('${rows.length} atendimentos'),
                    trailing: const Icon(Icons.open_in_new, size: 18),
                    onTap: widget.allowed() ? () => open(rows) : null)),
        ]);
  }
}
