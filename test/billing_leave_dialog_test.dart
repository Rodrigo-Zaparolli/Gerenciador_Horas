import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/domain/models/billing_work_calendar.dart';
import 'package:gerenciador_horas/features/metrics/billing_leave_dialog.dart';
import 'package:gerenciador_horas/features/metrics/billing_workdays_dialog.dart';

void main() {
  test('date formatter accepts compact and formatted dates', () {
    for (final input in ['19122026', '19/12/2026']) {
      final result = vacationDateFormatter.formatEditUpdate(
          TextEditingValue.empty,
          TextEditingValue(
              text: input,
              selection: TextSelection.collapsed(offset: input.length)));
      expect(result.text, '19/12/2026');
      expect(result.selection.baseOffset, 10);
    }
  });

  Future<void> open(WidgetTester tester, {double width = 1000}) async {
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => Scaffold(
                body: TextButton(
                    onPressed: () => showDialog<DateTimeRange>(
                        context: context,
                        builder: (_) =>
                            BillingLeaveDialog(month: DateTime(2026, 12))),
                    child: const Text('Abrir'))))));
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
  }

  testWidgets(
      'two calendars align horizontally and compact input selects across years',
      (tester) async {
    await open(tester);
    final calendars = find.byType(CalendarDatePicker);
    expect(calendars, findsNWidgets(2));
    expect(tester.getTopLeft(calendars.at(0)).dy,
        tester.getTopLeft(calendars.at(1)).dy);
    await tester.enterText(
        find.byKey(const ValueKey('leave-start')), '19122026');
    await tester.enterText(find.byKey(const ValueKey('leave-end')), '06012027');
    await tester.pumpAndSettle();
    expect(find.text('19/12/2026 a 06/01/2027 · 13 dias úteis no período'),
        findsOneWidget);
    expect(tester.widget<CalendarDatePicker>(calendars.at(0)).initialDate,
        DateTime(2026, 12, 19));
    expect(tester.widget<CalendarDatePicker>(calendars.at(1)).initialDate,
        DateTime(2027, 1, 6));
    expect(tester.takeException(), isNull);
  });

  testWidgets('invalid dates and reversed ranges cannot be saved',
      (tester) async {
    await open(tester);
    await tester.enterText(
        find.byKey(const ValueKey('leave-start')), '31112026');
    await tester.tap(find.text('Adicionar'));
    await tester.pumpAndSettle();
    expect(find.text('Informe uma data válida.'), findsOneWidget);
    await tester.enterText(
        find.byKey(const ValueKey('leave-start')), '19122026');
    await tester.enterText(find.byKey(const ValueKey('leave-end')), '18122026');
    await tester.tap(find.text('Adicionar'));
    await tester.pumpAndSettle();
    expect(find.text('O término deve ser igual ou posterior ao início.'),
        findsOneWidget);
    expect(find.byType(BillingLeaveDialog), findsOneWidget);
  });

  testWidgets('narrow view stacks calendars and remains scrollable',
      (tester) async {
    await open(tester, width: 320);
    final calendars = find.byType(CalendarDatePicker);
    expect(tester.getTopLeft(calendars.at(1)).dy,
        greaterThan(tester.getTopLeft(calendars.at(0)).dy));
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.byType(BillingLeaveDialog), findsNothing);
  });

  testWidgets(
      'existing collective vacation stays visible and editable as vacations',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: BillingWorkdaysDialog(
                month: DateTime(2026, 12),
                calendar: BillingWorkCalendar(leaves: [
                  BillingLeavePeriod(
                      DateTime(2026, 12, 19), DateTime(2027, 1, 6),
                      kind: BillingLeaveKind.collective)
                ])))));
    expect(find.text('Férias: 19/12/2026 a 06/01/2027'), findsOneWidget);
    expect(find.byType(DropdownButton<BillingLeaveKind>), findsNothing);
    await tester.ensureVisible(find.byTooltip('Editar período'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Editar período'));
    await tester.pumpAndSettle();
    expect(find.text('Editar férias'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('leave-end')), '05012027');
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(find.text('Férias: 19/12/2026 a 05/01/2027'), findsOneWidget);
  });
}
