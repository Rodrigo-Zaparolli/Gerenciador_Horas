import 'dart:convert';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_palette.dart';
import '../comment_date_comparison.dart';
import '../controllers/comment_reference_controller.dart';

String referenceDate(DateTime value) =>
    '${value.day.toString().padLeft(2, '0')}/'
    '${value.month.toString().padLeft(2, '0')}/${value.year}';

class PreviousSentCommentPanel extends StatelessWidget {
  const PreviousSentCommentPanel(
      {super.key,
      required this.reference,
      this.compact = false,
      this.editorChanges,
      this.currentText});
  final CommentReferenceController reference;
  final bool compact;
  final Listenable? editorChanges;
  final String Function()? currentText;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: Listenable.merge(
          [reference, if (editorChanges != null) editorChanges!]),
      builder: (context, _) {
        final latest = reference.latest;
        return Container(
            key: const ValueKey('previous-sent-comment'),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: AppPalette.surface,
                border: Border.all(color: AppPalette.border),
                borderRadius: BorderRadius.circular(10)),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(Icons.history, size: 17, color: AppPalette.accent),
                const SizedBox(width: 7),
                const Expanded(
                    child: Text('Último comentário enviado',
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w700)))
              ]),
              const SizedBox(height: 8),
              if (!reference.allowed())
                const Text('A conta mudou. Reabra o comentário.')
              else if (reference.loading)
                const Text('Carregando último envio…',
                    style: TextStyle(fontSize: 11))
              else if (reference.failed)
                Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
                  const Text('Não foi possível carregar o histórico.',
                      style: TextStyle(fontSize: 11)),
                  TextButton(
                      onPressed: reference.retry,
                      child: const Text('Tentar novamente'))
                ])
              else if (latest == null)
                const Text(
                    'Nenhum comentário enviado registrado neste projeto.',
                    style: TextStyle(fontSize: 11))
              else ...[
                Text(
                    '${referenceDate(latest.sentAt)} às '
                    '${latest.sentAt.hour.toString().padLeft(2, '0')}:${latest.sentAt.minute.toString().padLeft(2, '0')}'
                    ' · ${latest.data['tipoComentario'] ?? ''}',
                    style:
                        TextStyle(fontSize: 10, color: AppPalette.secondary)),
                if (!compact)
                  Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                          '${latest.data['usuario'] ?? ''} · Envio confirmado',
                          style: TextStyle(
                              fontSize: 10, color: AppPalette.secondary))),
                const Divider(height: 16),
                Expanded(
                    child: SingleChildScrollView(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                      if (latest.text.trim().isNotEmpty)
                        SelectableText.rich(_highlight(latest),
                            style: TextStyle(
                                fontSize: 12,
                                height: 1.55,
                                color: AppPalette.text)),
                      for (final image in _images(latest.data))
                        Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: _image(context, image)),
                      if (latest.text.trim().isEmpty &&
                          _images(latest.data).isEmpty)
                        const Text(
                            'O registro não contém texto ou imagem para exibir.',
                            style: TextStyle(fontSize: 11)),
                    ]))),
                if (!compact)
                  Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(
                          'Envios confirmados pelo sistema. Rascunhos e tentativas com erro ficam fora desta referência.',
                          style: TextStyle(
                              fontSize: 10, color: AppPalette.secondary))),
              ],
            ]));
      });

  TextSpan _highlight(SentCommentReference latest) {
    final current = currentText?.call();
    final stage = current == null ? null : commentReferenceStage(current);
    final changed = current == null ||
            (stage != null &&
                normalizeCommentField(stage) !=
                    normalizeCommentField(latest.stage ?? ''))
        ? <String>{}
        : CommentDateComparison(latest.text, current)
            .differences
            .map((d) => d.previous)
            .toSet();
    final spans = <TextSpan>[];
    var position = 0;
    for (final match
        in CommentDateComparison.datePattern.allMatches(latest.text)) {
      if (match.start > position) {
        spans.add(TextSpan(text: latest.text.substring(position, match.start)));
      }
      spans.add(TextSpan(
          text: match.group(0),
          style:
              changed.contains(CommentDateComparison.validDate(match.group(0)!))
                  ? TextStyle(
                      backgroundColor: AppPalette.warning.withValues(alpha: .2),
                      fontWeight: FontWeight.w600)
                  : null));
      position = match.end;
    }
    spans.add(TextSpan(text: latest.text.substring(position)));
    return TextSpan(children: spans);
  }

  List<String> _images(Map<String, dynamic> data) => {
        if (data['imagemBase64'] is String &&
            (data['imagemBase64'] as String).isNotEmpty)
          data['imagemBase64'] as String,
        for (final value in (data['imagensBase64'] as List? ?? []))
          if (value is String && value.isNotEmpty) value,
        for (final block
            in (data['blocosComentario'] as List? ?? []).whereType<Map>())
          if (block['tipo'] == 'imagem' && block['valor'] is String)
            block['valor'] as String,
      }.toList();

  Widget _image(BuildContext context, String source) {
    try {
      final bytes = base64Decode(source.startsWith('data:')
          ? source.substring(source.indexOf(',') + 1)
          : source);
      return InkWell(
          onTap: () => showDialog(
              context: context,
              builder: (_) => Dialog(
                      child: Stack(children: [
                    InteractiveViewer(
                        child: Image.memory(bytes,
                            errorBuilder: (_, __, ___) =>
                                const Text('Imagem indisponível.'))),
                    Positioned(
                        top: 4,
                        right: 4,
                        child: IconButton(
                            tooltip: 'Fechar imagem',
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.close)))
                  ]))),
          child: Image.memory(bytes,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Text('Imagem indisponível.',
                  style: TextStyle(fontSize: 11))));
    } catch (_) {
      return const Text('Imagem indisponível.', style: TextStyle(fontSize: 11));
    }
  }
}

class CommentDateDifferencesPanel extends StatelessWidget {
  const CommentDateDifferencesPanel(
      {super.key,
      required this.reference,
      required this.editorChanges,
      required this.currentText,
      required this.enabled});
  final CommentReferenceController reference;
  final Listenable editorChanges;
  final String Function() currentText;
  final bool enabled;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: Listenable.merge([reference, editorChanges]),
      builder: (context, _) {
        final text = currentText();
        final baseline = reference.baseline(commentReferenceStage(text));
        final comparison = baseline == null
            ? null
            : CommentDateComparison(baseline.text, text);
        final changes = comparison?.differences ?? [];
        String? status;
        if (!reference.allowed()) {
          status = 'A conta mudou.';
        } else if (!enabled) {
          status = 'Selecione um modelo para comparar as datas.';
        } else if (reference.loading) {
          status = 'Carregando histórico…';
        } else if (reference.failed) {
          status = 'Histórico indisponível. Não foi possível comparar.';
        } else if (baseline == null) {
          status = 'Nenhum envio confirmado desta etapa para comparar.';
        } else if (comparison!.comparableFields == 0) {
          status = 'Sem datas correspondentes para comparar.';
        } else if (changes.isEmpty) {
          status = 'Nenhuma divergência nas datas comparadas.';
        }
        final color =
            status == null ? AppPalette.warning : AppPalette.secondary;
        return Container(
            key: const ValueKey('comment-date-differences'),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: color.withValues(alpha: .07),
                border: Border.all(color: color.withValues(alpha: .4)),
                borderRadius: BorderRadius.circular(8)),
            child: SingleChildScrollView(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                  Row(children: [
                    Icon(Icons.event_note_outlined, size: 16, color: color),
                    const SizedBox(width: 5),
                    const Expanded(
                        child: Text('Divergências de datas',
                            style: TextStyle(
                                fontSize: 11, fontWeight: FontWeight.w700)))
                  ]),
                  const SizedBox(height: 6),
                  if (status != null)
                    Text(status, style: const TextStyle(fontSize: 11))
                  else ...[
                    Text(
                        '${changes.length} ${changes.length == 1 ? 'alteração' : 'alterações'}',
                        style: TextStyle(fontSize: 10, color: color)),
                    for (final change in changes)
                      Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(change.label,
                                    style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600)),
                                Text('Anterior: ${change.previous}',
                                    style: TextStyle(
                                        fontSize: 10,
                                        color: AppPalette.secondary)),
                                Text('Novo: ${change.current}',
                                    style: TextStyle(
                                        fontSize: 11,
                                        color: color,
                                        fontWeight: FontWeight.w600)),
                              ])),
                  ],
                  if (enabled &&
                      baseline != null &&
                      !reference.failed &&
                      !reference.loading) ...[
                    const SizedBox(height: 8),
                    Text(
                        'Comparado com ${referenceDate(baseline.sentAt)}'
                        '${baseline.stage == null ? '' : ' · ${baseline.stage}'}.',
                        style: TextStyle(
                            fontSize: 10, color: AppPalette.secondary)),
                    const SizedBox(height: 4),
                    Text('As datas não são alteradas automaticamente.',
                        style: TextStyle(
                            fontSize: 10, color: AppPalette.secondary)),
                  ],
                ])));
      });
}

/// Places the date check in the editor's right gutter; stacks in narrow windows.
class CommentEditorComparisonLayout extends StatelessWidget {
  const CommentEditorComparisonLayout(
      {super.key, required this.editor, required this.comparison});
  final Widget editor, comparison;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
      builder: (_, size) => size.maxWidth >= 610
          ? Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(child: editor),
              SizedBox(
                  width: 210,
                  child: Padding(
                      padding: const EdgeInsets.all(8), child: comparison))
            ])
          : Column(children: [
              Expanded(child: editor),
              SizedBox(
                  height: 120,
                  child: Padding(
                      padding: const EdgeInsets.all(6), child: comparison))
            ]));
}
