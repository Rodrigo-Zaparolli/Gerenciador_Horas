import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/admin_experience.dart';
import '../services/experience_store.dart';

/// Daily reporting buckets use UTC, not the user's work-log dates. Callers must
/// label the reporting zone explicitly instead of shifting midnight to local.
class UsageDay {
  const UsageDay(this.dayUtc, this.activeSeconds);
  final DateTime dayUtc;
  final int activeSeconds;
  factory UsageDay.fromMap(String id, Map<String, dynamic> data) {
    final day = experienceDate(data['dayStart']);
    final seconds = data['activeSeconds'];
    if (day == null || seconds is! int || seconds < 0) {
      throw const FormatException('Resumo de utilização inválido.');
    }
    return UsageDay(day, seconds);
  }
}

class UsageSummaryService {
  UsageSummaryService(this.store);
  final ExperienceStore store;
  Future<ExperiencePage<UsageDay>> days(String uid, DateTime from, DateTime to,
      {DocumentSnapshot<Map<String, dynamic>>? after}) {
    validateExperienceId(uid);
    if (store.identity() != uid) {
      store.administrator();
    }
    final start = from.toUtc(), end = to.toUtc();
    if (!end.isAfter(start) ||
        end.difference(start) > const Duration(days: 90)) {
      throw ArgumentError('Consulte um intervalo de até 90 dias por página.');
    }
    return store.page(
        store.db
            .collection('usage_profiles')
            .doc(uid)
            .collection('daily_usage')
            .where('dayStart',
                isGreaterThanOrEqualTo: Timestamp.fromDate(start))
            .where('dayStart', isLessThan: Timestamp.fromDate(end))
            .orderBy('dayStart', descending: true),
        UsageDay.fromMap,
        after: after,
        limit: 90);
  }
}
