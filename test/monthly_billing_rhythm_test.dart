import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:gerenciador_horas/core/platform/local_user_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/features/metrics/monthly_billing_rhythm.dart';

void main() {
  final previewKey = GlobalKey();
  setUpAll(() async {
    if (Platform.environment['BILLING_CALENDAR_CAPTURE'] == null) return;
    for (final name in ['Roboto', 'Segoe UI', 'Ahem']) {
      await (FontLoader(name)
            ..addFont(rootBundle.load('assets/fonts/Roboto-Regular.ttf')))
          .load();
    }
    await (FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
        .load();
  });
  setUp(() => LocalUserState.memory = {});
  tearDown(() => LocalUserState.memory = null);
  Future<void> open(WidgetTester tester, double width,
      {String? userId, DateTime? month}) async {
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(RepaintBoundary(
        key: previewKey,
        child: MaterialApp(
            debugShowCheckedModeBanner: false,
            home: Scaffold(
              body: SingleChildScrollView(
                  child: MonthlyBillingRhythm(
                month: month ?? DateTime(2026, 12),
                userId: userId,
                now: DateTime(2026, 12, 14),
                goalMinutes: 5400,
                billedMinutes: 4050,
                averageMinutes: 405,
                activeDays: 10,
                dailyCapacityMinutes: 500,
                color: Colors.green,
              )),
            ))));
    await tester.pumpAndSettle();
  }

  testWidgets(
      'workday adjustment survives reopening and stays scoped to account and month',
      (tester) async {
    await open(tester, 1366, userId: 'account-a');
    await tester.tap(find.byKey(const ValueKey('edit-billing-days')));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const ValueKey('billing-available-days')), '12');
    await tester.pump();
    await tester.tap(find.text('Aplicar'));
    await tester.pumpAndSettle();
    expect(find.text('11:15'), findsOneWidget);
    await open(tester, 1366, userId: 'account-a', month: DateTime(2026, 11));
    expect(find.text('11:15'), findsNothing);
    await open(tester, 1366, userId: 'account-a');
    expect(find.text('11:15'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await open(tester, 1366, userId: 'account-a');
    expect(find.text('11:15'), findsOneWidget);
    await open(tester, 1366, userId: 'account-b');
    expect(find.text('01:44'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('vacation dates recalculate workdays and persist only on apply',
      (tester) async {
    await open(tester, 1366, userId: 'vacation-account');
    await tester.tap(find.byKey(const ValueKey('edit-billing-days')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Individuais'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Coletivas').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('add-billing-leave')));
    await tester.pumpAndSettle();
    final dates = find.descendant(
        of: find.byType(DateRangePickerDialog),
        matching: find.byType(TextField));
    expect(dates, findsNWidgets(2));
    await tester.enterText(dates.at(0), '12/19/2026');
    await tester.enterText(dates.at(1), '12/31/2026');
    await tester.tap(find.text('Adicionar').last);
    await tester.pumpAndSettle();
    expect(find.text('Coletivas: 19/12/2026 a 31/12/2026'), findsOneWidget);
    if (Platform.environment['BILLING_CALENDAR_CAPTURE']
        case final String destination) {
      await tester.runAsync(() async {
        final boundary = previewKey.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
        final image = await boundary.toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        final file = File(destination);
        await file.parent.create(recursive: true);
        await file.writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }

    await tester.tap(find.text('Aplicar'));
    await tester.pumpAndSettle();
    expect(find.text('05:38'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('edit-billing-days')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Remover período'));
    await tester.pump();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.text('05:38'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await open(tester, 1366, userId: 'vacation-account');
    expect(find.text('05:38'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('compact rhythm fits desktop and narrow screens', (tester) async {
    await open(tester, 1366);
    expect(tester.getSize(find.byType(MonthlyBillingRhythm)).height,
        lessThan(200));
    expect(find.text('06:45'), findsOneWidget);
    expect(find.text('01:44'), findsOneWidget);
    expect(tester.takeException(), isNull);
    tester.view.physicalSize = const Size(320, 900);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('edit-billing-days')));
    await tester.pumpAndSettle();
    expect(find.text('Calendário de trabalho'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Cancelar'));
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

    await edit('14');
    expect(find.text('05:38'), findsOneWidget);
    await edit('0');
    expect(find.text('Sem dias disponíveis'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('edit-billing-days')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Usar contagem automática'));
    await tester.pump();
    await tester.tap(find.text('Aplicar'));
    await tester.pumpAndSettle();
    expect(find.text('01:44'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
