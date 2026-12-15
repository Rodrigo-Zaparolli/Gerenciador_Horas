import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/domain/models/billing_work_calendar.dart';
import 'package:gerenciador_horas/domain/models/monthly_billing_plan.dart';

void main() {
  final collective = BillingWorkCalendar(leaves: [
    BillingLeavePeriod(DateTime(2026, 12, 19), DateTime(2027, 1, 4),
        kind: BillingLeaveKind.collective)
  ]);
  test(
      'work through December 18 leaves three workdays and requires 06:10 per day',
      () {
    expect(const BillingWorkCalendar().workdays(DateTime(2026, 12)), 23);
    expect(collective.workdays(DateTime(2026, 12)), 14);
    final plan = MonthlyBillingPlan(
        month: DateTime(2026, 12),
        now: DateTime(2026, 12, 15),
        goalMinutes: 5400,
        billedMinutes: 4290,
        calendar: collective);
    expect(plan.remainingDays, 3);
    expect(plan.requiredMinutesPerDay, 370);
    expect(collective.workdays(DateTime(2027, 1)), 19);
  });
  test('individual vacation during the year only affects overlapping months',
      () {
    final calendar = BillingWorkCalendar(leaves: [
      BillingLeavePeriod(DateTime(2026, 7, 6), DateTime(2026, 7, 10)),
      ...collective.leaves
    ]);
    expect(calendar.workdays(DateTime(2026, 7)), 18);
    expect(calendar.workdays(DateTime(2026, 12)), 14);
  });
  test('overlapping periods, holidays and weekends never subtract a day twice',
      () {
    final calendar = BillingWorkCalendar(leaves: [
      BillingLeavePeriod(DateTime(2026, 12, 1), DateTime(2026, 12, 4)),
      BillingLeavePeriod(DateTime(2026, 12, 3), DateTime(2026, 12, 7))
    ], holidays: [
      DateTime(2026, 12, 3),
      DateTime(2026, 12, 7),
      DateTime(2026, 12, 7),
      DateTime(2026, 12, 19)
    ]);
    expect(calendar.workdays(DateTime(2026, 12)), 18);
  });
  test('saved vacation types and cross-year dates survive reloading', () {
    final restored = BillingWorkCalendar.fromJson(collective.toJson());
    expect(restored.leaves.single.kind, BillingLeaveKind.collective);
    expect(restored.workdays(DateTime(2026, 12)), 14);
    expect(restored.workdays(DateTime(2027, 1)), 19);
  });
}
