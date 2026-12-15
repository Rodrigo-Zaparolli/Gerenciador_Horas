import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/experience_store.dart';
import '../services/rating_session_service.dart';
import 'usage_sink.dart';

/// A server-validated lease deduplicates usage across tabs AND computers.
/// Daily totals remain client telemetry and are stored in UTC day buckets.
class FirestoreUsageSink implements UsageSink {
  FirestoreUsageSink(this.store, this.uid, this.version);
  final ExperienceStore store;
  final String uid, version;
  @override
  Future<String> open() {
    store.check(uid);
    return RatingSessionService(store)
        .startSession(version)
        .timeout(const Duration(seconds: 10));
  }

  @override
  Future<UsagePulse> pulse(String session, int revision, int activeSeconds,
      {required bool release, required bool close}) async {
    store.check(uid);
    final profile = store.db.collection('usage_profiles').doc(uid);
    final sessionRef = profile.collection('sessions').doc(session);
    final leaseRef = profile.collection('monitor').doc('active');
    // Device clock is only a hint. Rules enforce the server's actual UTC day
    // and lease expiry. A bad device clock can undercount, never bypass rules.
    final now = DateTime.now().toUtc();
    final day = DateTime.utc(now.year, now.month, now.day);
    final dailyRef =
        profile.collection('daily_usage').doc('d${day.millisecondsSinceEpoch}');
    return store.db.runTransaction((tx) async {
      store.check(uid);
      final data = (await tx.get(sessionRef)).data();
      final lease = (await tx.get(leaseRef)).data();
      store.check(uid);
      if (data == null || data['closed'] == true) {
        throw StateError('Sessão de utilização encerrada.');
      }
      final currentRevision = data['revision'] as int;
      final wasOwner =
          lease?['sessionId'] == session && lease?['released'] == false;
      if (currentRevision != revision) {
        // An earlier request may have committed despite a network timeout.
        // Synchronize revision, never replay the uncertain delta.
        return UsagePulse(currentRevision, false);
      }
      final lastLeaseAt = (lease?['lastAt'] as Timestamp?)?.toDate().toUtc();
      final available = lease == null ||
          lease['released'] == true ||
          wasOwner ||
          (lastLeaseAt != null &&
              now.difference(lastLeaseAt) > const Duration(seconds: 100));
      if (!available && !close) return UsagePulse(revision, false);
      final delta = wasOwner && available ? activeSeconds.clamp(0, 120) : 0;
      final daily = delta > 0 ? (await tx.get(dailyRef)).data() : null;
      store.check(uid);
      tx.update(sessionRef, {
        'activeSeconds': (data['activeSeconds'] as int) + delta,
        'lastAt': FieldValue.serverTimestamp(),
        'revision': revision + 1,
        'closed': close
      });
      if (available) {
        tx.set(leaseRef, {
          'sessionId': session,
          'lastAt': FieldValue.serverTimestamp(),
          'released': release || close,
          'revision': (lease?['revision'] as int? ?? 0) + 1
        });
      }
      if (delta > 0) {
        tx.set(dailyRef, {
          'dayStart': Timestamp.fromDate(day),
          'activeSeconds': (daily?['activeSeconds'] as int? ?? 0) + delta,
          'revision': (daily?['revision'] as int? ?? 0) + 1,
          'sessionId': session,
          'sessionRevision': revision + 1,
          'updatedAt': FieldValue.serverTimestamp()
        });
      }
      return UsagePulse(revision + 1, available && !release && !close);
    },
        timeout: const Duration(seconds: 10),
        maxAttempts: 1).timeout(const Duration(seconds: 15));
  }
}
