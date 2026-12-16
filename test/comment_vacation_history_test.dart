import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/domain/models/comment_category.dart';
import 'package:gerenciador_horas/features/comment_queue/comment_queue.dart';
import 'package:gerenciador_horas/features/comment_queue/holiday_notice.dart';
import 'package:gerenciador_horas/features/dashboard/comentario/controllers/comment_reference_controller.dart';
import 'package:gerenciador_horas/features/dashboard/comentario/widgets/comment_reference_panels.dart';
import 'support/comment_queue_memory.dart';

void main() {
  final collective = HolidayNotice(HolidayNoticeKind.collective,
          start: DateTime(2026, 12, 21),
          end: DateTime(2027, 1, 4),
          returns: DateTime(2027, 1, 5))
      .text('Consultor');
  Map<String, dynamic> row(String id, int day, String text) => {
        'id': id,
        'status': 'Enviado',
        'enviadoEm': DateTime(2026, 12, day, 10),
        'comentario': text,
        'usuario': 'Consultor',
        'tipoComentario': 'Externo',
      };
  const progress =
      'Etapa atual do projeto: Implantação\nEntrega prevista: 18/12/2026';

  test(
      'recognizes both legacy vacation templates and avoids ordinary vacation mentions',
      () {
    expect(isVacationComment({'comentario': collective}), isTrue);
    expect(isVacationComment({'comentario': '$collective\n$progress',
      'modeloDescricao': 'Férias coletivas'}), isTrue);
    expect(
        isVacationComment({
          'comentario':
              HolidayNotice(HolidayNoticeKind.individual).text('Consultor')
        }),
        isTrue);
    expect(
        isVacationComment({
          'comentario': '$progress\nEstarei de férias entre os dias 21 e 04.'
        }),
        isFalse);
    expect(
        isVacationComment({
          'comentario': 'O cliente retornou das férias e validou a implantação.'
        }),
        isFalse);
    expect(
        isVacationComment({
          'comentario': collective,
          'categoriaComentario': 'acompanhamento'
        }),
        isFalse);
    expect(
        isVacationComment({
          'comentario': 'Aviso personalizado',
          'categoriaComentario': 'comunicado_ferias'
        }),
        isTrue);
  });
  test(
      'queue history tags vacation notice without altering its immutable identity or snapshot',
      () {
    final data = queueFixture().data;
    data['text'] = collective;
    data['snapshot'] = {
      ...Map<String, dynamic>.from(data['snapshot']),
      'comentario': collective
    };
    final queued = QueuedComment(data);
    final id = queued.id;
    expect(queued.historySnapshot['categoriaComentario'], 'comunicado_ferias');
    expect(queued.snapshot.containsKey('categoriaComentario'), isFalse);
    expect(queued.id, id);
  });
  test(
      'holiday send never replaces progress reference or stage baseline and records stay intact',
      () async {
    final original = row('notice', 16, collective);
    final reference = CommentReferenceController(
        allowed: () => true,
        load: () => Stream.value([row('progress', 15, progress), original]));
    await Future<void>.delayed(Duration.zero);
    expect(reference.latest?.id, 'progress');
    expect(reference.baseline('Implantação')?.id, 'progress');
    expect(reference.notices.single.id, 'notice');
    expect(reference.sent.length, 2);
    expect(original.containsKey('categoriaComentario'), isFalse);
    reference.dispose();
  });
  test('project with vacation notices only has no artificial progress baseline',
      () async {
    final reference = CommentReferenceController(
        allowed: () => true,
        load: () => Stream.value([row('notice', 16, collective)]));
    await Future<void>.delayed(Duration.zero);
    expect(reference.latest, isNull);
    expect(reference.baseline(null), isNull);
    expect(reference.notices.length, 1);
    reference.dispose();
  });
  for (final width in [320.0, 1366.0]) {
    testWidgets('vacation history is separate and accessible at $width',
        (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final reference = CommentReferenceController(
          allowed: () => true,
          load: () => Stream.value(
              [row('progress', 15, progress), row('notice', 16, collective)]));
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SizedBox(
                  height: 600,
                  width: 400,
                  child: PreviousSentCommentPanel(reference: reference)))));
      await tester.pumpAndSettle();
      expect(find.text('Comunicados de férias (1)'), findsOneWidget);
      expect(
          find.textContaining('Entrega prevista: 18/12/2026'), findsOneWidget);
      expect(find.text(collective), findsNothing);
      await tester.tap(find.byKey(const ValueKey('vacation-comment-history')));
      await tester.pumpAndSettle();
      expect(find.text('Comunicados de férias'), findsOneWidget);
      expect(find.text(collective), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Fechar'));
      await tester.pumpAndSettle();
      expect(
          find.textContaining('Entrega prevista: 18/12/2026'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      reference.dispose();
    });
  }
}
