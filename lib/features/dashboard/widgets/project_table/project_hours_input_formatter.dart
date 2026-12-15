part of '../tabela_projetos_widget.dart';

class HoraInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    String text = newValue.text;

    text = text.replaceAll(RegExp(r'[^0-9:]'), '');

    if (text.contains(':')) {
      final parts = text.split(':');
      String hours = parts[0];
      String minutes = parts.length > 1 ? parts[1] : '';

      if (hours.length > 4) {
        hours = hours.substring(0, 4);
      }

      if (minutes.length > 2) {
        // O separador inserido automaticamente não pode consumir o próximo
        // dígito: ao continuar 2:50 com 0, a duração passa a ser 25:00.
        final digits = '$hours$minutes';
        if (digits.length > 6) return oldValue;
        hours = digits.substring(0, digits.length - 2);
        minutes = digits.substring(digits.length - 2);
      }

      text = '$hours:$minutes';
    } else {
      if (text.length > 6) {
        text = text.substring(0, 6);
      }

      if (text.length > 2) {
        final hours = text.substring(0, text.length - 2);
        final minutes = text.substring(text.length - 2);
        text = '$hours:$minutes';
      }
    }

    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
