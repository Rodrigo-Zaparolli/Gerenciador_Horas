import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/core/platform/local_user_state.dart';
import 'package:gerenciador_horas/data/services/hours_delivery_state.dart';

void main() {
  setUp(() => LocalUserState.memory = {});
  tearDown(() => LocalUserState.memory = null);
  final request = {
    'trabalhos': [
      {
        'solicitacao': '123',
        'idTrabalho': '4',
        'horas': [
          for (final start in ['08:00', '13:00', '15:00'])
            {
              'data': '09/12/2026',
              'inicio': start,
              'fim': '17:00',
              'duracaoMinutos': 120,
              'tarefa': 'Implantação',
              'projeto': 'Cliente'
            }
        ]
      }
    ]
  };
  test('mixed receipts identify only missing and uncertain intervals', () {
    final details =
        HoursDeliveryState.record('user', request, confirmed: false, receipts: [
      {'state': 'confirmed'},
      {'state': 'new'},
      {'state': 'uncertain'}
    ]);
    expect(details, isNot(contains('08:00')));
    expect(details, contains('13:00–17:00 · 02:00 · Não enviado'));
    expect(details, contains('15:00–17:00 · 02:00 · Conferir no E-Desk'));
    expect(details, contains('123/4 · Implantação'));
    expect(HoursDeliveryState.previousPending('user', DateTime(2026, 12, 10)),
        hasLength(2));
    expect(HoursDeliveryState.previousPending('other', DateTime(2026, 12, 10)),
        isEmpty);
    expect(HoursDeliveryState.previousPending('user', DateTime(2026, 12, 9)),
        isEmpty);
    HoursDeliveryState.record('user', request, confirmed: true);
    expect(HoursDeliveryState.previousPending('user', DateTime(2026, 12, 10)),
        isEmpty);
  });
  test('missing or incomplete receipt remains uncertain', () {
    final details =
        HoursDeliveryState.record('user', request, confirmed: false, receipts: [
      {'state': 'confirmed'}
    ]);
    expect(details, isNot(contains('Não enviado')));
    expect(HoursDeliveryState.previousPending('user', DateTime(2026, 12, 10)),
        hasLength(3));
  });
  test('manual confirmation resolves only the selected owner and interval', () {
    HoursDeliveryState.record('user', request, confirmed: false);
    final pending = HoursDeliveryState.pending('user');
    expect(HoursDeliveryState.markRegisteredExternally('other', pending.first),
        isFalse);
    expect(HoursDeliveryState.markRegisteredExternally('user', pending.first),
        isTrue);
    expect(HoursDeliveryState.pending('user'), hasLength(2));
    expect(HoursDeliveryState.previousPending('user', DateTime(2026, 12, 10)),
        hasLength(2));
    final key =
        HoursDeliveryState.identity('123_4', '09/12/2026', '08:00', '17:00');
    final receipt = HoursDeliveryState.read('user')[key] as Map;
    expect(receipt['confirmationSource'], 'user_edesk');
    expect(receipt['minutes'], 120);
    expect(HoursDeliveryState.markRegisteredExternally('user', pending.first),
        isFalse);
  });
}
