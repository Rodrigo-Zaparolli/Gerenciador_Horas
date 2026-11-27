import 'package:flutter/material.dart';
import '../../../domain/models/project_model.dart';

class CommentAdditionalBlock {
  const CommentAdditionalBlock(
      this.title, this.text, this.workId, this.separate);
  final String title, text, workId;
  final bool separate;
  static List<CommentAdditionalBlock> restore(dynamic raw) => raw is List
      ? [
          for (final item in raw)
            if (item is Map && item['separate'] == true)
              CommentAdditionalBlock('${item['title'] ?? ''}',
                  '${item['text'] ?? ''}', '${item['workId'] ?? ''}', true)
        ]
      : [];
  Map<String, dynamic> toJson() =>
      {'title': title, 'text': text, 'workId': workId, 'separate': separate};
}

Future<CommentAdditionalBlock?> editCommentAdditionalBlock(BuildContext context,
    List<Map<String, String>> templates, List<TaskModel> tasks,
    {CommentAdditionalBlock? initial}) async {
  var separate = initial?.separate ?? false;
  String? work = initial?.workId;
  String? selectedTemplate, error;
  final eligible = {for(final t in tasks.where((t) => RegExp(r'^\d+$').hasMatch(t.edeskWorkNumber))) t.edeskWorkNumber: t}.values.toList();
  return showDialog<CommentAdditionalBlock>(
        context: context,
        barrierDismissible: false,
        // The dialog's State owns the controllers: disposing them right after
        // showDialog returns would run while the exit animation still builds them.
        builder: (c) => _OwnedControllers(
            title: initial?.title ?? 'Plugin',
            text: initial?.text ?? '',
            builder: (c, title, text) => StatefulBuilder(
            builder: (c, update) => AlertDialog(
                    title: const Text('Adicionar comentário / bloco'),
                    content: SizedBox(
                        width: 650,
                        child: SingleChildScrollView(
                            child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                              DropdownButtonFormField<String>(
                                  initialValue: selectedTemplate,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                      labelText: 'Modelo de texto (opcional)'),
                                  items: [
                                    for (var i = 0; i < templates.length; i++)
                                      DropdownMenuItem(
                                          value: '$i',
                                          child: Text(
                                              templates[i]['nome'] ?? 'Modelo'))
                                  ],
                                  onChanged: (value) {
                                    if (value != null) {
                                      update(() {
                                        selectedTemplate = value;
                                        final model =
                                            templates[int.parse(value)];
                                        title.text = model['nome'] ?? '';
                                        text.text = model['conteudo'] ?? '';
                                      });
                                    }
                                  }),
                              const SizedBox(height: 12),
                              TextField(
                                  controller: title,
                                  decoration: const InputDecoration(
                                      labelText: 'Título do bloco')),
                              const SizedBox(height: 12),
                              TextField(
                                  controller: text,
                                  minLines: 5,
                                  maxLines: 10,
                                  decoration: const InputDecoration(
                                      labelText: 'Comentário — editável')),
                              const SizedBox(height: 12),
                              SegmentedButton<bool>(
                                  segments: const [
                                    ButtonSegment(
                                        value: false,
                                        label: Text('Juntar ao atual')),
                                    ButtonSegment(
                                        value: true,
                                        label: Text('Separados no lote'))
                                  ],
                                  selected: {
                                    separate
                                  },
                                  onSelectionChanged: (values) =>
                                      update(() => separate = values.single)),
                              if (separate)
                                DropdownButtonFormField<String>(
                                    initialValue: work,
                                    isExpanded: true,
                                    decoration: const InputDecoration(
                                        labelText: 'Trabalho relacionado'),
                                    items: [
                                      for (final t in eligible)
                                        DropdownMenuItem(
                                            value: t.edeskWorkNumber,
                                            child: Text(
                                                '${t.edeskWorkNumber} · ${t.stage}',
                                                overflow:
                                                    TextOverflow.ellipsis))
                                    ],
                                    onChanged: (value) =>
                                        update(() => work = value)),
                              if (error != null)
                                Text(error!,
                                    style: TextStyle(
                                        color: Theme.of(c).colorScheme.error)),
                            ]))),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(c),
                          child: const Text('Cancelar')),
                      FilledButton(
                          onPressed: () {
                            if (text.text.trim().isEmpty ||
                                separate && work == null) {
                              update(() => error =
                                  'Preencha o comentário e selecione seu trabalho.');
                              return;
                            }
                            Navigator.pop(
                                c,
                                CommentAdditionalBlock(title.text.trim(),
                                    text.text.trim(), work ?? '', separate));
                          },
                          child: const Text('Adicionar'))
                    ]))));
}

class _OwnedControllers extends StatefulWidget {
  const _OwnedControllers(
      {required this.title, required this.text, required this.builder});
  final String title, text;
  final Widget Function(BuildContext, TextEditingController, TextEditingController)
      builder;

  @override
  State<_OwnedControllers> createState() => _OwnedControllersState();
}

class _OwnedControllersState extends State<_OwnedControllers> {
  late final title = TextEditingController(text: widget.title);
  late final text = TextEditingController(text: widget.text);

  @override
  void dispose() {
    title.dispose();
    text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, title, text);
}
