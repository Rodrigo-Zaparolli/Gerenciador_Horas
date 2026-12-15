import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;

import '../comment_blocks.dart';

/// Applies clipboard contents using the editor's existing selection semantics.
/// Clipboard access and user feedback remain with the caller. Image changes
/// are synchronized inside the caller's state update, before requesting focus.
void applyRichCommentPaste({
  required quill.QuillController editorController,
  required String textoClipboard,
  required Uint8List? imagemClipboard,
  required void Function(VoidCallback) setDialogState,
  required VoidCallback sincronizarEstadoEditor,
  required VoidCallback focusEditor,
}) {
  final selecao = editorController.selection;
  final inicio = selecao.start.clamp(0, editorController.document.length - 1);
  final fim = selecao.end.clamp(inicio, editorController.document.length - 1);

  void substituirSelecao(String texto) {
    editorController.replaceText(
      inicio,
      fim - inicio,
      texto,
      TextSelection.collapsed(offset: inicio + texto.length),
    );
  }

  // Sem imagem no clipboard: mantém a colagem normal de texto.
  if (imagemClipboard == null || imagemClipboard.isEmpty) {
    if (textoClipboard.isEmpty) return;
    substituirSelecao(textoClipboard);
    return;
  }

  final base64Imagem = base64Encode(imagemClipboard);
  const marcadorSituacao = 'Situação do Projeto:';
  final indiceMarcador = textoClipboard.indexOf(marcadorSituacao);

  setDialogState(() {
    if (indiceMarcador >= 0) {
      var corte = indiceMarcador + marcadorSituacao.length;
      while (corte < textoClipboard.length &&
          (textoClipboard[corte] == ' ' || textoClipboard[corte] == '\t')) {
        corte++;
      }

      final espacosDepoisDoMarcador = textoClipboard.substring(
        indiceMarcador + marcadorSituacao.length,
        corte,
      );
      final antesDoMarcador = textoClipboard.substring(0, indiceMarcador);
      final textoDoRotulo = '$marcadorSituacao$espacosDepoisDoMarcador';
      final textoDepois = textoClipboard.substring(corte);
      final prefixo =
          antesDoMarcador.isNotEmpty && !antesDoMarcador.endsWith('\n')
              ? '$antesDoMarcador\n'
              : antesDoMarcador;
      final sufixo = textoDepois.isNotEmpty && !textoDepois.startsWith('\n')
          ? '\n$textoDepois'
          : textoDepois;

      final textoAntesDaSelecao =
          editorController.document.toPlainText().substring(0, inicio);
      final separadorAntes =
          textoAntesDaSelecao.isNotEmpty && !textoAntesDaSelecao.endsWith('\n')
              ? '\n'
              : '';
      final insercao = '$separadorAntes$prefixo$textoDoRotulo';
      editorController.replaceText(
        inicio,
        fim - inicio,
        insercao,
        TextSelection.collapsed(offset: inicio + insercao.length),
      );
      final posicaoImagem = editorController.selection.start;
      editorController.replaceText(
        posicaoImagem,
        0,
        quill.BlockEmbed.image(commentImageDataUri(base64Imagem)),
        TextSelection.collapsed(offset: posicaoImagem + 1),
      );
      editorController.replaceText(
        posicaoImagem + 1,
        0,
        sufixo,
        TextSelection.collapsed(
          offset: posicaoImagem + 1 + sufixo.length,
        ),
      );
    } else {
      final textoAntesDaSelecao =
          editorController.document.toPlainText().substring(0, inicio);
      final separadorAntes = textoAntesDaSelecao.isNotEmpty &&
              !textoAntesDaSelecao.endsWith('\n') &&
              textoClipboard.isNotEmpty
          ? '\n'
          : '';
      final antes = '$separadorAntes$textoClipboard';
      final sufixo = textoClipboard.isNotEmpty && !textoClipboard.endsWith('\n')
          ? '\n'
          : '';
      editorController.replaceText(
        inicio,
        fim - inicio,
        antes,
        TextSelection.collapsed(offset: inicio + antes.length),
      );
      final posicaoImagem = editorController.selection.start;
      editorController.replaceText(
        posicaoImagem,
        0,
        quill.BlockEmbed.image(commentImageDataUri(base64Imagem)),
        TextSelection.collapsed(offset: posicaoImagem + 1),
      );
      editorController.replaceText(
        posicaoImagem + 1,
        0,
        sufixo,
        TextSelection.collapsed(offset: posicaoImagem + 1 + sufixo.length),
      );
    }

    sincronizarEstadoEditor();
  });

  focusEditor();
}
