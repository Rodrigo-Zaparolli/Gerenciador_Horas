import 'billing_work_calendar.dart';
import 'dart:math' as math;

/// Remaining billing pace after today; never modifies recorded hours.
class MonthlyBillingPlan {
  MonthlyBillingPlan(
      {required this.month,
      required this.now,
      required this.goalMinutes,
      required this.billedMinutes,
      this.availableDaysOverride,
      this.dailyCapacityMinutes = 500,
      this.calendar = const BillingWorkCalendar()});
  final DateTime month, now;
  final int goalMinutes, billedMinutes, dailyCapacityMinutes;
  final int? availableDaysOverride;
  final BillingWorkCalendar calendar;
  DateTime get lastDay => DateTime(month.year, month.month + 1, 0);
  bool get closed => DateTime.utc(lastDay.year, lastDay.month, lastDay.day)
      .isBefore(DateTime.utc(now.year, now.month, now.day));
  // Do not use a bit-shift upper bound: JavaScript's 32-bit shifts can turn
  // that bound into zero and incorrectly report that the goal was reached.
  int get remainingMinutes => math.max(0, goalMinutes - billedMinutes);
  int get businessDays {
    return calendar.workdays(month);
  }

  int get availableDays => (availableDaysOverride ?? businessDays).clamp(0, 31);
  int get remainingDays => !billingDate(now).isBefore(billingDate(lastDay))
      ? 0
      : math.max(0, availableDays - calendar.workdays(month, through: now));
  int? get requiredMinutesPerDay => remainingMinutes == 0
      ? 0
      : remainingDays == 0
          ? null
          : (remainingMinutes / remainingDays).ceil();
  bool get exceedsDailyCapacity =>
      dailyCapacityMinutes > 0 &&
      (requiredMinutesPerDay ?? 0) > dailyCapacityMinutes;
}
