import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/core/platform/local_user_state.dart';
import 'package:gerenciador_horas/data/services/hours_delivery_state.dart';
import 'package:gerenciador_horas/features/tasks/pending_hours_banner.dart';

void main() {
  setUp(() => LocalUserState.memory = {});
  tearDown(() => LocalUserState.memory = null);
  testWidgets(
      'persistent receipts open their day and disappear only after confirmation',
      (tester) async {
    final request = {
      'trabalhos': [
        {
          'solicitacao': '123',
          'idTrabalho': '4',
          'horas': [
            {
              'data': '09/12/2026',
              'inicio': '08:00',
              'fim': '10:00',
              'duracaoMinutos': 120,
              'tarefa': 'Implantação',
              'projeto': 'Cliente'
            }
          ]
        }
      ]
    };
    HoursDeliveryState.record('user', request, confirmed: false);
    DateTime? selected;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: PendingHoursBanner(
                uid: 'user', onDay: (date) => selected = date))));
    expect(find.textContaining('1 apontamentos · 02:00'), findsOneWidget);
    await tester.tap(find.byType(ListTile));
    await tester.pumpAndSettle();
    expect(find.textContaining('Sem confirmação'), findsWidgets);
    await tester.tap(find.text('123/4 · Implantação'));
    await tester.pumpAndSettle();
    expect(selected, DateTime(2026, 12, 9));
    expect(find.textContaining('Envios pendentes'), findsOneWidget);
    HoursDeliveryState.record('user', request, confirmed: true);
    await tester.pump();
    expect(find.textContaining('Envios pendentes'), findsNothing);
    expect(HoursDeliveryState.pending('other'), isEmpty);
  });
  testWidgets(
      'external registration needs confirmation and removes pending warning',
      (tester) async {
    HoursDeliveryState.record(
        'user',
        {
          'trabalhos': [
            {
              'solicitacao': '123',
              'idTrabalho': '4',
              'horas': [
                {
                  'data': '09/12/2026',
                  'inicio': '08:00',
                  'fim': '10:00',
                  'duracaoMinutos': 120
                }
              ]
            }
          ]
        },
        confirmed: false);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: PendingHoursBanner(uid: 'user', onDay: (_) {}))));
    await tester.tap(find.byType(ListTile));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Cadastrado diretamente no E-Desk'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(HoursDeliveryState.pending('user'), hasLength(1));
    await tester.tap(find.byTooltip('Cadastrado diretamente no E-Desk'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirmar cadastro'));
    await tester.pumpAndSettle();
    expect(HoursDeliveryState.pending('user'), isEmpty);
    expect(find.textContaining('Envios pendentes'), findsNothing);
  });
}
