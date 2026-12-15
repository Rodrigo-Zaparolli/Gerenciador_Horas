import 'package:cloud_firestore/cloud_firestore.dart';

/// Shared contracts for the administrative experience. No business data is
/// copied into telemetry, ratings or feedback records.
const ratingDimensions = <String>[
  'overall',
  'ease',
  'design',
  'performance',
  'features',
  'stability',
  'trust',
];
const feedbackCategories = <String>[
  'suggestion',
  'feature',
  'bug',
  'difficulty',
  'visual',
  'performance',
  'criticism',
  'praise',
];
const feedbackStatuses = <String>[
  'received',
  'reviewing',
  'approved',
  'planned',
  'developing',
  'testing',
  'implemented',
  'rejected',
];
const feedbackPriorities = <String>['low', 'medium', 'high', 'critical'];

DateTime? experienceDate(dynamic value) => value is Timestamp
    ? value.toDate().toUtc()
    : value is DateTime
        ? value.toUtc()
        : null;

void validateExperienceId(String value) {
  if (!RegExp(r'^[a-zA-Z0-9_-]{1,128}$').hasMatch(value)) {
    throw ArgumentError('Identificador inválido.');
  }
}

void validateExperienceText(String value, int max, {bool required = false}) {
  if (value.length > max || (required && value.trim().isEmpty)) {
    throw ArgumentError(
        'Texto obrigatório ausente ou limite de $max excedido.');
  }
}

class SystemRating {
  SystemRating(
      {required this.uid,
      required Map<String, int> scores,
      this.comment = '',
      required this.version,
      this.revision = 0,
      this.updatedAt})
      : scores = Map.unmodifiable(scores) {
    validateExperienceId(uid);
    if (scores.length != ratingDimensions.length ||
        !ratingDimensions.every(scores.containsKey) ||
        scores.values.any((v) => v < 1 || v > 5)) {
      throw ArgumentError('Avalie as sete categorias de 1 a 5.');
    }
    validateExperienceText(comment, 4000);
    validateExperienceText(version, 64, required: true);
    if (revision < 0) throw ArgumentError('Revisão inválida.');
  }
  final String uid, comment, version;
  final Map<String, int> scores;
  final int revision;
  final DateTime? updatedAt;
  Map<String, dynamic> get content => {
        'uid': uid,
        'scores': scores,
        'comment': comment.trim(),
        'version': version,
      };
  factory SystemRating.fromMap(Map<String, dynamic> data) => SystemRating(
        uid: data['uid'] as String,
        scores: Map<String, int>.from(data['scores'] as Map),
        comment: data['comment'] as String,
        version: data['version'] as String,
        revision: data['revision'] as int,
        updatedAt: experienceDate(data['updatedAt']),
      );
}

class SystemFeedback {
  SystemFeedback(
      {required this.id,
      required this.uid,
      required this.category,
      required this.title,
      required this.description,
      required this.module,
      required this.version,
      this.impact = '',
      this.status = 'received',
      this.priority = 'medium',
      this.revision = 1,
      this.implementedVersion = '',
      this.createdAt,
      this.updatedAt}) {
    validateExperienceId(id);
    validateExperienceId(uid);
    if (!feedbackCategories.contains(category) ||
        !feedbackStatuses.contains(status) ||
        !feedbackPriorities.contains(priority) ||
        revision < 1) {
      throw ArgumentError('Categoria, status, prioridade ou revisão inválida.');
    }
    validateExperienceText(title, 160, required: true);
    validateExperienceText(description, 8000, required: true);
    validateExperienceText(impact, 1000);
    validateExperienceText(module, 32, required: true);
    validateExperienceText(version, 64, required: true);
    validateExperienceText(implementedVersion, 64);
  }
  final String id, uid, category, title, description, module, version, impact;
  final String status, priority, implementedVersion;
  final int revision;
  final DateTime? createdAt, updatedAt;
  Map<String, dynamic> get content => {
        'uid': uid,
        'category': category,
        'title': title.trim(),
        'description': description.trim(),
        'module': module,
        'version': version,
        'impact': impact.trim(),
        'status': status,
        'priority': priority,
        'revision': revision,
        'implementedVersion': implementedVersion,
      };
  factory SystemFeedback.fromMap(String id, Map<String, dynamic> d) =>
      SystemFeedback(
          id: id,
          uid: d['uid'] as String,
          category: d['category'] as String,
          title: d['title'] as String,
          description: d['description'] as String,
          module: d['module'] as String,
          version: d['version'] as String,
          impact: d['impact'] as String,
          status: d['status'] as String,
          priority: d['priority'] as String,
          revision: d['revision'] as int,
          implementedVersion: d['implementedVersion'] as String,
          createdAt: experienceDate(d['createdAt']),
          updatedAt: experienceDate(d['updatedAt']));
}

class UsageSession {
  const UsageSession(
      {required this.id,
      required this.uid,
      required this.version,
      required this.startedAt,
      required this.lastAt,
      required this.activeSeconds,
      required this.revision,
      required this.closed});
  final String id, uid, version;
  final DateTime startedAt, lastAt;
  final int activeSeconds, revision;
  final bool closed;
  factory UsageSession.fromMap(String id, Map<String, dynamic> d) =>
      UsageSession(
          id: id,
          uid: d['uid'] as String,
          version: d['version'] as String,
          startedAt: experienceDate(d['startedAt'])!,
          lastAt: experienceDate(d['lastAt'])!,
          activeSeconds: d['activeSeconds'] as int,
          revision: d['revision'] as int,
          closed: d['closed'] as bool);
}

class ExperienceNotification {
  const ExperienceNotification(
      {required this.id,
      required this.kind,
      required this.referenceId,
      required this.title,
      required this.read,
      this.createdAt});
  final String id, kind, referenceId, title;
  final bool read;
  final DateTime? createdAt;
  factory ExperienceNotification.fromMap(String id, Map<String, dynamic> d) =>
      ExperienceNotification(
          id: id,
          kind: d['kind'] as String,
          referenceId: d['referenceId'] as String,
          title: d['title'] as String,
          read: d['read'] as bool,
          createdAt: experienceDate(d['createdAt']));
}

/// A snapshot cursor avoids ambiguous pagination when timestamps are equal.
class ExperiencePage<T> {
  const ExperiencePage(this.items, this.next);
  final List<T> items;
  final DocumentSnapshot<Map<String, dynamic>>? next;
}
