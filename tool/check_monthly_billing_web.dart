import '../lib/domain/models/monthly_billing_plan.dart';

// Compile this check with dart compile js and run it in Node to cover the
// browser's numeric semantics, which differ from native Dart bit shifts.
void main() {
  final plan = MonthlyBillingPlan(
      month: DateTime(2026, 12),
      now: DateTime(2026, 12, 15),
      goalMinutes: 5400,
      billedMinutes: 4290);
  if (plan.remainingMinutes != 1110 ||
      plan.availableDays != 12 ||
      plan.requiredMinutesPerDay != 93) {
    throw StateError('Incorrect browser billing forecast: '
        '${plan.remainingMinutes}, ${plan.availableDays}, '
        '${plan.requiredMinutesPerDay}');
  }
  print('WEB_BILLING_OK: 18:30 remaining / 12 days = 01:33 per day');
}
