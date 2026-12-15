import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../account_policy.dart';
import '../models/admin_experience.dart';

/// Shared identity guard. Firestore rules remain the authorization boundary.
class ExperienceStore {
  ExperienceStore(
      {FirebaseFirestore? firestore, String? Function()? currentUid})
      : db = firestore ?? FirebaseFirestore.instance,
        currentUid =
            currentUid ?? (() => FirebaseAuth.instance.currentUser?.uid);
  final FirebaseFirestore db;
  final String? Function() currentUid;
  String identity() {
    final uid = currentUid();
    if (uid == null) {
      throw StateError('Entre novamente na sua conta.');
    }
    validateExperienceId(uid);
    return uid;
  }

  void check(String uid) {
    if (currentUid() != uid) {
      throw StateError('A conta mudou. Reabra a tela.');
    }
  }

  String administrator() {
    final uid = identity();
    if (uid != adminOwnerUid) {
      throw StateError('Acesso exclusivo do administrador.');
    }
    return uid;
  }

  Future<ExperiencePage<T>> page<T>(Query<Map<String, dynamic>> query,
      T Function(String, Map<String, dynamic>) decode,
      {DocumentSnapshot<Map<String, dynamic>>? after, int limit = 30}) async {
    final uid = identity();
    if (limit < 1 || limit > 100) {
      throw ArgumentError('Página entre 1 e 100 itens.');
    }
    if (after != null) {
      query = query.startAfterDocument(after);
    }
    final snapshot = await query
        .limit(limit + 1)
        .get(const GetOptions(source: Source.server));
    check(uid);
    return ExperiencePage(
        List.unmodifiable(
            snapshot.docs.take(limit).map((d) => decode(d.id, d.data()))),
        snapshot.docs.length > limit ? snapshot.docs[limit - 1] : null);
  }

  DocumentReference<Map<String, dynamic>> notification(String uid, String id) =>
      db
          .collection('experience_notifications')
          .doc(uid)
          .collection('items')
          .doc(id);

  Map<String, dynamic> notificationData(
          String kind, String referenceId, int revision, String title) =>
      {
        'kind': kind,
        'referenceId': referenceId,
        'revision': revision,
        'title': title,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      };

  Future<ExperiencePage<ExperienceNotification>> notifications(
          {DocumentSnapshot<Map<String, dynamic>>? after}) =>
      page(
          db
              .collection('experience_notifications')
              .doc(identity())
              .collection('items')
              .orderBy('createdAt', descending: true),
          ExperienceNotification.fromMap,
          after: after);

  Future<void> acknowledge(String id) async {
    validateExperienceId(id);
    final uid = identity();
    await notification(uid, id).update({'read': true});
    check(uid);
  }
}
