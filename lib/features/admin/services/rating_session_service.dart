import 'package:cloud_firestore/cloud_firestore.dart';
import '../account_policy.dart';
import '../models/admin_experience.dart';
import 'experience_store.dart';

class RatingSessionService {
  RatingSessionService(this.store);
  final ExperienceStore store;

  /// Expected revision prevents one tab overwriting another user's revision.
  /// The new current value and immutable history are committed atomically.
  Future<void> saveRating(SystemRating rating) async {
    final uid = store.identity();
    if (rating.uid != uid) {
      throw StateError('Avaliação de outra conta.');
    }
    final ref = store.db.collection('system_ratings').doc(uid);
    final history = ref.collection('history').doc();
    await store.db.runTransaction((tx) async {
      store.check(uid);
      final previous = (await tx.get(ref)).data();
      store.check(uid);
      if ((previous?['revision'] ?? 0) != rating.revision) {
        throw StateError('A avaliação mudou. Recarregue antes de salvar.');
      }
      final next = {
        ...rating.content,
        'revision': rating.revision + 1,
        'historyId': history.id,
        'updatedAt': FieldValue.serverTimestamp()
      };
      tx.set(ref, next);
      tx.set(history, next);
      tx.set(
          store.notification(adminOwnerUid, history.id),
          store.notificationData(
              'rating', uid, rating.revision + 1, 'Nova avaliação do sistema'));
    });
    store.check(uid);
  }

  Future<SystemRating?> ownRating() async {
    final uid = store.identity();
    final data = (await store.db
            .collection('system_ratings')
            .doc(uid)
            .get(const GetOptions(source: Source.server)))
        .data();
    store.check(uid);
    return data == null ? null : SystemRating.fromMap(data);
  }

  Future<ExperiencePage<SystemRating>> ratings(
      {DocumentSnapshot<Map<String, dynamic>>? after}) {
    store.administrator();
    return store.page(
        store.db
            .collection('system_ratings')
            .orderBy('updatedAt', descending: true),
        (_, d) => SystemRating.fromMap(d),
        after: after);
  }

  Future<ExperiencePage<SystemRating>> ratingHistory(String uid,
      {DocumentSnapshot<Map<String, dynamic>>? after}) {
    validateExperienceId(uid);
    if (store.identity() != uid) {
      store.administrator();
    }
    return store.page(
        store.db
            .collection('system_ratings')
            .doc(uid)
            .collection('history')
            .orderBy('updatedAt', descending: true),
        (_, d) => SystemRating.fromMap(d),
        after: after);
  }

  Future<String> startSession(String version) async {
    validateExperienceText(version, 64, required: true);
    final uid = store.identity();
    final ref = store.db
        .collection('usage_profiles')
        .doc(uid)
        .collection('sessions')
        .doc();
    // Transactions fail offline instead of queuing new empty sessions for
    // every retry until the browser reconnects.
    await store.db.runTransaction((tx) async {
      store.check(uid);
      final existing = await tx.get(ref);
      store.check(uid);
      if (existing.exists) {
        throw StateError('Identificador de sessão já usado.');
      }
      tx.set(ref, {
        'uid': uid,
        'version': version,
        'startedAt': FieldValue.serverTimestamp(),
        'lastAt': FieldValue.serverTimestamp(),
        'activeSeconds': 0,
        'revision': 1,
        'closed': false,
        'source': 'app'
      });
    }, timeout: const Duration(seconds: 10), maxAttempts: 1);
    store.check(uid);
    return ref.id;
  }

  /// Infrastructure only: no timer or automatic heartbeat is started here.
  /// Activity must be measured by the lifecycle-aware monitor in stage 3.
  Future<void> heartbeat(String id,
      {required int activeDelta,
      required int expectedRevision,
      bool close = false}) async {
    validateExperienceId(id);
    if (activeDelta < 0 || activeDelta > 120) {
      throw ArgumentError('Intervalo ativo deve estar entre 0 e 120 segundos.');
    }
    final uid = store.identity();
    final ref = store.db
        .collection('usage_profiles')
        .doc(uid)
        .collection('sessions')
        .doc(id);
    await store.db.runTransaction((tx) async {
      store.check(uid);
      final current = (await tx.get(ref)).data();
      store.check(uid);
      if (current == null ||
          current['closed'] == true ||
          current['revision'] != expectedRevision) {
        throw StateError('Sessão encerrada ou desatualizada.');
      }
      tx.update(ref, {
        'lastAt': FieldValue.serverTimestamp(),
        'activeSeconds': (current['activeSeconds'] as int) + activeDelta,
        'revision': expectedRevision + 1,
        'closed': close
      });
    });
    store.check(uid);
  }

  Future<ExperiencePage<UsageSession>> sessions(String uid,
      {DocumentSnapshot<Map<String, dynamic>>? after}) {
    validateExperienceId(uid);
    if (store.identity() != uid) {
      store.administrator();
    }
    return store.page(
        store.db
            .collection('usage_profiles')
            .doc(uid)
            .collection('sessions')
            .orderBy('startedAt', descending: true),
        UsageSession.fromMap,
        after: after);
  }
}
