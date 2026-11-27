part of '../comentario_modal.dart';

// Modelos privados de formato e intervalo usados pelo editor de comentários.
class _ComentarioFormatoRange {
  final int inicio;
  final int fim;
  final _ComentarioFormato formato;

  const _ComentarioFormatoRange({
    required this.inicio,
    required this.fim,
    required this.formato,
  });
}

class _ComentarioFormato {
  final String fonte;
  final double tamanho;
  final bool negrito;
  final bool italico;
  final bool sublinhado;
  final bool tachado;
  final Color cor;

  const _ComentarioFormato({
    required this.fonte,
    required this.tamanho,
    required this.negrito,
    required this.italico,
    required this.sublinhado,
    required this.tachado,
    required this.cor,
  });

  TextStyle toTextStyle() {
    return TextStyle(
      color: cor,
      fontSize: tamanho,
      fontFamily: fonte,
      fontWeight: negrito ? FontWeight.bold : FontWeight.normal,
      fontStyle: italico ? FontStyle.italic : FontStyle.normal,
      decoration: TextDecoration.combine([
        if (sublinhado) TextDecoration.underline,
        if (tachado) TextDecoration.lineThrough,
      ]),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is _ComentarioFormato &&
        other.fonte == fonte &&
        other.tamanho == tamanho &&
        other.negrito == negrito &&
        other.italico == italico &&
        other.sublinhado == sublinhado &&
        other.tachado == tachado &&
        other.cor.toARGB32() == cor.toARGB32();
  }

  @override
  int get hashCode => Object.hash(
        fonte,
        tamanho,
        negrito,
        italico,
        sublinhado,
        tachado,
        cor.toARGB32(),
      );
}

