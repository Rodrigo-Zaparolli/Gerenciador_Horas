import '../lib/domain/models/monthly_billing_plan.dart';
import '../lib/domain/models/billing_work_calendar.dart';

// Compile this check with dart compile js and run it in Node to cover the
// browser's numeric semantics, which differ from native Dart bit shifts.
void main() {
  final plan = MonthlyBillingPlan(
      month: DateTime(2026, 12),
      now: DateTime(2026, 12, 15),
      goalMinutes: 5400,
      billedMinutes: 4290,
      availableDaysOverride: 14);
  if (plan.remainingMinutes != 1110 ||
      plan.availableDays != 14 ||
      plan.remainingDays != 3 ||
      plan.requiredMinutesPerDay != 370) {
    throw StateError('Incorrect browser billing forecast: '
        '${plan.remainingMinutes}, ${plan.availableDays}, '
        '${plan.requiredMinutesPerDay}');
  }
  print(
      'WEB_BILLING_OK: 18:30 remaining / 3 remaining workdays = 06:10 per day');
  final vacationPlan = MonthlyBillingPlan(
      month: DateTime(2026, 12),
      now: DateTime(2026, 12, 15),
      goalMinutes: 5400,
      billedMinutes: 4290,
      calendar: BillingWorkCalendar(leaves: [
        BillingLeavePeriod(DateTime(2026, 12, 19), DateTime(2027, 1, 4),
            kind: BillingLeaveKind.collective)
      ]));
  if (vacationPlan.availableDays != 14 ||
      vacationPlan.remainingDays != 3 ||
      vacationPlan.requiredMinutesPerDay != 370) {
    throw StateError('Incorrect vacation-adjusted daily goal');
  }
  print(
      'WEB_VACATION_OK: work through December 18; three future workdays require 06:10 per day');
}
