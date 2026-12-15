import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/data/services/time_log_store.dart';
import 'time_log_query_test.dart' show TestAuth, TestDatabase, TestDocument, TestUser;

void main() {
  TestDocument record(String id, String target, DateTime date, {bool saved = true}) => TestDocument(id, {
    'targetId': target, 'date': Timestamp.fromDate(date), 'isRegistered': saved,
    'startTime': '08:00', 'endTime': '10:00', 'durationFormatted': '02:00', 'durationMinutes': 120,
  });
  test('Work history reads all dates and only the exact registered work', () async {
    final db = TestDatabase(), auth = TestAuth();
    final store = TimeLogStore(firestore: db, auth: auth);
    addTearDown(store.dispose);
    db.documents['users/a/projects/2267266/time_logs'] = [
      record('old', '2267266_2', DateTime(2026, 9, 1)),
      record('new', '2267266_2', DateTime(2026, 12, 1)),
      record('other', '2267266_3', DateTime(2026, 12, 1)),
      record('pending', '2267266_2', DateTime(2026, 12, 1), saved: false),
    ];
    final rows = await store.loadWorkHistory('2267266', '2267266_2');
    expect(rows.map((r) => r.id), ['new', 'old']);
    expect(db.serverReads, ['users/a/projects/2267266/time_logs']);
    expect(store.logs, isEmpty, reason: 'Reading history must not alter metrics or register hours.');
  });
  test('Account switch discards a pending history response', () async {
    final db = TestDatabase(), auth = TestAuth();
    final store = TimeLogStore(firestore: db, auth: auth);
    addTearDown(store.dispose);
    db.onRead = (_) => auth.user = TestUser('b');
    await expectLater(store.loadWorkHistory('2267266', '2267266_2'), throwsStateError);
  });
  test('History read failure is not returned as an empty success', () async {
    final db = TestDatabase()..failPath = 'users/a/projects/2267266/time_logs';
    final store = TimeLogStore(firestore: db, auth: TestAuth());
    addTearDown(store.dispose);
    await expectLater(store.loadWorkHistory('2267266', '2267266_2'), throwsStateError);
  });
}
