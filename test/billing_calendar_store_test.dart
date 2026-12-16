import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/core/platform/local_user_state.dart';
import 'package:gerenciador_horas/data/services/billing_calendar_store.dart';

void main() {
  const uid = 'calendar-account';
  Map<String, dynamic> vacation() => {
        'billingCalendar': {
          'leaves': [
            {'start': '2026-12-19', 'end': '2027-01-06'}
          ],
          'holidays': []
        },
        'billingWorkdays': {'2026-12': 14},
      };
  setUp(() => LocalUserState.memory = {});
  tearDown(() => LocalUserState.memory = null);

  test('calendar recovers from account after browser state is completely lost',
      () async {
    Map<String, dynamic>? remote;
    final store = BillingCalendarStore(uid,
        isCurrentAccount: () => true,
        readRemote: () async => remote,
        writeRemote: (data) async => remote = Map.from(data));
    expect(await store.save(vacation()), isTrue);
    LocalUserState.memory!.clear();
    expect(await store.load(), vacation());
    expect(BillingCalendarStore.local(uid), vacation());
    expect(BillingCalendarStore.pending(uid), isFalse);
  });

  test(
      'legacy browser calendar migrates without overwriting unrelated preferences',
      () async {
    LocalUserState.write(
        uid, BillingCalendarStore.calendarKey, vacation()['billingCalendar']);
    LocalUserState.write(
        uid, BillingCalendarStore.workdaysKey, vacation()['billingWorkdays']);
    final remote = <String, dynamic>{'horasDia': '08:20', 'metaColor': 123};
    final store = BillingCalendarStore(uid,
        isCurrentAccount: () => true,
        readRemote: () async => remote,
        writeRemote: (data) async => remote.addAll(data));
    await store.load();
    expect(remote['billingCalendar'], vacation()['billingCalendar']);
    expect(remote['horasDia'], '08:20');
    expect(remote['metaColor'], 123);
  });

  test(
      'failed sync retains pending vacation and retries instead of restoring old server state',
      () async {
    var offline = true;
    Map<String, dynamic> remote = {
      'billingCalendar': {'leaves': [], 'holidays': []},
      'billingWorkdays': {}
    };
    final store = BillingCalendarStore(uid,
        isCurrentAccount: () => true,
        readRemote: () async => remote,
        writeRemote: (data) async {
          if (offline) throw StateError('offline');
          remote = Map.from(data);
        });
    expect(await store.save(vacation()), isFalse);
    expect(BillingCalendarStore.pending(uid), isTrue);
    expect(BillingCalendarStore.resolved(uid, remote), vacation());
    offline = false;
    await store.load();
    expect(remote, vacation());
    expect(BillingCalendarStore.pending(uid), isFalse);
  });

  test(
      'empty maps explicitly persist removal of all vacations and manual overrides',
      () async {
    Map<String, dynamic> remote = vacation();
    final store = BillingCalendarStore(uid,
        isCurrentAccount: () => true,
        readRemote: () async => remote,
        writeRemote: (data) async => remote.addAll(data));
    final empty = {
      'billingCalendar': {'leaves': [], 'holidays': []},
      'billingWorkdays': <String, dynamic>{}
    };
    expect(await store.save(empty), isTrue);
    LocalUserState.memory!.clear();
    expect(await store.load(), empty);
  });

  test('late cloud read cannot overwrite a more recent save', () async {
    final delayed = Completer<Map<String, dynamic>?>();
    final store = BillingCalendarStore(uid,
        isCurrentAccount: () => true,
        readRemote: () => delayed.future,
        writeRemote: (_) async {});
    final loading = store.load();
    await store.save(vacation());
    delayed.complete({
      'billingCalendar': {'leaves': []},
      'billingWorkdays': {}
    });
    expect(await loading, vacation());
    expect(BillingCalendarStore.local(uid), vacation());
  });

  test('account change blocks writes and ignores late reads', () async {
    var current = true;
    final delayed = Completer<Map<String, dynamic>?>();
    var writes = 0;
    final store = BillingCalendarStore(uid,
        isCurrentAccount: () => current,
        readRemote: () => delayed.future,
        writeRemote: (_) async {
          writes++;
        });
    final loading = store.load();
    current = false;
    delayed.complete(vacation());
    expect(await loading, isEmpty);
    expect(BillingCalendarStore.local(uid), isEmpty);
    await expectLater(store.save(vacation()), throwsStateError);
    expect(writes, 0);
  });

  test('unavailable cloud read preserves cache and exposes failure', () async {
    LocalUserState.write(
        uid, BillingCalendarStore.calendarKey, vacation()['billingCalendar']);
    final store = BillingCalendarStore(uid,
        isCurrentAccount: () => true,
        readRemote: () async => throw StateError('offline'));
    expect(
        (await store.load())['billingCalendar'], vacation()['billingCalendar']);
    expect(store.loadFailed, isTrue);
  });
}
