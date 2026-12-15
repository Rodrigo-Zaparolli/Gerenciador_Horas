import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/features/dashboard/comentario/services/comment_clipboard_document.dart';

class PasteFixture {
  final controller = quill.QuillController.basic();
  final events = <String>[];
  String render() => controller.document.toDelta().toJson().map((op) {
        final insert = op['insert'];
        return insert is Map ? '<image>' : insert.toString();
      }).join();
  void paste(String text, [Uint8List? image]) => applyRichCommentPaste(
        editorController: controller,
        textoClipboard: text,
        imagemClipboard: image,
        setDialogState: (update) {
          events.add('state');
          update();
        },
        sincronizarEstadoEditor: () {
          expect(
              controller.document
                  .toDelta()
                  .toJson()
                  .any((op) => op['insert'] is Map),
              isTrue);
          events.add('sync');
        },
        focusEditor: () => events.add('focus'),
      );
}

void main() {
  late PasteFixture f;
  setUp(() => f = PasteFixture());
  tearDown(() => f.controller.dispose());

  test('text paste replaces only the selection without image state or focus',
      () {
    f.controller.replaceText(0, 0, 'before OLD after',
        const TextSelection(baseOffset: 7, extentOffset: 10));
    f.paste('new');
    expect(f.render(), 'before new after\n');
    expect(f.controller.selection.baseOffset, 10);
    expect(f.events, isEmpty);
  });

  test('empty contents preserve the document and selection', () {
    f.controller.replaceText(
        0, 0, 'unchanged', const TextSelection.collapsed(offset: 4));
    f.paste('');
    expect(f.render(), 'unchanged\n');
    expect(f.controller.selection.baseOffset, 4);
    expect(f.events, isEmpty);
  });

  test('empty image follows the plain text path', () {
    f.paste('one\ntwo', Uint8List(0));
    expect(f.render(), 'one\ntwo\n');
    expect(f.events, isEmpty);
  });

  test(
      'image is inserted after the situation label preserving spaces and following text',
      () {
    f.paste('Header\nSitua\u00e7\u00e3o do Projeto: \tNext step',
        Uint8List.fromList([1, 2, 3]));
    expect(f.render(),
        'Header\nSitua\u00e7\u00e3o do Projeto: \t<image>\nNext step\n');
    expect(f.events, ['state', 'sync', 'focus']);
    final image = f.controller.document
        .toDelta()
        .toJson()
        .map((op) => op['insert'])
        .whereType<Map>()
        .single;
    expect(image['image'], 'data:image/png;base64,${base64Encode([1, 2, 3])}');
  });

  test(
      'text with image separates an existing line and keeps the following text',
      () {
    f.controller.replaceText(
        0, 0, 'Existing', const TextSelection.collapsed(offset: 8));
    f.paste('Notes', Uint8List.fromList([4]));
    expect(f.render(), 'Existing\nNotes<image>\n\n');
    expect(f.events, ['state', 'sync', 'focus']);
  });

  test('image alone adds no extra text separators', () {
    f.paste('', Uint8List.fromList([5]));
    expect(f.render(), '<image>\n');
    expect(f.events, ['state', 'sync', 'focus']);
  });

  test('existing newlines around the situation label are not duplicated', () {
    f.paste('Header\nSitua\u00e7\u00e3o do Projeto:\nNext\n',
        Uint8List.fromList([6]));
    expect(
        f.render(), 'Header\nSitua\u00e7\u00e3o do Projeto:<image>\nNext\n\n');
    expect(f.events, ['state', 'sync', 'focus']);
  });

  test('reversed selections replace the same text range', () {
    f.controller.replaceText(0, 0, 'before OLD after',
        const TextSelection(baseOffset: 10, extentOffset: 7));
    f.paste('new');
    expect(f.render(), 'before new after\n');
    expect(f.events, isEmpty);
  });
}
