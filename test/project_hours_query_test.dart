// ignore_for_file: subtype_of_sealed_class
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/data/services/time_log_store.dart';
import 'package:gerenciador_horas/features/project_hours/hours_query_service.dart';
import 'package:gerenciador_horas/features/project_hours/hours_data.dart';
import 'time_log_query_test.dart'
    show TestAuth, TestUser, TestDocument, TestSnapshot;
import 'support/hours_fixtures.dart';

class _Database extends Fake implements FirebaseFirestore {
  final data = <String, List<TestDocument>>{};
  final reads = <String>[];
  String? failPath;
  void Function()? onRead;
  @override
  CollectionReference<Map<String, dynamic>> collection(String path) =>
      _Query(this, path);
}

class _Reference extends Fake
    implements DocumentReference<Map<String, dynamic>> {
  _Reference(this.db, this.path);
  final _Database db;
  @override
  final String path;
  @override
  CollectionReference<Map<String, dynamic>> collection(String name) =>
      _Query(db, '$path/$name');
}

class _Query extends Fake implements CollectionReference<Map<String, dynamic>> {
  _Query(this.db, this.path,
      {this.pageLimit = 100000, this.after, this.descending = false});
  final _Database db;
  @override
  final String path;
  final int pageLimit;
  final String? after;
  final bool descending;
  @override
  DocumentReference<Map<String, dynamic>> doc([String? id]) =>
      _Reference(db, '$path/$id');
  @override
  Query<Map<String, dynamic>> orderBy(Object field,
          {bool descending = false}) =>
      _Query(db, path,
          pageLimit: pageLimit, after: after, descending: descending);
  @override
  Query<Map<String, dynamic>> limit(int limit) =>
      _Query(db, path, pageLimit: limit, after: after, descending: descending);
  @override
  Query<Map<String, dynamic>> startAfterDocument(
          DocumentSnapshot<Object?> doc) =>
      _Query(db, path,
          pageLimit: pageLimit, after: doc.id, descending: descending);
  @override
  Future<QuerySnapshot<Map<String, dynamic>>> get([GetOptions? options]) async {
    expect(options?.source, Source.server);
    db.reads.add(path);
    db.onRead?.call();
    if (db.failPath == path) throw StateError('offline');
    final docs = [...db.data[path] ?? <TestDocument>[]]
      ..sort((a, b) => a.id.compareTo(b.id));
    return TestSnapshot(docs
        .where((d) => after == null || d.id.compareTo(after!) > 0)
        .take(pageLimit)
        .toList());
  }
}

void main() {
  late _Database db;
  late TestAuth auth;
  late TimeLogStore store;
  setUp(() {
    db = _Database();
    auth = TestAuth();
    store = TimeLogStore(firestore: db, auth: auth);
  });
  tearDown(() => store.dispose());
  TestDocument log(int n) => TestDocument(n.toString().padLeft(4, '0'), {
        'date': Timestamp.fromDate(DateTime(2026, 12, 4)),
        'targetId': '100_2',
        'durationMinutes': 30,
        'durationFormatted': '00:30',
        'isRegistered': true,
        'startTime': '08:00',
        'endTime': '08:30'
      });
  test('reads all pages independently without listeners or writes', () async {
    db.data['users/a/projects'] = [
      TestDocument('100', hoursProject('100').toJson())
    ];
    db.data['users/a/projects/100/time_logs'] = [
      for (var i = 0; i < 751; i++) log(i)
    ];
    final snap = await HoursQueryService(database: db, auth: auth, store: store)
        .load(uid: 'a', alive: () => true);
    expect(snap.logs.length, 751);
    expect(snap.warnings, isEmpty);
    expect(HoursTotals(consolidateHours(snap, HoursFilter())).actual, 751 * 30);
    expect(db.reads.where((p) => p.endsWith('/time_logs')).length, 2);
    expect(store.logs, isEmpty);
  });
  test('history failure is explicit partial data, not a successful zero total',
      () async {
    db.data['users/a/projects'] = [
      TestDocument('100', hoursProject('100').toJson())
    ];
    db.failPath = 'users/a/projects/100/time_logs';
    final snap = await HoursQueryService(database: db, auth: auth, store: store)
        .load(uid: 'a', alive: () => true);
    expect(snap.warnings.single, contains('100'));
    expect(snap.warnings.single, contains('incompleto'));
  });
  test('account change discards read response and cancellation stops queries',
      () async {
    db.onRead = () => auth.user = TestUser('b');
    await expectLater(
        HoursQueryService(database: db, auth: auth, store: store)
            .load(uid: 'a', alive: () => true),
        throwsStateError);
    db.onRead = null;
    auth.user = TestUser('a');
    await expectLater(
        HoursQueryService(database: db, auth: auth, store: store)
            .load(uid: 'a', alive: () => false),
        throwsStateError);
  });
  test('duplicated active/archive project is not double-counted', () async {
    db.data['users/a/projects'] = [
      TestDocument('100', hoursProject('100').toJson())
    ];
    db.data['users/a/completed_projects'] = [
      TestDocument('100', hoursProject('100').toJson())
    ];
    db.data['users/a/projects/100/time_logs'] = [log(1)];
    final snap = await HoursQueryService(database: db, auth: auth, store: store)
        .load(uid: 'a', alive: () => true);
    expect(snap.projects.length, 1);
    expect(snap.logs.length, 1);
    expect(snap.warnings.single, contains('mais de uma vez'));
  });
}
