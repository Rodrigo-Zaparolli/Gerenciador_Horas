import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/features/project_deadlines/deadline_data.dart';
import 'package:gerenciador_horas/features/project_deadlines/deadline_central.dart';
import 'package:gerenciador_horas/core/theme/app_appearance.dart';
import 'support/hours_fixtures.dart';

void main() {
  testWidgets('monthly shortcut lists only deadlines in current month and year', (tester) async {
    tester.view.physicalSize=const Size(1366,768);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final a=hoursTask('1','Prazo deste mês',8)..planEnd=DateTime(2026,12,1);
    final b=hoursTask('2','Prazo próximo ano',8)..planEnd=DateTime(2027,12,1);
    final c=hoursTask('3','Prazo outro mês',8)..planEnd=DateTime(2026,11,30);
    final d=hoursTask('4','Sem data',8);
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:DeadlineCentral(monthOnly:true,
      now:DateTime(2026,12,8),load:()async=>projectDeadlines([hoursProject('100',tasks:[a,b,c,d])])))));
    await tester.pumpAndSettle();
    expect(find.text('Prazo deste mês'),findsOneWidget);
    expect(find.text('Prazo próximo ano'),findsNothing);
    expect(find.text('Prazo outro mês'),findsNothing);
    expect(find.text('Sem data'),findsNothing);
    expect(find.text('Este mês'),findsWidgets);
    expect(tester.takeException(),isNull);
  });
  testWidgets('deadline modal fits a narrow screen', (tester) async {
    tester.view.physicalSize = const Size(390, 750);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: DeadlineCentral(
                load: () async => projectDeadlines([hoursProject('100')])))));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
  final now = DateTime(2026, 12, 8, 23, 30);
  test('missing deadline never invents a date and completed status wins', () {
    final task = hoursTask('2', 'Contato inicial', 8),
        project = hoursProject('100');
    final d = ProjectDeadline(project, task);
    expect(d.state(now), DeadlineState.none);
    task.planEnd = DateTime(2026, 12, 8, 8);
    expect(d.state(now), DeadlineState.today);
    task.planEnd = DateTime(2026, 12, 7);
    expect(d.state(now), DeadlineState.late);
    expect(d.days(now), -1);
    task.planEnd = DateTime(2026, 12, 15);
    expect(d.state(now), DeadlineState.soon);
    task.planEnd = DateTime(2026, 12, 16);
    expect(d.state(now), DeadlineState.future);
    task.status = 'TRAB_FIM';
    expect(d.state(now), DeadlineState.done);
    expect(ProjectDeadline(project, task, archived: true).completed, isTrue);
  });
  for (final theme in AppVisualTheme.values.where((v) => [
        AppVisualTheme.light,
        AppVisualTheme.dark,
        AppVisualTheme.black,
        AppVisualTheme.petroleum,
        AppVisualTheme.ocean
      ].contains(v))) {
    testWidgets('deadlines expand and filter in ${theme.label}',
        (tester) async {
      tester.view.physicalSize = const Size(1366, 768);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      AppAppearance.instance.value = theme;
      final task = hoursTask('2', 'Etapa visível', 8)
        ..planEnd = DateTime(2026, 12, 10);
      final rows = projectDeadlines([
        hoursProject('100', tasks: [task])
      ]);
      var reads = 0;
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: DeadlineCentral(
                  now: now,
                  load: () async {
                    reads++;
                    return rows;
                  }))));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cliente 100'));
      await tester.pumpAndSettle();
      expect(find.text('Etapa visível'), findsOneWidget);
      expect(find.text('Vence em 2 dias'), findsWidgets);
      await tester.enterText(find.byType(TextField), 'inexistente');
      await tester.pumpAndSettle();
      expect(find.text('Nenhum prazo encontrado para os filtros selecionados.'),
          findsOneWidget);
      expect(reads, 1);
      expect(tester.takeException(), isNull);
    });
  }
}
