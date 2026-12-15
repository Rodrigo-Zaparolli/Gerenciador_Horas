import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/admin_experience.dart';
import '../services/experience_store.dart';
import '../services/rating_session_service.dart';
import 'rating_labels.dart';

class RatingFilter {
  const RatingFilter({this.since, this.stars, this.version = ''});
  final DateTime? since;
  final int? stars;
  final String version;
}

class RatingSummary {
  const RatingSummary(
      this.count, this.identifiedUsers, this.means, this.distribution);
  final int count, identifiedUsers;
  final Map<String, double?> means;
  final Map<int, int> distribution;
  double? get participation => identifiedUsers > 0 && count <= identifiedUsers
      ? 100 * count / identifiedUsers
      : null;
}

/// Only current ratings enter the aggregate. Immutable revisions are loaded
/// separately and on demand, so an updated answer never votes twice.
class RatingRepository {
  RatingRepository({ExperienceStore? store})
      : store = store ?? ExperienceStore();
  final ExperienceStore store;

  Query<Map<String, dynamic>> query(RatingFilter filter) {
    Query<Map<String, dynamic>> q = store.db.collection('system_ratings');
    if (filter.since != null) {
      q = q.where('updatedAt',
          isGreaterThanOrEqualTo: Timestamp.fromDate(filter.since!));
    }
    if (filter.stars != null) {
      q = q.where('scores.overall', isEqualTo: filter.stars);
    }
    if (filter.version.trim().isNotEmpty) {
      q = q.where('version', isEqualTo: filter.version.trim());
    }
    return q;
  }

  Future<RatingSummary> summary(RatingFilter filter) async {
    final uid = store.administrator();
    final q = query(filter).orderBy('updatedAt', descending: true);
    // Combined filters require the additive indexes supplied with this stage.
    // No full response documents or revision history are downloaded here.
    final results = await Future.wait([
      q.count().get().then((s) => s.count ?? 0),
      store.db
          .collection('usage_profiles')
          .count()
          .get()
          .then((s) => s.count ?? 0),
      for (final key in ratingLabels.keys)
        q
            .aggregate(average('scores.$key'))
            .get()
            .then((s) => s.getAverage('scores.$key')),
      for (var star = 1; star <= 5; star++)
        if (filter.stars == null || filter.stars == star)
          (filter.stars == null
                  ? q.where('scores.overall', isEqualTo: star)
                  : q)
              .count()
              .get()
              .then((s) => s.count ?? 0)
        else
          Future<int>.value(0),
    ]);
    store.check(uid);
    return RatingSummary(results[0] as int, results[1] as int, {
      for (var i = 0; i < ratingLabels.length; i++)
        ratingLabels.keys.elementAt(i): results[i + 2] as double?
    }, {
      for (var i = 0; i < 5; i++) i + 1: results[i + 9] as int
    });
  }

  Future<ExperiencePage<SystemRating>> list(RatingFilter filter,
      {DocumentSnapshot<Map<String, dynamic>>? after}) {
    store.administrator();
    return store.page(query(filter).orderBy('updatedAt', descending: true),
        (_, data) => SystemRating.fromMap(data),
        after: after);
  }

  Future<Map<String, String>> identities(Iterable<String> ids) async {
    final owner = store.administrator();
    final entries = await Future.wait(ids.toSet().map((uid) async {
      validateExperienceId(uid);
      final profile = await store.db
          .collection('usage_profiles')
          .doc(uid)
          .get(const GetOptions(source: Source.server));
      final data = profile.data();
      return MapEntry(uid,
          '${data?['name'] ?? uid} · ${data?['email'] ?? 'E-mail não registrado'}');
    }));
    store.check(owner);
    return Map.fromEntries(entries);
  }

  Future<ExperiencePage<SystemRating>> history(String uid,
      {DocumentSnapshot<Map<String, dynamic>>? after}) {
    store.administrator();
    return RatingSessionService(store).ratingHistory(uid, after: after);
  }
}
