import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/features/dashboard/comentario/comment_date_comparison.dart';
import 'package:gerenciador_horas/features/dashboard/comentario/comment_reference_correction.dart';
import 'package:gerenciador_horas/features/dashboard/comentario/comment_stage.dart';
import 'package:gerenciador_horas/features/dashboard/comentario/comment_stage_panel.dart';
import 'package:gerenciador_horas/features/dashboard/comentario/controllers/comment_reference_controller.dart';
import 'package:gerenciador_horas/features/dashboard/comentario/widgets/comment_reference_panels.dart';

const previousText =
    'Etapa atual do projeto: Desenvolvimento Plugin Raizen Solid Synctec Nesting\n'
    'Dia de início: 25/11/2026\nDia de finalização: 22/01/2027\nPercentual: 75%';
SentCommentReference previous() => SentCommentReference('previous',
    DateTime(2026, 12, 10), {'comentario': previousText, 'status': 'Enviado'});
QuillController editor() => QuillController(
    document: Document.fromJson([
      {'insert': 'Olá 👋!\n'},
      {
        'insert': {'image': 'data:image/png;base64,example'}
      },
      {'insert': '\nEtapa atual do projeto: Plugin\nDia de início: '},
      {
        'insert': '06/07/2026',
        'attributes': {'bold': true, 'color': '#ff0000'}
      },
      {
        'insert':
            '\nDia de finalização: 15/12/2026\nOutro registro: 15/12/2026\nPercentual: 80%\n'
      },
    ]),
    selection: const TextSelection.collapsed(offset: 0));

void main() {
  testWidgets(
      'late spreadsheet stage loading does not overwrite reference correction',
      (tester) async {
    final controller = editor();
    final loading = Completer<List<CommentStage>>();
    var automatic = 0, manual = 0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: CommentStagePanel(
      compact: true,
      autoLoad: true,
      load: () => loading.future,
      allowed: () => true,
      editorChanges: controller,
      currentStageName: () =>
          commentReferenceStage(controller.document.toPlainText()),
      onSelected: (stage) {
        manual++;
        applyCommentStage(controller, stage);
      },
      onAutoSelected: (_) {
        automatic++;
      },
    ))));
    await tester.pump();
    correctCommentFromReference(controller, previous());
    loading
        .complete([CommentStage(previous().stage!, DateTime(2030, 1, 1), .9)]);
    await tester.pumpAndSettle();
    expect(automatic, 1);
    expect(manual, 0);
    expect(controller.document.toPlainText(),
        contains('Dia de finalização: 22/01/2027'));
    expect(controller.document.toPlainText(), isNot(contains('01/01/2030')));
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });
  test(
      'corrects only matching date fields and stage, preserving embeds, styles and other values',
      () {
    final controller = editor();
    final receipt = correctCommentFromReference(controller, previous())!;
    expect(receipt.dateCount, 2);
    expect(receipt.percentageCount, 1);
    expect(receipt.nameChanged, isTrue);
    final text = controller.document.toPlainText();
    expect(
        text,
        contains(
            'Etapa atual do projeto: Desenvolvimento Plugin Raizen Solid Synctec Nesting'));
    expect(text, contains('Dia de início: 25/11/2026'));
    expect(text, contains('Dia de finalização: 22/01/2027'));
    expect(text, contains('Outro registro: 15/12/2026'));
    expect(text, contains('Percentual: 75%'));
    expect(text, startsWith('Olá 👋!'));
    final operations = controller.document.toDelta().toJson();
    expect(operations.where((op) => op['insert'] is Map).single['insert'],
        {'image': 'data:image/png;base64,example'});
    final styled = operations.firstWhere((op) =>
        op['insert'] is String &&
        (op['insert'] as String).contains('25/11/2026'));
    expect(styled['attributes']['bold'], isTrue);
    expect(styled['attributes']['color'], '#ff0000');
    expect(correctCommentFromReference(controller, previous()), isNull);
    controller.dispose();
  });
  test('undo restores the entire original rich document exactly', () {
    final controller = editor();
    final before = controller.document.toDelta().toJson();
    final receipt = correctCommentFromReference(controller, previous())!;
    expect(receipt.undo(controller), isTrue);
    expect(controller.document.toDelta().toJson(), before);
    controller.dispose();
  });
  test('late undo never discards edits typed after applying correction', () {
    final controller = editor();
    final receipt = correctCommentFromReference(controller, previous())!;
    controller.replaceText(0, 0, 'Texto novo\n', null);
    expect(receipt.undo(controller), isFalse);
    expect(controller.document.toPlainText(), startsWith('Texto novo\n'));
    controller.dispose();
  });
  test(
      'stage-only correction and ambiguous date labels do not overwrite unrelated text',
      () {
    final controller = QuillController.basic();
    controller.document.insert(0,
        'Etapa atual do projeto: Plugin\nDia de início: 10/12/2026\nDia de início: 11/12/2026\n');
    final receipt = correctCommentFromReference(controller, previous())!;
    expect(receipt.dateCount, 0);
    expect(receipt.nameChanged, isTrue);
    expect(controller.document.toPlainText(),
        contains('Dia de início: 10/12/2026\nDia de início: 11/12/2026'));
    controller.dispose();
  });
  for (final width in [320.0, 700.0]) {
    testWidgets('correction and undo actions stay inside divergences at $width',
        (tester) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final controller = editor();
      final reference = CommentReferenceController(
          allowed: () => true,
          load: () => Stream.value([
                {
                  ...previous().data,
                  'id': 'previous',
                  'enviadoEm': DateTime(2026, 12, 10)
                },
              ]));
      CommentReferenceCorrection? receipt;
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: StatefulBuilder(
                  builder: (_, setState) => CommentDateDifferencesPanel(
                      reference: reference,
                      editorChanges: controller,
                      currentText: () => controller.document.toPlainText(),
                      enabled: true,
                      onCorrect: () => setState(() => receipt =
                          correctCommentFromReference(
                              controller, reference.latest!)),
                      onUndo: receipt == null
                          ? null
                          : () => setState(() {
                                receipt!.undo(controller);
                                receipt = null;
                              }))))));
      await tester.pumpAndSettle();
      final fix = find.byKey(const ValueKey('correct-comment-reference'));
      expect(
          find.descendant(
              of: find.byKey(const ValueKey('comment-date-differences')),
              matching: fix),
          findsOneWidget);
      await tester.ensureVisible(fix);
      await tester.tap(fix);
      await tester.pumpAndSettle();
      expect(find.text('Nenhuma divergência nos campos comparados.'),
          findsOneWidget);
      expect(fix, findsNothing);
      final undo = find.byKey(const ValueKey('undo-comment-reference'));
      await tester.ensureVisible(undo);
      await tester.tap(undo);
      await tester.pumpAndSettle();
      expect(fix, findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      reference.dispose();
      controller.dispose();
    });
  }
}
