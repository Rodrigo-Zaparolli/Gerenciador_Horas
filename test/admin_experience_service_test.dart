// ignore_for_file: depend_on_referenced_packages
import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/firebase_core_platform_interface.dart';
import 'package:cloud_firestore_platform_interface/cloud_firestore_platform_interface.dart';
import 'package:gerenciador_horas/features/admin/models/admin_experience.dart';
import 'package:gerenciador_horas/features/admin/services/experience_store.dart';
import 'package:gerenciador_horas/features/admin/services/feedback_service.dart';
import 'package:gerenciador_horas/features/admin/services/rating_session_service.dart';
import 'support/redesign_firebase.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late String? uid;
  late ExperienceStore store;
  setUp(() async {
    FirebasePlatform.instance = VisualCore();
    await Firebase.initializeApp();
    FirebaseFirestorePlatform.instance = VisualFirestore();
    uid = 'consultor';
    store = ExperienceStore(currentUid: () => uid);
  });
  test('Account switch invalidates the captured identity', () {
    final previous = store.identity();
    uid = 'other';
    expect(() => store.check(previous), throwsStateError);
    uid = null;
    expect(store.identity, throwsStateError);
  });
  test('Consultants cannot query administrative ratings or feedbacks', () {
    expect(() => RatingSessionService(store).ratings(), throwsStateError);
    expect(() => FeedbackService(store).feedbacks(), throwsStateError);
    expect(() => FeedbackService(store).history('item'), throwsStateError);
  });
  test('Rating service rejects another author before persistence', () async {
    final rating = SystemRating(
        uid: 'other',
        scores: {for (final key in ratingDimensions) key: 5},
        version: 'test');
    await expectLater(
        RatingSessionService(store).saveRating(rating), throwsStateError);
  });
  test('Feedback submit rejects pre-approved or foreign submissions', () async {
    for (final data in [('consultor', 'approved'), ('other', 'received')]) {
      final feedback = SystemFeedback(
          id: 'item',
          uid: data.$1,
          category: 'bug',
          title: 'Test',
          description: 'Test',
          module: 'hours',
          version: 'test',
          status: data.$2);
      await expectLater(
          FeedbackService(store).submit(feedback), throwsArgumentError);
    }
  });
  test('Session persistence rejects invalid IDs and heartbeat sizes', () async {
    final service = RatingSessionService(store);
    await expectLater(
        service.heartbeat('../other', activeDelta: 1, expectedRevision: 1),
        throwsArgumentError);
    await expectLater(
        service.heartbeat('session', activeDelta: 121, expectedRevision: 1),
        throwsArgumentError);
    await expectLater(service.startSession(''), throwsArgumentError);
  });
}
