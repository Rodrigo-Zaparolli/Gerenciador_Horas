import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/core/platform/local_user_state.dart';
import 'package:gerenciador_horas/data/services/hours_delivery_state.dart';
import 'package:gerenciador_horas/domain/models/dashboard_models.dart';

void main() {
  setUp(() {
    LocalUserState.memory = {};
    HoursDeliveryState.persist = null;
  });
  tearDown(() {
    LocalUserState.memory = null;
    HoursDeliveryState.persist = null;
  });
  TimeLog log(int day) => TimeLog(
      id: '$day',
      targetId: '123_4',
      date: DateTime(2026, 12, day),
      startTime: '08:00',
      endTime: '10:00',
      durationFormatted: '02:00',
      durationMinutes: 120,
      isRegistered: true);
  test('10 and 11 December without proof remain uncertain until confirmed', () {
    expect(HoursDeliveryState.recoverMissing('user', [log(10), log(11)]), 2);
    expect(HoursDeliveryState.pending('user'), hasLength(2));
    expect(
        HoursDeliveryState.pending('user')
            .every((e) => e['state'] == 'uncertain'),
        isTrue);
    expect(HoursDeliveryState.previousPending('user', DateTime(2026, 12, 12)),
        hasLength(2));
    expect(HoursDeliveryState.pending('other'), isEmpty);
    expect(HoursDeliveryState.recoverMissing('user', [log(10), log(11)]), 0);
  });
  test(
      'account restoration recovers after browser cache loss without changing hours',
      () async {
    final original = log(10);
    HoursDeliveryState.recoverMissing('user', [original]);
    Map<String, dynamic>? account;
    HoursDeliveryState.persist =
        (uid, entries) async => account = Map.of(entries);
    await HoursDeliveryState.saveAccount('user');
    LocalUserState.memory = {};
    HoursDeliveryState.mergeAccount('user',
        account!.values.map((e) => Map<String, dynamic>.from(e as Map)));
    expect(HoursDeliveryState.pending('user'), hasLength(1));
    expect(original.durationMinutes, 120);
    expect(original.isRegistered, isTrue);
  });
  test('failed account confirmation must not remove pending hours', () async {
    HoursDeliveryState.recoverMissing('user', [log(10)]);
    final entry = HoursDeliveryState.pending('user').single;
    HoursDeliveryState.persist =
        (_, entries) async => throw StateError('offline');
    await expectLater(HoursDeliveryState.confirmExternalAccount('user', entry),
        throwsStateError);
    expect(HoursDeliveryState.pending('user'), hasLength(1));
    HoursDeliveryState.persist = (_, entries) async {};
    expect(
        await HoursDeliveryState.confirmExternalAccount('user', entry), isTrue);
    expect(HoursDeliveryState.pending('user'), isEmpty);
    HoursDeliveryState.mergeAccount('user', [entry]);
    expect(HoursDeliveryState.pending('user'), isEmpty);
  });
  test('starting another attempt cannot downgrade an existing confirmation',
      () {
    HoursDeliveryState.recoverMissing('user', [log(10)]);
    HoursDeliveryState.markRegisteredExternally(
        'user', HoursDeliveryState.pending('user').single);
    HoursDeliveryState.record(
        'user',
        {
          'trabalhos': [
            {
              'solicitacao': '123',
              'idTrabalho': '4',
              'horas': [
                {'data': '10/12/2026', 'inicio': '08:00', 'fim': '10:00'}
              ]
            }
          ]
        },
        confirmed: false,
        preserveConfirmed: true);
    expect(HoursDeliveryState.pending('user'), isEmpty);
  });
}
