import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/features/comment_queue/holiday_notice.dart';
import 'package:gerenciador_horas/features/comment_queue/holiday_notice_dialog.dart';
import 'dashboard_cards_test.dart' as fixture;
import 'support/comment_queue_memory.dart';

void main() {
  test('dates, plain HTML safety and queue identities preserve one request', () {
    final notice = HolidayNotice(HolidayNoticeKind.collective,
      start: DateTime(2026,12,21), end:DateTime(2027,1,4), returns:DateTime(2027,1,5));
    expect(notice.validate(),isNull);
    expect(notice.text('Consultor'),contains('21/12/2026 a 04/01/2027'));
    final p = fixture.project([fixture.task('2','01:00'),fixture.task('3','02:00')]);
    final a = holidayComment(p,'2','Externo','Olá!\n<script>');
    expect(a.html,contains('[[EDESK_HTML]]'));
    expect(a.html,contains('&lt;script&gt;'));
    expect(a.id,holidayComment(p,'2','Externo','Olá!\n<script>').id);
    expect(() => holidayComment(p,'9','Externo','Teste'),throwsStateError);
    notice.returns=DateTime(2027,1,4);
    expect(notice.validate(),isNotNull);
    final individual=HolidayNotice(HolidayNoticeKind.individual);
    expect(individual.validate(),isNotNull);
    expect(individual.text('Consultor'),endsWith('Consultor'));
  });
  testWidgets('selects projects, changes model and queues once after review', (tester) async {
    tester.view.physicalSize=const Size(1300,900);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store=MemoryCommentQueue();
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: HolidayNoticeDialog(
      projects:[fixture.project([fixture.task('2','01:00'), fixture.task('3','02:00')])],store:store,
      consultant:'Consultor',allowed:()=>true))));
    await tester.tap(find.textContaining('Selecionar todos da busca'));
    await tester.pumpAndSettle();
    expect(find.text('Trabalho para publicar o coment\u00e1rio'), findsNothing);
    await tester.tap(find.text('Conferir comunicado'));
    await tester.pumpAndSettle();
    expect(store.entries,isEmpty);
    await tester.tap(find.text('Adicionar à fila'));
    // The underlying preparation button remains busy until the success dialog
    // closes; its progress indicator intentionally keeps animating.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Comunicado preparado'), findsOneWidget);
    expect(store.entries,hasLength(1));
    expect(store.content.values.single.type,'Externo');
    expect(tester.takeException(),isNull);
  });
  testWidgets('changing end updates return and message without erasing manual edits', (tester) async {
    tester.view.physicalSize = const Size(1300, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: HolidayNoticeDialog(
      projects: [], store: MemoryCommentQueue(), consultant: 'Consultor', allowed: () => true))));
    final editor = find.byType(TextField).last;
    final original = tester.widget<TextField>(editor).controller!.text;
    await tester.enterText(editor, '$original\nMensagem personalizada.');
    await tester.tap(find.text('Fim: 04/01/2027'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('5'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Fim: 05/01/2027'), findsOneWidget);
    expect(find.text('Retorno: 06/01/2027'), findsOneWidget);
    final text = tester.widget<TextField>(editor).controller!.text;
    expect(text, contains('21/12/2026 a 05/01/2027'));
    expect(text, contains('06/01/2027'));
    expect(text, endsWith('Mensagem personalizada.'));
    expect(tester.takeException(), isNull);
  });
}
