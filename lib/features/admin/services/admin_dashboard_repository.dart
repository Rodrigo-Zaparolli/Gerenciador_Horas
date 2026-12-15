import '../admin_service.dart';
import '../monitoring/usage_summary_service.dart';
import 'experience_store.dart';

class AdminUsageSnapshot {
  const AdminUsageSnapshot(
      this.events, this.secondsByDay, this.partial, this.failedUsers);
  final List<Map<String, dynamic>> events;
  final Map<DateTime, int> secondsByDay;
  final bool partial;
  final int failedUsers;
  int get seconds => secondsByDay.values.fold(0, (a, b) => a + b);
}

/// Bounded reads, four accounts at a time. Missing pages are disclosed instead
/// of treating truncated history as complete. No business documents are read.
class AdminDashboardRepository {
  AdminDashboardRepository({ExperienceStore? store})
      : store = store ?? ExperienceStore();
  final ExperienceStore store;
  Future<AdminUsageSnapshot> usage(
      AdminService service, List<Map<String, dynamic>> users, int days) async {
    final actor = store.administrator();
    final now = DateTime.now().toUtc();
    final end = DateTime.utc(now.year, now.month, now.day + 1);
    final start = end.subtract(Duration(days: days));
    final events = <Map<String, dynamic>>[];
    final buckets = <DateTime, int>{};
    var partial = false, failed = 0;
    for (var offset = 0; offset < users.length; offset += 4) {
      store.check(actor);
      await Future.wait(users.skip(offset).take(4).map((user) async {
        try {
          final uid = user['uid'] as String;
          final result = await service.activity(
              uid, start, end.subtract(const Duration(microseconds: 1)));
          final daily = await UsageSummaryService(store).days(uid, start, end);
          partial |= result['cursor'] != null || daily.next != null;
          for (final item in result['events'] as List) {
            events.add({
              ...Map<String, dynamic>.from(item as Map),
              'uid': uid,
              'userName': user['name'] ?? user['email'] ?? uid
            });
          }
          for (final day in daily.items) {
            buckets.update(day.dayUtc, (n) => n + day.activeSeconds,
                ifAbsent: () => day.activeSeconds);
          }
        } catch (_) {
          failed++;
        }
      }));
    }
    store.check(actor);
    events.sort((a, b) => '${b['at']}'.compareTo('${a['at']}'));
    return AdminUsageSnapshot(
        List.unmodifiable(events), Map.unmodifiable(buckets), partial, failed);
  }
}
