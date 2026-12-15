import 'package:cloud_firestore/cloud_firestore.dart';
import '../account_policy.dart';
import '../models/admin_experience.dart';
import 'experience_store.dart';

class FeedbackService {
  Future<Map<String, dynamic>> management(String id) async {
    final actor = store.administrator();
    validateExperienceId(id);
    final snapshot = await collection
        .doc(id)
        .collection('private')
        .doc('management')
        .get(const GetOptions(source: Source.server));
    store.check(actor);
    return snapshot.data() ?? <String, dynamic>{};
  }

  FeedbackService(this.store);
  final ExperienceStore store;
  CollectionReference<Map<String, dynamic>> get collection =>
      store.db.collection('system_feedbacks');
  String newId() => collection.doc().id;

  /// Caller retains this ID if retrying after an uncertain network result.
  /// A repeated identical submission returns without creating a second item.
  Future<void> submit(SystemFeedback feedback) async {
    final uid = store.identity();
    if (feedback.uid != uid ||
        feedback.status != 'received' ||
        feedback.priority != 'medium' ||
        feedback.revision != 1 ||
        feedback.implementedVersion.isNotEmpty ||
        !{...adminModuleLabels.keys, 'system'}.contains(feedback.module)) {
      throw ArgumentError('Feedback inicial inválido.');
    }
    final ref = collection.doc(feedback.id);
    final history = ref.collection('history').doc();
    await store.db.runTransaction((tx) async {
      store.check(uid);
      final previous = (await tx.get(ref)).data();
      store.check(uid);
      if (previous != null) {
        if (feedback.content.entries.every((e) => previous[e.key] == e.value)) {
          return;
        }
        throw StateError(
            'Este identificador já foi utilizado. Recarregue o feedback.');
      }
      final next = {
        ...feedback.content,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'historyId': history.id
      };
      tx.set(ref, next);
      tx.set(history, {...next, 'actor': uid});
      tx.set(
          store.notification(adminOwnerUid, history.id),
          store.notificationData(
              'feedback', ref.id, 1, 'Novo feedback recebido'));
    });
    store.check(uid);
  }

  Future<ExperiencePage<SystemFeedback>> ownFeedbacks(
          {DocumentSnapshot<Map<String, dynamic>>? after}) =>
      store.page(
          collection
              .where('uid', isEqualTo: store.identity())
              .orderBy('createdAt', descending: true),
          SystemFeedback.fromMap,
          after: after);

  Future<ExperiencePage<SystemFeedback>> feedbacks(
      {String? status, DocumentSnapshot<Map<String, dynamic>>? after}) {
    store.administrator();
    Query<Map<String, dynamic>> query = collection;
    if (status != null) {
      if (!feedbackStatuses.contains(status)) {
        throw ArgumentError('Status inválido.');
      }
      query = query.where('status', isEqualTo: status);
    }
    return store.page(
        query.orderBy('createdAt', descending: true), SystemFeedback.fromMap,
        after: after);
  }

  Future<void> update(SystemFeedback feedback,
      {String? internalNotes, List<String>? relatedIds}) async {
    final actor = store.administrator();
    if (internalNotes != null) {
      validateExperienceText(internalNotes, 8000);
    }
    if (relatedIds != null) {
      if (relatedIds.length > 20 ||
          relatedIds.toSet().length != relatedIds.length ||
          relatedIds.contains(feedback.id)) {
        throw ArgumentError('Vínculos inválidos.');
      }
      for (final id in relatedIds) {
        validateExperienceId(id);
      }
    }
    final ref = collection.doc(feedback.id);
    final history = ref.collection('history').doc();
    await store.db.runTransaction((tx) async {
      store.check(actor);
      final current = (await tx.get(ref)).data();
      store.check(actor);
      if (current == null || current['revision'] != feedback.revision) {
        throw StateError('O feedback mudou. Recarregue antes de salvar.');
      }
      final next = {
        ...current,
        'category': feedback.category,
        'status': feedback.status,
        'priority': feedback.priority,
        'implementedVersion': feedback.implementedVersion,
        'revision': feedback.revision + 1,
        'historyId': history.id,
        'updatedAt': FieldValue.serverTimestamp()
      };
      tx.set(ref, next);
      tx.set(history, {...next, 'actor': actor});
      if (internalNotes != null || relatedIds != null) {
        final private = ref.collection('private').doc('management');
        final change = {
          if (internalNotes != null) 'notes': internalNotes,
          if (relatedIds != null) 'relatedIds': relatedIds,
          'updatedAt': FieldValue.serverTimestamp(),
          'actor': actor
        };
        tx.set(private, change, SetOptions(merge: true));
        // Internal history is separate from messages visible to the user.
        tx.set(ref.collection('private_history').doc(history.id), change);
      }
      tx.set(
          store.notification(current['uid'] as String, history.id),
          store.notificationData('feedback_status', ref.id,
              feedback.revision + 1, 'Seu feedback foi atualizado'));
    });
    store.check(actor);
  }

  Future<void> reply(String id, String message,
      {required String messageId}) async {
    validateExperienceId(id);
    validateExperienceId(messageId);
    validateExperienceText(message, 8000, required: true);
    final actor = store.administrator();
    final ref = collection.doc(id);
    final target = ref.collection('messages').doc(messageId);
    await store.db.runTransaction((tx) async {
      store.check(actor);
      final parent = (await tx.get(ref)).data();
      final previous = (await tx.get(target)).data();
      store.check(actor);
      if (parent == null) {
        throw StateError('Feedback não encontrado.');
      }
      if (previous != null) {
        if (previous['body'] == message.trim()) {
          return;
        }
        throw StateError('A resposta já foi enviada.');
      }
      tx.set(target, {
        'actor': actor,
        'body': message.trim(),
        'createdAt': FieldValue.serverTimestamp()
      });
      tx.set(
          store.notification(parent['uid'] as String, messageId),
          store.notificationData(
              'feedback_reply',
              id,
              parent['revision'] as int,
              'Você recebeu uma resposta sobre seu feedback'));
    });
    store.check(actor);
  }

  Future<ExperiencePage<Map<String, dynamic>>> messages(String id,
      {DocumentSnapshot<Map<String, dynamic>>? after}) {
    validateExperienceId(id);
    return store.page(
        collection
            .doc(id)
            .collection('messages')
            .orderBy('createdAt', descending: true),
        (id, d) => {...d, 'id': id},
        after: after);
  }

  Future<ExperiencePage<Map<String, dynamic>>> history(String id,
      {DocumentSnapshot<Map<String, dynamic>>? after}) {
    store.administrator();
    validateExperienceId(id);
    return store.page(
        collection
            .doc(id)
            .collection('history')
            .orderBy('updatedAt', descending: true),
        (id, d) => {...d, 'id': id},
        after: after);
  }
}
