import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/core/theme/app_appearance.dart';
import 'package:gerenciador_horas/features/project_hours/hours_central_dialog.dart';
import 'support/hours_fixtures.dart';

void main() {
  for (final theme in [
    AppVisualTheme.light,
    AppVisualTheme.dark,
    AppVisualTheme.black,
    AppVisualTheme.petroleum,
    AppVisualTheme.ocean
  ]) {
    testWidgets('Central renders, expands and maximizes in ${theme.label}',
        (tester) async {
      tester.view.physicalSize = const Size(1366, 768);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      AppAppearance.instance.value = theme;
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: HoursCentralDialog(
                  authorized: (_) => true,
                  load: (alive, progress) async => hoursFixture()))));
      await tester.pumpAndSettle();
      expect(find.text('Central de Horas dos Projetos'), findsOneWidget);
      expect(find.text('Consumo de horas'), findsOneWidget);
      await tester.tap(find.byTooltip('Maximizar'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Restaurar tamanho'), findsOneWidget);
      final tab = find.widgetWithText(ChoiceChip, 'Por Projeto');
      await tester.ensureVisible(tab);
      await tester.tap(tab);
      await tester.pumpAndSettle();
      final details = find.byTooltip('Ver trabalhos e lançamentos').first;
      await tester.ensureVisible(details);
      await tester.tap(details);
      await tester.pumpAndSettle();
      expect(find.text('Trabalhos de 100'), findsOneWidget);
      final stage = find.byType(ExpansionTile).first;
      await tester.ensureVisible(stage);
      await tester.tap(stage);
      await tester.pumpAndSettle();
      expect(find.textContaining('Atividades registradas'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets(
      'filters and tab changes do not refetch; clearing restores totals',
      (tester) async {
    tester.view.physicalSize = const Size(1366, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var reads = 0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: HoursCentralDialog(
                authorized: (_) => true,
                load: (alive, progress) async {
                  reads++;
                  return hoursFixture();
                }))));
    await tester.pumpAndSettle();
    final input = find.byType(TextField).first;
    await tester.enterText(input, 'Cliente 200');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text('100'), findsNothing);
    expect(reads, 1);
    await tester.tap(find.widgetWithText(TextButton, 'Limpar'));
    await tester.pumpAndSettle();
    expect(reads, 1);
    for (final label in [
      'Por Cliente',
      'Por Trabalho',
      'Por Fase',
      'Por Período',
      'Lançamentos',
      'Análises'
    ]) {
      final tab = find.widgetWithText(ChoiceChip, label);
      await tester.ensureVisible(tab);
      await tester.tap(tab);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(reads, 1);
    }
  });
  testWidgets('small screen and loading error do not overflow', (tester) async {
    final previousError = FlutterError.onError;
    FlutterError.onError = (details) {
      FlutterError.dumpErrorToConsole(details);
      previousError!(details);
    };
    addTearDown(() => FlutterError.onError = previousError);
    tester.view.physicalSize = const Size(390, 750);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: HoursCentralDialog(
                authorized: (_) => true,
                load: (alive, progress) async => hoursFixture()))));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: HoursCentralDialog(
                key: const ValueKey('error'),
                authorized: (_) => true,
                load: (alive, progress) async =>
                    throw StateError('offline')))));
    await tester.pumpAndSettle();
    expect(find.text('Tentar novamente'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('account permission change hides loaded data and disables export',
      (tester) async {
    var allowed = true;
    Widget app() => MaterialApp(
        home: Scaffold(
            body: HoursCentralDialog(
                authorized: (_) => allowed,
                load: (alive, progress) async => hoursFixture())));
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    allowed = false;
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.text('Cliente 100'), findsNothing);
    expect(find.textContaining('A conta ou as permissões mudaram'),
        findsOneWidget);
    final pdf = tester.widget<OutlinedButton>(
        find.widgetWithText(OutlinedButton, 'Gerar PDF'));
    expect(pdf.onPressed, isNull);
  });
}
