import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/features/dashboard/comentario/comment_blocks.dart';

void main() {
  group('commentImageDataUri', () {
    test('keeps an existing data URI and wraps raw base64 as PNG', () {
      expect(commentImageDataUri(' data:image/jpeg;base64,AAA '),
          'data:image/jpeg;base64,AAA');
      expect(commentImageDataUri('QUJD'), 'data:image/png;base64,QUJD');
    });
  });

  group('commentQuillFontSize', () {
    test('maps Quill named sizes and numeric values', () {
      expect(commentQuillFontSize('small'), '10');
      expect(commentQuillFontSize('large'), '18');
      expect(commentQuillFontSize('huge'), '24');
      expect(commentQuillFontSize('14'), '14.0');
      expect(commentQuillFontSize(null), '16.0');
      expect(commentQuillFontSize('desconhecido'), '16.0');
    });
  });

  group('commentQuillColor', () {
    test('keeps the last six hex digits with full alpha, with a default', () {
      expect(commentQuillColor('#ff0000'), 'ffff0000');
      expect(commentQuillColor('ff112233'), 'ff112233');
      expect(commentQuillColor(null), 'ff111827');
      expect(commentQuillColor('#abc'), 'ff111827');
    });
  });

  group('commentDeltaFromBlocks', () {
    test('empty input still yields a valid single-newline document', () {
      expect(commentDeltaFromBlocks([]), [
        {'insert': '\n'}
      ]);
    });

    test('text block keeps only non-default attributes and ends with newline', () {
      final delta = commentDeltaFromBlocks([
        {
          'tipo': 'texto',
          'valor': 'Olá',
          'negrito': 'true',
          'fonte': 'Roboto',
          'alinhamento': 'left',
          'tamanho': '18',
          'cor': 'ff112233',
        }
      ]);
      expect(delta.first, {
        'insert': 'Olá',
        'attributes': {'bold': true, 'size': '18.0', 'color': '#112233'},
      });
      expect(delta.last, {'insert': '\n'});
    });

    test('image block is placed on its own line as an embed', () {
      final delta = commentDeltaFromBlocks([
        {'tipo': 'texto', 'valor': 'antes'},
        {'tipo': 'imagem', 'valor': 'QUJD'},
      ]);
      final embeds = delta.where((op) => op['insert'] is Map).toList();
      expect(embeds, hasLength(1));
      expect((embeds.single['insert'] as Map)['image'],
          'data:image/png;base64,QUJD');
      // The text before the image is separated by a line break.
      expect(delta.indexWhere((op) => op['insert'] == '\n'),
          lessThan(delta.indexOf(embeds.single)));
    });

    test('blank images are ignored', () {
      final delta = commentDeltaFromBlocks([
        {'tipo': 'imagem', 'valor': '   '}
      ]);
      expect(delta, [
        {'insert': '\n'}
      ]);
    });
  });

  group('commentBlocksFromDocument', () {
    test('round trips text attributes and images through a Quill document', () {
      final original = [
        {
          'tipo': 'texto',
          'valor': 'Título',
          'fonte': 'Arial',
          'tamanho': '20.0',
          'negrito': 'true',
          'italico': 'false',
          'sublinhado': 'false',
          'tachado': 'false',
          'alinhamento': 'left',
          'cor': 'ff112233',
        },
        {'tipo': 'imagem', 'valor': 'QUJD'},
      ];
      final document =
          quill.Document.fromJson(commentDeltaFromBlocks(original));

      final blocks = commentBlocksFromDocument(document);

      final text = blocks.firstWhere((b) => b['tipo'] == 'texto');
      expect(text['valor'], 'Título');
      expect(text['fonte'], 'Arial');
      expect(text['tamanho'], '20.0');
      expect(text['negrito'], 'true');
      expect(text['cor'], 'ff112233');
      final image = blocks.firstWhere((b) => b['tipo'] == 'imagem');
      expect(image['valor'], 'QUJD');
      expect(image['inline'], 'true');
    });

    test('an empty document produces only the trailing newline block', () {
      final blocks = commentBlocksFromDocument(quill.Document());
      expect(blocks.map((b) => b['valor']), ['\n']);
    });
  });
}
