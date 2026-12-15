int businessDaysBetween(DateTime first, DateTime last) {
  var count = 0;
  var day = DateTime.utc(first.year, first.month, first.day);
  final end = DateTime.utc(last.year, last.month, last.day);
  while (!day.isAfter(end)) {
    if (day.weekday <= DateTime.friday) count++;
    day = day.add(const Duration(days: 1));
  }
  return count;
}
