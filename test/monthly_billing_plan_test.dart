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
  test('remaining weekdays and upward rounding cover the monthly balance', () {
    expect(plan().availableDays, 13);
    expect(plan().requiredMinutesPerDay, 104);
    expect(plan(days: 5).requiredMinutesPerDay, 270);
  });
  test('no available days does not divide by zero or hide the balance', () {
    expect(plan(days: 0).requiredMinutesPerDay, isNull);
    expect(plan(days: 0).remainingMinutes, 1350);
    expect(plan(days: 0, billed: 5400).requiredMinutesPerDay, 0);
  });
  test('exceeded goal never produces negative required hours', () {
    expect(plan(billed: 6000).requiredMinutesPerDay, 0);
  });
}
