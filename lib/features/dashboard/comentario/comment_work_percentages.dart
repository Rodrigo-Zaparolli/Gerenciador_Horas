import 'package:flutter/material.dart';
import '../../../domain/models/project_model.dart';
import 'comment_percentage.dart';

List<Map<String, dynamic>> validateCommentWorkPercentages(dynamic raw) {
  if (raw == null) return [];
  if (raw is! List || raw.length > 100) {
    throw const FormatException('Informe até 100 trabalhos por comentário.');
  }
  final seen = <String>{};
  return raw.map<Map<String, dynamic>>((item) {
    if (item is! Map) throw const FormatException('Percentual inválido.');
    final id = '${item['idTrabalho'] ?? ''}';
    final value =
        parseCommentPercentage('${item['percentualRealizado'] ?? ''}');
    if (!RegExp(r'^\d+$').hasMatch(id) || value == null || !seen.add(id)) {
      throw const FormatException(
          'Selecione trabalhos diferentes e informe seus percentuais.');
    }
    return {
      'idTrabalho': id,
      'trabalhoNome': '${item['trabalhoNome'] ?? ''}',
      'percentualRealizado': value
    };
  }).toList();
}

class CommentWorkPercentageRow {
  CommentWorkPercentageRow(this.controller, [this.work]);
  final TextEditingController controller;
  String? work;
}

class CommentWorkPercentages {
  CommentWorkPercentages(this.tasks, this.primary) {
    rows.add(CommentWorkPercentageRow(primary,
        eligible.length == 1 ? eligible.single.edeskWorkNumber : null));
  }
  final List<TaskModel> tasks;
  final TextEditingController primary;
  final rows = <CommentWorkPercentageRow>[];
  List<TaskModel> get eligible => {
        for (final t
            in tasks.where((t) => RegExp(r'^\d+$').hasMatch(t.edeskWorkNumber)))
          t.edeskWorkNumber: t
      }.values.toList();
  void add() => rows.add(CommentWorkPercentageRow(TextEditingController()));
  void remove(int index) {
    if (index == 0) {
      rows.first.controller.clear();
      rows.first.work = null;
      return;
    }
    rows.removeAt(index).controller.dispose();
  }

  void reset() {
    for (final row in rows.skip(1)) {
      row.controller.dispose();
    }
    rows.removeRange(1, rows.length);
    rows.first.work =
        eligible.length == 1 ? eligible.single.edeskWorkNumber : null;
    primary.clear();
  }

  List<Map<String, dynamic>> get draft => [
        for (final row in rows)
          if (row.controller.text.trim().isNotEmpty)
            {
              'idTrabalho': row.work,
              'trabalhoNome': eligible
                      .where((t) => t.edeskWorkNumber == row.work)
                      .firstOrNull
                      ?.stage ??
                  '',
              'percentualRealizado': row.controller.text,
            }
      ];
  List<Map<String, dynamic>> get values {
    final result = validateCommentWorkPercentages(draft);
    if (result.any(
        (r) => !eligible.any((t) => t.edeskWorkNumber == r['idTrabalho']))) {
      throw const FormatException(
          'Selecione um trabalho desta solicita\u00e7\u00e3o.');
    }
    return result;
  }

  void restore(dynamic raw) {
    final saved = validateCommentWorkPercentages(raw);
    reset();
    if (saved.isEmpty) return;
    for (var i = 0; i < saved.length; i++) {
      if (i > 0) add();
      rows[i].work =
          eligible.any((t) => t.edeskWorkNumber == saved[i]['idTrabalho'])
              ? saved[i]['idTrabalho'] as String
              : null;
      rows[i].controller.text = '${saved[i]['percentualRealizado']}';
    }
  }

  void dispose() {
    for (final row in rows.skip(1)) {
      row.controller.dispose();
    }
  }
}

class CommentWorkPercentagesEditor extends StatelessWidget {
  const CommentWorkPercentagesEditor(
      {super.key,
      required this.model,
      required this.enabled,
      required this.changed});
  final CommentWorkPercentages model;
  final bool enabled;
  final VoidCallback changed;
  @override
  Widget build(BuildContext context) => ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 84),
      child: SingleChildScrollView(
        child: Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (var i = 0; i < model.rows.length; i++)
              Container(
                key: ValueKey('percentage-card-$i'),
                width: 312,
                height: 38,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  border: Border.all(color: Theme.of(context).dividerColor),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(children: [
                  Expanded(child: Semantics(
                    label: 'Trabalho do percentual',
                    child: DropdownButtonHideUnderline(child: DropdownButton<String>(
                      value: model.rows[i].work,
                      hint: const Text('Selecionar trabalho', style: TextStyle(fontSize: 12)),
                      isExpanded: true,
                      isDense: true,
                      style: Theme.of(context).textTheme.bodySmall,
                      key: ValueKey('work-percentage-$i-${model.rows[i].work}'),
                      items: [for (final t in model.eligible)
                        DropdownMenuItem(value: t.edeskWorkNumber,
                          child: Text('${t.edeskWorkNumber} \u00b7 ${t.stage}', overflow: TextOverflow.ellipsis))],
                      onChanged: !enabled ? null : (value) {
                        model.rows[i].work = value;
                        changed();
                      },
                    )),
                  )),
                  const SizedBox(width: 6),
                  SizedBox(width: 64, child: TextField(
                    controller: model.rows[i].controller,
                    enabled: enabled,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    decoration: const InputDecoration(
                      hintText: '0', suffixText: '%', isDense: true,
                      contentPadding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                      border: InputBorder.none, enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none, disabledBorder: InputBorder.none,
                    ),
                  )),
                  IconButton(
                    tooltip: 'Remover percentual',
                    constraints: const BoxConstraints.tightFor(width: 28, height: 28),
                    padding: EdgeInsets.zero,
                    onPressed: !enabled ? null : () { model.remove(i); changed(); },
                    icon: const Icon(Icons.close, size: 16),
                  ),
                ]),
              ),
            IconButton(
              tooltip: 'Adicionar percentual por trabalho',
              visualDensity: VisualDensity.compact,
              style: IconButton.styleFrom(tapTargetSize: MaterialTapTargetSize.shrinkWrap),
              constraints: const BoxConstraints.tightFor(width: 34, height: 34),
              padding: EdgeInsets.zero,
              onPressed: !enabled || model.rows.length >= model.eligible.length
                ? null : () { model.add(); changed(); },
              icon: const Icon(Icons.add_circle_outline, size: 21),
            ),
          ],
        ),
      ));
}
