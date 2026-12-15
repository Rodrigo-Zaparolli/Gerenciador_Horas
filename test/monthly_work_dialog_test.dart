import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/features/edesk/monthly_work.dart';
import 'package:gerenciador_horas/features/edesk/monthly_work_dialog.dart';

void main() {
  test('Uses the twelve exact work types demonstrated in the E-Desk video', () {
    expect(monthlyWorkActivities.length, 12);
    expect(
        monthlyWorkActivities.containsKey('PS - Atividades Internas'), isTrue);
    expect(
        monthlyWorkActivities.containsKey('PS - Deslocamento não cobrado (DN)'),
        isTrue);
    expect(
        monthlyWorkActivities
            .containsKey('PS - Investimento (Inteligência Artificial)'),
        isTrue);
    expect(
        monthlyWorkActivities
            .containsKey('PS - Mercado Externo - Distribuidores'),
        isTrue);
  });

  testWidgets(
      'Every PS work type can be selected and is sent unchanged to E-Desk',
      (tester) async {
    tester.view.physicalSize = const Size(1100, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final activity in monthlyWorkActivities.keys) {
      Map<String, dynamic>? sent;
      await tester.pumpWidget(MaterialApp(
          home: MonthlyWorkDialog(
        key: ValueKey(activity),
        request: '2268147',
        initialAttendant: 'Rodrigo Zaparolli',
        ownerProvider: () => 'test-owner',
        sender: (data) async {
          sent = data;
          throw StateError('Stopped by test before remote creation');
        },
      )));
      final dropdown = find.byKey(const ValueKey('monthly-work-type'));
      await tester.tap(dropdown);
      await tester.pumpAndSettle();
      final menu = find.byType(Scrollable).last;
      final option = find.descendant(of: menu, matching: find.text(activity));
      await tester.scrollUntilVisible(option, 150, scrollable: menu);
      await tester.tap(option);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Criar e cadastrar'));
      await tester.pumpAndSettle();
      expect(sent?['activity'], activity);
      expect(sent?['subject'], activity);
      expect(sent?['description'], monthlyWorkActivities[activity]);
    }
  });

  testWidgets(
      'Monthly work offers all existing hour types and preserves selection',
      (tester) async {
    tester.view.physicalSize = const Size(1100, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
        home: MonthlyWorkDialog(
      request: '2268147',
      initialAttendant: 'Rodrigo Zaparolli',
      ownerProvider: () => 'test-owner',
    )));
    await tester.tap(find.text('Hs N\u00e3o Cobradas'));
    await tester.pumpAndSettle();
    for (final label in [
      'Hs Cobradas',
      'Hs Investimento',
      'Hs N\u00e3o Cobradas',
      'Hs Internas',
      'Outras',
      'Hs N\u00e3o Informadas'
    ]) {
      expect(find.text(label), findsWidgets);
    }
    await tester.tap(find.text('Hs Internas').last);
    await tester.pumpAndSettle();
    expect(find.text('Hs Internas'), findsOneWidget);
  });

  testWidgets(
      'Retries only local registration after a confirmed remote creation',
      (tester) async {
    tester.view.physicalSize = const Size(1100, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var sends = 0, saves = 0;
    await tester.pumpWidget(MaterialApp(
        home: MonthlyWorkDialog(
      request: '2268147',
      initialAttendant: 'Rodrigo Zaparolli',
      ownerProvider: () => 'test-owner',
      sender: (data) async {
        sends++;
        expect(data['activity'], 'PS - Atividades Internas');
        return {
          'ok': true,
          'operation': 'mensal',
          'solicitacao': '2268147',
          'workId': '7',
          'activity': data['activity'],
          'attendant': data['attendant'],
          'requestClient': 'PROMOB SOFTWARES S.A.'
        };
      },
      importProject: (project) async {
        saves++;
        expect(project.subTasks!.single.subId, '7');
        expect(project.subTasks!.single.edeskSolicitacao, '2268147');
        if (saves == 1) throw StateError('offline');
        return 1;
      },
    )));
    await tester.tap(find.text('Criar e cadastrar'));
    await tester.pumpAndSettle();
    expect(sends, 1);
    expect(find.text('Cadastrar no sistema'), findsOneWidget);
    await tester.tap(find.text('Cadastrar no sistema'));
    await tester.pumpAndSettle();
    expect(sends, 1);
    expect(saves, 2);
    expect(find.textContaining('Cadastrado no sistema.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Attendant is the signed-in user and suggestions stay editable',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
        home: MonthlyWorkDialog(
      request: '2268147',
      initialAttendant: 'Rodrigo Zaparolli',
      ownerProvider: () => 'owner',
    )));
    final attendant = tester.widget<TextField>(find.byWidgetPredicate((w) =>
        w is TextField && w.decoration?.labelText == 'Atendente no E-Desk'));
    expect(attendant.readOnly, isTrue);
    final menu = find.byTooltip('Sugestões de assunto');
    await tester.ensureVisible(menu);
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PopupMenuItem<String>).last);
    await tester.pumpAndSettle();
    final subject = find.byWidgetPredicate((w) =>
        w is TextField && w.decoration?.labelText == 'Assunto do trabalho');
    expect(tester.widget<TextField>(subject).controller!.text,
        contains(DateTime.now().year.toString()));
    await tester.enterText(subject, 'Assunto ajustado pelo usuário');
    expect(tester.widget<TextField>(subject).controller!.text,
        'Assunto ajustado pelo usuário');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Remote failure never allows an automatic resend',
      (tester) async {
    tester.view.physicalSize = const Size(1100, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var sends = 0;
    await tester.pumpWidget(MaterialApp(
        home: MonthlyWorkDialog(
      request: '2268147',
      initialAttendant: 'Rodrigo Zaparolli',
      ownerProvider: () => 'owner',
      sender: (_) async {
        sends++;
        throw StateError('timeout');
      },
      importProject: (_) async => throw StateError('Must not register'),
    )));
    await tester.tap(find.text('Criar e cadastrar'));
    await tester.pumpAndSettle();
    final button = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Criar e cadastrar'));
    expect(button.onPressed, isNull);
    expect(sends, 1);
    expect(find.textContaining('não será repetido automaticamente'),
        findsOneWidget);
  });
}
