import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/features/dashboard/comentario/comment_date_comparison.dart';
import 'package:gerenciador_horas/features/dashboard/comentario/controllers/comment_reference_controller.dart';
import 'package:gerenciador_horas/features/dashboard/comentario/widgets/comment_reference_panels.dart';

Map<String, dynamic> sent(String id, int day, String stage,
        {String status = 'Enviado'}) =>
    {
      'id': id,
      'status': status,
      'enviadoEm': DateTime(2026, 12, day, 16, 40),
      'usuario': 'Consultor',
      'tipoComentario': 'Externo',
      'comentario':
          'Etapa atual do projeto: $stage\nEntrega prevista: 18/12/2026',
    };

void main() {
  testWidgets(
      'Plugin model compares the screenshot dates despite a different stage name',
      (tester) async {
    tester.view.physicalSize = const Size(1366, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const previous = 'PROGRESSO DESTE PROJETO:\n'
        'Etapa atual do projeto: Desenvolvimento Plugin Raizen Solid Synctec Nesting\n'
        'Dia de início: 25/11/2026\nDia de finalização: 22/01/2027\nPercentual: 75%';
    const current = 'Etapa atual do projeto: Desenvolvimento Plugin\n'
        'Dia de início: 06/07/2026\nDia de finalização: 15/12/2026\nPercentual: 80%';
    final reference = CommentReferenceController(
        allowed: () => true,
        load: () => Stream.value([
              {...sent('plugin', 10, 'unused'), 'comentario': previous},
            ]));
    final editor = TextEditingController(text: current);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Row(children: [
      Expanded(
          child: CommentDateDifferencesPanel(
              reference: reference,
              editorChanges: editor,
              currentText: () => editor.text,
              enabled: true)),
      SizedBox(
          width: 430,
          child: PreviousSentCommentPanel(
              reference: reference,
              editorChanges: editor,
              currentText: () => editor.text)),
    ]))));
    await tester.pumpAndSettle();
    expect(find.text('3 alterações'), findsOneWidget);
    for (final value in [
      'Anterior: 25/11/2026',
      'Novo: 06/07/2026',
      'Anterior: 22/01/2027',
      'Novo: 15/12/2026',
      'Anterior: 75%',
      'Novo: 80%'
    ]) {
      expect(find.text(value), findsOneWidget);
    }
    expect(
        find.text(
            'O nome da etapa difere do último acompanhamento. Confira a referência ao lado.'),
        findsOneWidget);
    final old = tester.widget<SelectableText>(find.byType(SelectableText));
    expect(
        old.textSpan!.children!
            .whereType<TextSpan>()
            .where((s) => s.style?.backgroundColor != null)
            .length,
        3);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    reference.dispose();
    editor.dispose();
  });
  test('confirmed send date wins over draft dates and later edits', () {
    final rows = [
      sent('sent', 15, 'Implantação')..['dataHora'] = DateTime(2027),
      sent('draft', 18, 'Implantação', status: 'Rascunho'),
      sent('failed', 17, 'Implantação', status: 'Erro'),
      sent('latest', 16, 'Desenvolvimento')
    ];
    final refs = SentCommentReference.confirmed(rows);
    expect(refs.map((r) => r.id), ['latest', 'sent']);
    expect(refs.last.sentAt, DateTime(2026, 12, 15, 16, 40));
  });
  test('compares named fields, normalizes accents and ignores unchanged dates',
      () {
    final diff = CommentDateComparison(
        'Início: 14/12/2026\nEntrega: 18/12/2026',
        'Entrega: 18/12/2026\nInicio: 16/12/2026');
    expect(diff.comparableFields, 2);
    expect(diff.differences.single.previous, '14/12/2026');
    expect(diff.differences.single.current, '16/12/2026');
  });
  test('supports next-line values and ISO dates without false differences', () {
    final diff =
        CommentDateComparison('Entrega:\n2026-12-18', 'Entrega: 18/12/2026');
    expect(diff.comparableFields, 1);
    expect(diff.differences, isEmpty);
  });
  test(
      'ambiguous duplicate labels, impossible dates and unmatched fields are not compared',
      () {
    for (final previous in [
      'Entrega: 31/11/2026',
      'Entrega: 10/12/2026\nEntrega: 18/12/2026',
      'Outra data: 18/12/2026'
    ]) {
      final diff = CommentDateComparison(previous, 'Entrega: 22/12/2026');
      expect(diff.comparableFields, 0);
      expect(diff.differences, isEmpty);
    }
  });
  test('compares both endpoints within matching labeled date ranges', () {
    final diff = CommentDateComparison(
        'Férias: 19/12/2026 a 06/01/2027', 'Férias: 21/12/2026 a 05/01/2027');
    expect(diff.differences.length, 2);
  });
  test(
      'history stream compares with displayed follow-up even when stage names differ',
      () async {
    final stream = StreamController<List<Map<String, dynamic>>>();
    final reference = CommentReferenceController(
        load: () => stream.stream, allowed: () => true);
    stream.add(
        [sent('old', 14, 'Implantação'), sent('new', 16, 'Desenvolvimento')]);
    await Future<void>.delayed(Duration.zero);
    expect(reference.latest?.id, 'new');
    expect(reference.baseline('implantacao')?.id, 'new');
    expect(reference.baseline('Contato inicial')?.id, 'new');
    stream.add([sent('sent-now', 17, 'Implantação')]);
    await Future<void>.delayed(Duration.zero);
    expect(reference.latest?.id, 'sent-now');
    reference.dispose();
    await stream.close();
  });
  test('account changes hide history and failed streams expose retry state',
      () async {
    var allowed = true;
    final reference = CommentReferenceController(
        load: () => Stream.value([sent('old', 15, 'Implantação')]),
        allowed: () => allowed);
    await Future<void>.delayed(Duration.zero);
    expect(reference.latest, isNotNull);
    allowed = false;
    expect(reference.latest, isNull);
    expect(reference.baseline(null), isNull);
    reference.dispose();
    final failed = CommentReferenceController(
        load: () => Stream.error(StateError('offline')), allowed: () => true);
    await Future<void>.delayed(Duration.zero);
    expect(failed.failed, isTrue);
    expect(failed.latest, isNull);
    failed.dispose();
  });
  for (final width in [320.0, 700.0, 1366.0]) {
    testWidgets(
        'reference and comparison fit at $width and follow editor changes',
        (tester) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final reference = CommentReferenceController(
          load: () => Stream.value([
                sent('confirmed', 15, 'Implantação'),
                sent('draft', 16, 'Implantação', status: 'Rascunho')
              ]),
          allowed: () => true);
      final editor = TextEditingController(
          text:
              'Etapa atual do projeto: Implantação\nEntrega prevista: 22/12/2026');
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: Row(children: [
        Expanded(
            child: CommentEditorComparisonLayout(
                editor: TextField(
                    controller: editor, maxLines: null, expands: true),
                comparison: CommentDateDifferencesPanel(
                    reference: reference,
                    editorChanges: editor,
                    currentText: () => editor.text,
                    enabled: true))),
        if (width > 1000)
          SizedBox(
              width: 400,
              child: PreviousSentCommentPanel(
                  reference: reference,
                  editorChanges: editor,
                  currentText: () => editor.text)),
      ]))));
      await tester.pumpAndSettle();
      expect(find.text('Novo: 22/12/2026'), findsOneWidget);
      if (width > 1000) {
        final text = tester.widget<SelectableText>(find.byType(SelectableText));
        expect(
            text.textSpan!.children!
                .whereType<TextSpan>()
                .any((span) => span.style?.backgroundColor != null),
            isTrue);
      }
      editor.text =
          'Etapa atual do projeto: Implantação\nEntrega prevista: 18/12/2026';
      await tester.pumpAndSettle();
      expect(find.text('Nenhuma divergência nos campos comparados.'),
          findsOneWidget);
      if (width > 1000) {
        final text = tester.widget<SelectableText>(find.byType(SelectableText));
        expect(
            text.textSpan!.children!
                .whereType<TextSpan>()
                .any((span) => span.style?.backgroundColor != null),
            isFalse);
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      reference.dispose();
      editor.dispose();
    });
  }
  testWidgets(
      'previous image failure is contained and missing history is explicit',
      (tester) async {
    final reference = CommentReferenceController(
        load: () => Stream.value([
              sent('image', 15, 'Implantação')..['imagemBase64'] = 'not-base64'
            ]),
        allowed: () => true);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SizedBox(
                height: 400,
                child: PreviousSentCommentPanel(reference: reference)))));
    await tester.pumpAndSettle();
    expect(find.text('Imagem indisponível.'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    reference.dispose();
  });
}
