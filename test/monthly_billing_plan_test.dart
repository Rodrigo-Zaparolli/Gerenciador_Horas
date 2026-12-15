import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/domain/models/monthly_billing_plan.dart';

void main() {
  MonthlyBillingPlan plan({int? days, int billed = 4050}) => MonthlyBillingPlan(
        month: DateTime(2026, 12),
        now: DateTime(2026, 12, 14),
        goalMinutes: 5400,
        billedMinutes: billed,
        availableDaysOverride: days,
      );
  test('monthly goal uses all workdays and ignores already billed hours', () {
    expect(plan().availableDays, 23);
    expect(plan().requiredMinutesPerDay, 235);
    expect(plan(days: 12).requiredMinutesPerDay, 450);
    expect(plan(days: 12, billed: 0).requiredMinutesPerDay, 450);
    expect(plan(days: 12, billed: 6000).requiredMinutesPerDay, 450);
    expect(plan(days: 5).requiredMinutesPerDay, 1080);
  });
  test('no available days does not divide by zero or hide the balance', () {
    expect(plan(days: 0).requiredMinutesPerDay, isNull);
    expect(plan(days: 0).remainingMinutes, 1350);
    expect(plan(days: 0, billed: 5400).requiredMinutesPerDay, isNull);
  });
  test('daily monthly goal remains fixed after reaching the target', () {
    expect(plan(billed: 6000).requiredMinutesPerDay, 235);
  });
}
