import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/features/dashboard/comentario/comment_formatting.dart';

void main() {
  test('commentBlockAlignment maps known values and defaults to left', () {
    expect(commentBlockAlignment({'alinhamento': 'center'}), TextAlign.center);
    expect(commentBlockAlignment({'alinhamento': 'right'}), TextAlign.right);
    expect(commentBlockAlignment({'alinhamento': 'justify'}), TextAlign.justify);
    expect(commentBlockAlignment({'alinhamento': 'left'}), TextAlign.left);
    expect(commentBlockAlignment({}), TextAlign.left);
    expect(commentBlockAlignment({'alinhamento': 'x'}), TextAlign.left);
  });

  test('commentIndicatorColor maps yellow and red, green is the default', () {
    expect(commentIndicatorColor('amarelo'), const Color(0xFFFFC928));
    expect(commentIndicatorColor('vermelho'), const Color(0xFFF52222));
    expect(commentIndicatorColor('verde'), const Color(0xFF47D35A));
    expect(commentIndicatorColor('qualquer'), const Color(0xFF47D35A));
  });

  test('formatCommentDateTime pads day, month, hour and minute', () {
    expect(formatCommentDateTime(DateTime(2026, 1, 5, 7, 3)), '05/01/2026 07:03');
    expect(formatCommentDateTime(DateTime(2026, 11, 27, 23, 59)), '27/11/2026 23:59');
  });

  test('edeskCommentTypeCode maps the comment types, unknown is 0', () {
    expect(edeskCommentTypeCode('Interno'), 0);
    expect(edeskCommentTypeCode('Externo'), 1);
    expect(edeskCommentTypeCode('Padrão'), 3);
    expect(edeskCommentTypeCode('Padrão (Interno)'), 4);
    expect(edeskCommentTypeCode('outro'), 0);
  });

  group('commentOrderedText', () {
    test('joins text blocks on their own lines and trims the result', () {
      expect(
          commentOrderedText([
            {'tipo': 'texto', 'valor': 'primeira'},
            {'tipo': 'texto', 'valor': 'segunda\n'},
          ]),
          'primeira\nsegunda');
    });

    test('keeps inline image labels in order and skips empty values', () {
      expect(
          commentOrderedText([
            {'tipo': 'texto', 'valor': 'antes'},
            {'tipo': 'imagem', 'valor': 'QUJD', 'rotuloInline': 'Figura 1'},
            {'tipo': 'imagem', 'valor': 'QUJD'},
            {'tipo': 'texto', 'valor': ''},
            {'tipo': 'texto', 'valor': 'depois'},
          ]),
          'antes\nFigura 1\ndepois');
    });

    test('no blocks produce an empty string', () {
      expect(commentOrderedText([]), '');
    });
  });
}
