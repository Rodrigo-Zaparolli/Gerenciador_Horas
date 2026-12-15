import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/features/admin/models/admin_experience.dart';

void main() {
  Map<String, int> scores() => {for (final key in ratingDimensions) key: 4};
  test('Rating requires every dimension and preserves immutable scores', () {
    final source = scores();
    final rating = SystemRating(uid: 'user', scores: source, version: 'v2');
    source['overall'] = 1;
    expect(rating.scores['overall'], 4);
    expect(() => rating.scores['overall'] = 2, throwsUnsupportedError);
    expect(
        () => SystemRating(uid: 'user', scores: {'overall': 5}, version: 'v2'),
        throwsArgumentError);
  });
  test('Unrated cannot be represented as zero stars', () {
    for (final invalid in [0, -1, 6]) {
      expect(
          () => SystemRating(
              uid: 'user',
              scores: {...scores(), 'trust': invalid},
              version: 'v2'),
          throwsArgumentError);
    }
  });
  test('Rating preserves current revision and roundtrips content', () {
    final rating = SystemRating(
        uid: 'user',
        scores: scores(),
        version: 'v2',
        revision: 2,
        comment: ' Bom ');
    final restored = SystemRating.fromMap({
      ...rating.content,
      'revision': 2,
      'updatedAt': DateTime.utc(2026, 12, 2)
    });
    expect(restored.comment, 'Bom');
    expect(restored.revision, 2);
    expect(restored.updatedAt, DateTime.utc(2026, 12, 2));
  });
  SystemFeedback feedback(
          {String status = 'received', String title = 'Teste'}) =>
      SystemFeedback(
          id: 'item',
          uid: 'user',
          category: 'bug',
          title: title,
          description: 'Descrição',
          module: 'hours',
          version: 'v2',
          status: status);
  test('Feedback validates statuses and required text', () {
    expect(() => feedback(status: 'unknown'), throwsArgumentError);
    expect(() => feedback(title: ' '), throwsArgumentError);
    for (final status in feedbackStatuses) {
      expect(feedback(status: status).status, status);
    }
  });
  test('Feedback roundtrips without exposing internal notes', () {
    final original = feedback();
    final restored = SystemFeedback.fromMap(original.id, original.content);
    expect(restored.content, original.content);
    expect(restored.content.containsKey('notes'), false);
    expect(restored.content.containsKey('relatedIds'), false);
  });
  test('Identifiers cannot escape their document path', () {
    for (final invalid in ['', '../users', 'a/b']) {
      expect(() => validateExperienceId(invalid), throwsArgumentError);
    }
  });
  test('Session active time is distinct from working hours', () {
    final session = UsageSession.fromMap('session', {
      'uid': 'user',
      'version': 'v2',
      'startedAt': DateTime.utc(2026),
      'lastAt': DateTime.utc(2026, 1, 1, 0, 1),
      'activeSeconds': 30,
      'revision': 2,
      'closed': true
    });
    expect(session.activeSeconds, 30);
    expect(session.closed, true);
  });
}
