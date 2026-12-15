import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/features/metrics/monthly_billing_rhythm.dart';

void main() {
  Future<void> open(WidgetTester tester, double width) async {
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
      body: SingleChildScrollView(
          child: MonthlyBillingRhythm(
        month: DateTime(2026, 12),
        now: DateTime(2026, 12, 14),
        goalMinutes: 5400,
        billedMinutes: 4050,
        averageMinutes: 405,
        activeDays: 10,
        dailyCapacityMinutes: 500,
        color: Colors.green,
      )),
    )));
    await tester.pumpAndSettle();
  }

  testWidgets('compact rhythm fits desktop and narrow screens', (tester) async {
    await open(tester, 1366);
    expect(tester.getSize(find.byType(MonthlyBillingRhythm)).height,
        lessThan(200));
    expect(find.text('06:45'), findsOneWidget);
    expect(find.text('01:44'), findsOneWidget);
    expect(tester.takeException(), isNull);
    tester.view.physicalSize = const Size(320, 900);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('available days can be adjusted and restored', (tester) async {
    await open(tester, 1366);
    Future<void> edit(String days) async {
      await tester.tap(find.byKey(const ValueKey('edit-billing-days')));
      await tester.pumpAndSettle();
      await tester.enterText(
          find.byKey(const ValueKey('billing-available-days')), days);
      await tester.pump();
      await tester.tap(find.text('Aplicar'));
      await tester.pumpAndSettle();
    }

    await edit('5');
    expect(find.text('04:30'), findsOneWidget);
    await edit('0');
    expect(find.text('Sem dias disponíveis'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('edit-billing-days')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Usar contagem automática'));
    await tester.pumpAndSettle();
    expect(find.text('01:44'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
