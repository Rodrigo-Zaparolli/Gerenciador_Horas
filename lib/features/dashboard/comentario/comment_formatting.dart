import 'package:flutter/material.dart';

// Pure helpers extracted from ComentarioModal.show; they depend only on their
// arguments.

TextAlign commentBlockAlignment(Map<String, String> bloco) {
  switch (bloco['alinhamento']) {
    case 'center':
      return TextAlign.center;
    case 'right':
      return TextAlign.right;
    case 'justify':
      return TextAlign.justify;
    default:
      return TextAlign.left;
  }
}

Color commentIndicatorColor(String nome) {
  switch (nome) {
    case 'amarelo':
      return const Color(0xFFFFC928);
    case 'vermelho':
      return const Color(0xFFF52222);
    default:
      return const Color(0xFF47D35A);
  }
}

String commentOrderedText(List<Map<String, String>> blocks) {
  final buffer = StringBuffer();

  for (final bloco in blocks) {
    if (bloco['tipo'] == 'texto') {
      final valor = bloco['valor'] ?? '';
      if (valor.isNotEmpty) {
        buffer.write(valor);
        if (!valor.endsWith('\n')) buffer.write('\n');
      }
      continue;
    }

    if (bloco['tipo'] == 'imagem') {
      final rotuloInline = bloco['rotuloInline'] ?? '';
      if (rotuloInline.isNotEmpty) {
        buffer.write(rotuloInline);
        if (!rotuloInline.endsWith('\n')) buffer.write('\n');
      }
    }
  }

  return buffer.toString().trim();
}

String formatCommentDateTime(DateTime data) {
  final dia = data.day.toString().padLeft(2, '0');
  final mes = data.month.toString().padLeft(2, '0');
  final ano = data.year.toString();

  final hora = data.hour.toString().padLeft(2, '0');
  final minuto = data.minute.toString().padLeft(2, '0');

  return '$dia/$mes/$ano $hora:$minuto';
}

int edeskCommentTypeCode(String tipo) {
  switch (tipo) {
    case 'Interno':
      return 0;

    case 'Externo':
      return 1;

    case 'Padrão':
      return 3;

    case 'Padrão (Interno)':
      return 4;

    default:
      return 0;
  }
}
