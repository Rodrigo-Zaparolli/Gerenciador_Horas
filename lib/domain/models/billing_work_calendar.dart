enum BillingLeaveKind { individual, collective }

DateTime billingDate(DateTime date) =>
    DateTime.utc(date.year, date.month, date.day);

class BillingLeavePeriod {
  const BillingLeavePeriod(this.start, this.end,
      {this.kind = BillingLeaveKind.individual});
  final DateTime start, end;
  final BillingLeaveKind kind;
  bool contains(DateTime date) =>
      !billingDate(date).isBefore(billingDate(start)) &&
      !billingDate(date).isAfter(billingDate(end));
  Map<String, dynamic> toJson() => {
        'start': billingDate(start).toIso8601String(),
        'end': billingDate(end).toIso8601String(),
        'kind': kind.name,
      };
}

class BillingWorkCalendar {
  const BillingWorkCalendar({this.leaves = const [], this.holidays = const []});
  final List<BillingLeavePeriod> leaves;
  final List<DateTime> holidays;

  int workdays(DateTime month, {DateTime? through}) {
    final first = DateTime.utc(month.year, month.month);
    final monthEnd = DateTime.utc(month.year, month.month + 1, 0);
    final last = through != null && billingDate(through).isBefore(monthEnd)
        ? billingDate(through)
        : monthEnd;
    var count = 0;
    for (var date = first;
        !date.isAfter(last);
        date = date.add(const Duration(days: 1))) {
      if (date.weekday > DateTime.friday ||
          holidays.any((day) => billingDate(day) == date) ||
          leaves.any((leave) => leave.contains(date))) {
        continue;
      }
      count++;
    }
    return count;
  }

  Map<String, dynamic> toJson() => {
        'leaves': leaves.map((leave) => leave.toJson()).toList(),
        'holidays': holidays
            .map((date) => billingDate(date).toIso8601String())
            .toList(),
      };

  factory BillingWorkCalendar.fromJson(Map<String, dynamic>? json) {
    final leaves = <BillingLeavePeriod>[];
    final holidays = <DateTime>[];
    if (json?['leaves'] is List) {
      for (final item in json!['leaves'] as List) {
        if (item is! Map) continue;
        final start = DateTime.tryParse('${item['start']}');
        final end = DateTime.tryParse('${item['end']}');
        if (start == null ||
            end == null ||
            billingDate(end).isBefore(billingDate(start))) {
          continue;
        }
        leaves.add(BillingLeavePeriod(start, end,
            kind: item['kind'] == 'collective'
                ? BillingLeaveKind.collective
                : BillingLeaveKind.individual));
      }
    }
    if (json?['holidays'] is List) {
      for (final item in json!['holidays'] as List) {
        final date = DateTime.tryParse('$item');
        if (date != null) holidays.add(date);
      }
    }
    return BillingWorkCalendar(leaves: leaves, holidays: holidays);
  }
}
