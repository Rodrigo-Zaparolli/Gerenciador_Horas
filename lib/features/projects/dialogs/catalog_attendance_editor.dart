import 'package:flutter/material.dart';
import 'workbook_value_validation.dart';

/// Inline attendance editing uses the same revision and protected-cell contract
/// as the worksheet editor. Each page is confirmed before proceeding.
class CatalogAttendanceEditor extends StatefulWidget {
  const CatalogAttendanceEditor(
      {super.key,
      required this.fields,
      required this.visibleRows,
      required this.sheet,
      required this.range,
      required this.revision,
      required this.call,
      required this.allowed});
  final List<Map<String, dynamic>> fields;
  final List<List<String>> visibleRows;
  final String sheet, range;
  final String? revision;
  final Future<Map<String, dynamic>> Function(Map<String, dynamic>) call;
  final bool Function() allowed;
  @override
  State<CatalogAttendanceEditor> createState() =>
      _CatalogAttendanceEditorState();
}

class _CatalogAttendanceEditorState extends State<CatalogAttendanceEditor> {
  final inputs = <String, TextEditingController>{};
  final originals = <String, String>{};
  final byCell = <String, Map<String, dynamic>>{};
  final rows = <int>[];
  bool busy = false, uncertain = false, savedAny = false;
  String? error, revision;
  int get firstRow => int.parse(RegExp(r'\d+').firstMatch(widget.range)![0]!);
  @override
  void initState() {
    super.initState();
    revision = widget.revision;
    for (final f in widget.fields) {
      byCell['${f['cell']}'] = f;
    }
    for (final f in widget.fields) {
      final cell = '${f['cell']}';
      if (!RegExp(r'^B\d+$').hasMatch(cell)) continue;
      final date = '${f['display'] ?? f['value'] ?? ''}';
      if (!widget.visibleRows.any((r) => r[0] == date)) continue;
      final row = int.parse(cell.substring(1));
      rows.add(row);
      for (final col in ['C', 'D', 'E', 'F', 'H', 'I']) {
        final field = byCell['$col$row'];
        if (field == null || field['readOnly'] == true) continue;
        final text = '${field['display'] ?? field['value'] ?? ''}';
        originals['$col$row'] = text;
        inputs['$col$row'] = TextEditingController(text: text);
      }
    }
    rows.sort();
  }

  @override
  void dispose() {
    for (final c in inputs.values) {
      c.dispose();
    }
    super.dispose();
  }

  bool get dirty => inputs.entries.any((e) => e.value.text != originals[e.key]);
  Future<void> close() async {
    if (busy) return;
    if (dirty && !uncertain) {
      final discard = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
                  title: const Text('Descartar ajustes?'),
                  content: const Text(
                      'Existem alterações que ainda não foram salvas na planilha.'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(c, false),
                        child: const Text('Continuar editando')),
                    TextButton(
                        onPressed: () => Navigator.pop(c, true),
                        child: const Text('Descartar'))
                  ]));
      if (discard != true || !mounted) return;
    }
    if (mounted) Navigator.pop(context, savedAny || uncertain);
  }

  Future<void> save() async {
    if (busy || uncertain || !widget.allowed()) return;
    final pages = <int, List<Map<String, dynamic>>>{};
    try {
      if (revision == null) {
        throw StateError('Atualize os atendimentos antes de salvar.');
      }
      // Validate every input before the first write, preserving formulas.
      for (final e in inputs.entries) {
        if (e.value.text == originals[e.key]) continue;
        final f = byCell[e.key]!;
        var text = e.value.text.trim();
        if (RegExp(r'^[C-F]\d+$').hasMatch(e.key) &&
            RegExp(r'^\d{4}$').hasMatch(text)) {
          text = '${text.substring(0, 2)}:${text.substring(2)}';
        }
        final value = parseWorkbookInput(f, text);
        final row = int.parse(RegExp(r'\d+').firstMatch(e.key)![0]!);
        final page = firstRow + ((row - firstRow) ~/ 25) * 25;
        (pages[page] ??= []).add({
          'sheet': widget.sheet,
          'cell': e.key,
          'before': f['value'],
          'value': value
        });
      }
    } catch (e) {
      setState(() => error = '$e');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      for (final page in pages.entries) {
        if (!widget.allowed()) throw StateError('A conta ou o arquivo mudou.');
        final result = await widget.call({
          'action': 'excel-editor-write',
          'worksheet': widget.sheet,
          'firstRow': page.key,
          'firstColumn': 2,
          'revision': revision,
          'changes': page.value
        });
        if (result['saved'] != true ||
            result['worksheet'] != widget.sheet ||
            result['revision'] is! String) {
          throw StateError('A gravação não foi confirmada.');
        }
        savedAny = true;
        revision = result['revision'] as String;
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          uncertain = true;
          error =
              '$e\nFeche e recarregue para conferir o Excel antes de tentar novamente. Alguns ajustes podem ter sido gravados.';
        });
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget cell(String address, double width) {
    final f = byCell[address];
    final controller = inputs[address];
    if (address.startsWith('H') && controller != null) {
      const statuses = ['Programado', 'Realizado', 'Cancelado'];
      return SizedBox(
          width: width,
          child: DropdownButtonFormField<String>(
              initialValue:
                  statuses.contains(controller.text) ? controller.text : null,
              isExpanded: true,
              decoration: const InputDecoration(
                  isDense: true,
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 8, vertical: 10)),
              items: [
                for (final status in statuses)
                  DropdownMenuItem(value: status, child: Text(status))
              ],
              onChanged: busy || uncertain || !widget.allowed()
                  ? null
                  : (value) {
                      if (value != null) {
                        setState(() => controller.text = value);
                      }
                    }));
    }
    return SizedBox(
        width: width,
        child: controller == null
            ? Text('${f?['display'] ?? f?['value'] ?? ''}')
            : TextField(
                controller: controller,
                enabled: !busy && !uncertain && widget.allowed(),
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                    isDense: true,
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 8, vertical: 10)),
                minLines: 1,
                maxLines: address.startsWith('I') ? 3 : 1));
  }

  @override
  Widget build(BuildContext context) => PopScope(
      canPop: !busy && !dirty,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) close();
      },
      child: AlertDialog(
          title: const Text('Treinamento / Acompanhamento'),
          content: SizedBox(
              width: 1100,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text(
                    'Edite os horários, status e descrição. O total será recalculado pelo Excel ao salvar.'),
                if (error != null)
                  Text(error!,
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.error)),
                if (busy) const LinearProgressIndicator(),
                Flexible(
                    child: SingleChildScrollView(
                        child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: DataTable(
                                columnSpacing: 12,
                                dataRowMinHeight: 52,
                                dataRowMaxHeight: 86,
                                columns: [
                                  for (final label in [
                                    'Data',
                                    'Manhã Início',
                                    'Manhã Fim',
                                    'Tarde Início',
                                    'Tarde Fim',
                                    'Total',
                                    'Status',
                                    'Descrição'
                                  ])
                                    DataColumn(label: Text(label))
                                ],
                                rows: [
                                  for (final r in rows)
                                    DataRow(cells: [
                                      DataCell(cell('B$r', 120)),
                                      for (final col in ['C', 'D', 'E', 'F'])
                                        DataCell(cell('$col$r', 90)),
                                      DataCell(cell('G$r', 65)),
                                      DataCell(cell('H$r', 125)),
                                      DataCell(cell('I$r', 260))
                                    ])
                                ]))))
              ])),
          actions: [
            TextButton(
                onPressed: busy ? null : close, child: const Text('Fechar')),
            FilledButton(
                onPressed: busy || uncertain || !dirty || !widget.allowed()
                    ? null
                    : save,
                child: Text(busy ? 'Salvando...' : 'Salvar na planilha'))
          ]));
}
