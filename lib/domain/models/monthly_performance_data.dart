import 'dashboard_models.dart';
import 'work_duration.dart';

class MonthlyPerformanceData {
  MonthlyPerformanceData(DateTime month, Iterable<TimeLog> logs) {
    charged = List.filled(DateTime(month.year, month.month + 1, 0).day, 0);
    other = List.filled(charged.length, 0);
    for (final log in logs) {
      if (log.date.year != month.year || log.date.month != month.month) {
        continue;
      }
      final kind = (log.typeHs ?? '')
          .toLowerCase()
          .replaceAll('ã', 'a')
          .replaceAll('á', 'a')
          .replaceAll('é', 'e')
          .replaceAll('í', 'i')
          .replaceAll('ó', 'o')
          .replaceAll('ú', 'u')
          .replaceAll('ç', 'c')
          .replaceAll(RegExp(r'[^a-z0-9]'), '');
      final bucket =
          kind.contains('cobradas') && !kind.contains('nao') ? charged : other;
      bucket[log.date.day - 1] += WorkDuration.minutes(log);
    }
  }
  late final List<int> charged, other;
  int get billed => charged.fold(0, (sum, value) => sum + value);
  int get worked => billed + other.fold(0, (sum, value) => sum + value);
  int get activeDays =>
      List.generate(charged.length, (i) => charged[i] + other[i])
          .where((v) => v > 0)
          .length;
  int get dailyAverage => activeDays == 0 ? 0 : (worked / activeDays).round();
  // Use the same worked days as the existing daily average for comparison.
  int get billedDailyAverage =>
      activeDays == 0 ? 0 : (billed / activeDays).round();
}
