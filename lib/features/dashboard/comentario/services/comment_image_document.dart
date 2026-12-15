import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;

import '../comment_blocks.dart';

/// Inserts an attachment at the selection while keeping its original data.
void insertCommentImage(
    quill.QuillController editorController, String base64Imagem) {
  final selecao = editorController.selection;
  final inicio = selecao.start.clamp(0, editorController.document.length - 1);
  final fim = selecao.end.clamp(inicio, editorController.document.length - 1);
  final textoAntes =
      editorController.document.toPlainText().substring(0, inicio);
  final prefixo =
      textoAntes.isNotEmpty && !textoAntes.endsWith('\n') ? '\n' : '';
  final imagem = quill.BlockEmbed.image(commentImageDataUri(base64Imagem));

  editorController.replaceText(
    inicio,
    fim - inicio,
    prefixo,
    TextSelection.collapsed(offset: inicio + prefixo.length),
  );
  final posicaoImagem = editorController.selection.start;
  editorController.replaceText(
    posicaoImagem,
    0,
    imagem,
    TextSelection.collapsed(offset: posicaoImagem + 1),
  );
  editorController.replaceText(
    posicaoImagem + 1,
    0,
    '\n',
    TextSelection.collapsed(offset: posicaoImagem + 2),
  );
}

/// Situation indicators remain inline; ordinary attachments use a new line.
void insertCommentIndicatorImage(
    quill.QuillController editorController, String base64Indicador) {
  final selecao = editorController.selection;
  final inicio = selecao.start.clamp(
    0,
    editorController.document.length - 1,
  );
  final fim = selecao.end.clamp(
    inicio,
    editorController.document.length - 1,
  );
  editorController.replaceText(
    inicio,
    fim - inicio,
    quill.BlockEmbed.image(commentImageDataUri(base64Indicador)),
    TextSelection.collapsed(offset: inicio + 1),
  );
}

/// Changes only preview width. The source image and delivery payload survive.
void resizeCommentImagePreview(List<Map<String, String>> blocosComentario,
    int index, double fator, void Function(VoidCallback) setDialogState) {
  if (index < 0 || index >= blocosComentario.length) return;

  final bloco = blocosComentario[index];
  if (bloco['tipo'] != 'imagem' || bloco['indicador'] == 'true') return;

  final larguraAtual =
      double.tryParse(bloco['larguraImagemEditor'] ?? '') ?? 760.0;
  final novaLargura = (larguraAtual * fator).clamp(120.0, 1000.0);

  setDialogState(() {
    bloco['larguraImagemEditor'] = novaLargura.toString();
  });
}
