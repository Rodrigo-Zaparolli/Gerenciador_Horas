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
  test('remaining balance is divided by remaining scheduled workdays', () {
    expect(plan().availableDays, 23);
    expect(plan().remainingDays, 13);
    expect(plan().requiredMinutesPerDay, 104);
    expect(plan(days: 14).remainingDays, 4);
    expect(plan(days: 14).requiredMinutesPerDay, 338);
  });
  test('more billed hours reduce the required pace on the same day', () {
    expect(plan(days: 14, billed: 4350).requiredMinutesPerDay,
        lessThan(plan(days: 14).requiredMinutesPerDay!));
    expect(plan(days: 14, billed: 4350).requiredMinutesPerDay, 263);
  });
  test('no available days does not divide by zero or hide the balance', () {
    expect(plan(days: 0).requiredMinutesPerDay, isNull);
    expect(plan(days: 0).remainingMinutes, 1350);
    expect(plan(days: 0, billed: 5400).requiredMinutesPerDay, 0);
  });
  test('reached and exceeded goals require no further billed hours', () {
    expect(plan(billed: 5400).requiredMinutesPerDay, 0);
    expect(plan(billed: 6000).requiredMinutesPerDay, 0);
  });
  test('future months keep all workdays and closed months have no capacity',
      () {
    final future = MonthlyBillingPlan(
        month: DateTime(2027, 1),
        now: DateTime(2026, 12, 15),
        goalMinutes: 5400,
        billedMinutes: 0,
        availableDaysOverride: 14);
    expect(future.remainingDays, 14);
    expect(future.requiredMinutesPerDay, 386);
    final past = MonthlyBillingPlan(
        month: DateTime(2026, 11),
        now: DateTime(2026, 12, 15),
        goalMinutes: 5400,
        billedMinutes: 0,
        availableDaysOverride: 31);
    expect(past.remainingDays, 0);
    expect(past.requiredMinutesPerDay, isNull);
  });
  test('the last calendar day has no capacity even with a manual override', () {
    final last = MonthlyBillingPlan(
        month: DateTime(2026, 12),
        now: DateTime(2026, 12, 31),
        goalMinutes: 5400,
        billedMinutes: 0,
        availableDaysOverride: 31);
    expect(last.remainingDays, 0);
    expect(last.requiredMinutesPerDay, isNull);
  });
}
