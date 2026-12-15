import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/features/dashboard/comentario/services/comment_image_document.dart';

String render(quill.QuillController controller) => controller.document
    .toDelta()
    .toJson()
    .map((op) => op['insert'] is Map ? '<image>' : op['insert'])
    .join();

void main() {
  late quill.QuillController controller;
  setUp(() => controller = quill.QuillController.basic());
  tearDown(() => controller.dispose());

  test(
      'attachment replaces selection on its own line and preserves surrounding text',
      () {
    controller.replaceText(0, 0, 'Before old after',
        const TextSelection(baseOffset: 7, extentOffset: 10));
    insertCommentImage(controller, 'YQ==');
    expect(render(controller), 'Before \n<image>\n after\n');
    expect(controller.selection.baseOffset, 10);
  });

  test('attachment at line start does not insert a leading empty line', () {
    insertCommentImage(controller, 'YQ==');
    expect(render(controller), '<image>\n\n');
    final image = controller.document
        .toDelta()
        .toJson()
        .map((op) => op['insert'])
        .whereType<Map>()
        .single;
    expect(image['image'], 'data:image/png;base64,YQ==');
  });

  test('existing image data URI is preserved without a second prefix', () {
    insertCommentImage(controller, 'data:image/png;base64,Yg==');
    final image = controller.document
        .toDelta()
        .toJson()
        .map((op) => op['insert'])
        .whereType<Map>()
        .single;
    expect(image['image'], 'data:image/png;base64,Yg==');
  });

  test('indicator stays inline and replaces only the selected text', () {
    controller.replaceText(0, 0, 'Status: old',
        const TextSelection(baseOffset: 8, extentOffset: 11));
    insertCommentIndicatorImage(controller, 'YQ==');
    expect(render(controller), 'Status: <image>\n');
    expect(controller.selection.baseOffset, 9);
  });

  test('image insertion preserves formatting outside the selection', () {
    controller.document = quill.Document.fromJson([
      {
        'insert': 'Title\n',
        'attributes': {'bold': true}
      },
      {'insert': 'Body\n'},
    ]);
    controller.updateSelection(
        const TextSelection.collapsed(offset: 6), quill.ChangeSource.local);
    insertCommentImage(controller, 'Yg==');
    expect(controller.document.toDelta().toJson().first['attributes'],
        {'bold': true});
    expect(controller.document.toPlainText(), contains('Body'));
  });

  test('preview resize changes width but preserves original image and metadata',
      () {
    final blocks = <Map<String, String>>[
      {
        'tipo': 'imagem',
        'valor': 'original-base64',
        'larguraImagemEditor': '500',
        'range': 'A1:E16'
      }
    ];
    var updates = 0;
    resizeCommentImagePreview(blocks, 0, 1.15, (update) {
      updates++;
      update();
    });
    expect(blocks.single, {
      'tipo': 'imagem',
      'valor': 'original-base64',
      'larguraImagemEditor': '575.0',
      'range': 'A1:E16'
    });
    expect(updates, 1);
  });

  test('preview limits remain 120 and 1000 without changing image content', () {
    final blocks = <Map<String, String>>[
      {'tipo': 'imagem', 'valor': 'original'}
    ];
    resizeCommentImagePreview(blocks, 0, 0.001, (update) => update());
    expect(blocks.single['larguraImagemEditor'], '120.0');
    resizeCommentImagePreview(blocks, 0, 1000, (update) => update());
    expect(blocks.single['larguraImagemEditor'], '1000.0');
    expect(blocks.single['valor'], 'original');
  });

  test('missing preview width keeps the existing 760 pixel default', () {
    final blocks = <Map<String, String>>[
      {'tipo': 'imagem', 'valor': 'original'}
    ];
    resizeCommentImagePreview(blocks, 0, 1, (update) => update());
    expect(blocks.single['larguraImagemEditor'], '760.0');
  });

  test('invalid indexes do not mutate blocks or request state updates', () {
    final blocks = <Map<String, String>>[
      {'tipo': 'imagem', 'valor': 'original'}
    ];
    for (final index in [-1, 1, 100]) {
      resizeCommentImagePreview(
          blocks, index, 1.15, (_) => fail('Unexpected update'));
    }
    expect(blocks, [
      {'tipo': 'imagem', 'valor': 'original'}
    ]);
  });

  test('text blocks and indicators are not resized by image preview controls',
      () {
    final blocks = <Map<String, String>>[
      {'tipo': 'texto', 'valor': 'Text'},
      {'tipo': 'imagem', 'indicador': 'true', 'valor': 'indicator'},
    ];
    for (var index = 0; index < blocks.length; index++) {
      resizeCommentImagePreview(
          blocks, index, 1.15, (_) => fail('Unexpected update'));
    }
    expect(blocks, [
      {'tipo': 'texto', 'valor': 'Text'},
      {'tipo': 'imagem', 'indicador': 'true', 'valor': 'indicator'},
    ]);
  });
}
