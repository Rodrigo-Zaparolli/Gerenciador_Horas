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
      availableDaysOverride: 12);
  if (plan.remainingMinutes != 1110 ||
      plan.availableDays != 12 ||
      plan.requiredMinutesPerDay != 450) {
    throw StateError('Incorrect browser billing forecast: '
        '${plan.remainingMinutes}, ${plan.availableDays}, '
        '${plan.requiredMinutesPerDay}');
  }
  print('WEB_BILLING_OK: monthly goal 90:00 / 12 workdays = 07:30 per day');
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
      vacationPlan.requiredMinutesPerDay != 386) {
    throw StateError('Incorrect vacation-adjusted daily goal');
  }
  print(
      'WEB_VACATION_OK: work through December 18; 90:00 / 14 workdays = 06:26 per day');
}
