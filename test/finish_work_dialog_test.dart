import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/features/edesk/finish_work_dialog.dart';

void main() {
  Future<void> open(WidgetTester tester,
      Future<Map<String, dynamic>> Function() sender) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: FinishWorkDialog(
                requestId: '2266963',
                workId: '3',
                stage: 'Desenvolvimento (OH)',
                sender: sender,
                pendingHours: () async => [],
                authorized: () => true))));
  }

  testWidgets('read failure prevents remote completion', (tester) async {
    var sends = 0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: FinishWorkDialog(
      requestId: '2267266',
      workId: '3',
      stage: 'Escopo',
      authorized: () => true,
      pendingHours: () async => throw StateError('Falha ao conferir horas'),
      sender: () async {
        sends++;
        return {};
      },
    ))));
    await tester.tap(find.text('Finalizar no E-Desk'));
    await tester.pumpAndSettle();
    expect(sends, 0);
    expect(find.textContaining('Falha ao conferir horas'), findsOneWidget);
  });

  testWidgets('pending hours prevent remote completion', (tester) async {
    var sends = 0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: FinishWorkDialog(
      requestId: '2267266',
      workId: '3',
      stage: 'Escopo',
      authorized: () => true,
      pendingHours: () async => ['11/12/2026 - 08:00 a 12:00'],
      sender: () async {
        sends++;
        return {};
      },
    ))));
    await tester.tap(find.text('Finalizar no E-Desk'));
    await tester.pumpAndSettle();
    expect(sends, 0);
    expect(find.textContaining('Trabalho bloqueado'), findsOneWidget);
    expect(find.textContaining('08:00 a 12:00'), findsOneWidget);
  });

  testWidgets(
      'reviews the exact work and finishes only after one explicit click',
      (tester) async {
    var sends = 0;
    await open(tester, () async {
      sends++;
      return {
        'confirmed': true,
        'responseBody': jsonEncode({
          'operation': 'finalizar',
          'finished': true,
          'solicitacao': '2266963',
          'workId': '3',
          'message': 'Finalização conferida.'
        })
      };
    });
    expect(find.text('2266963/3 · Desenvolvimento (OH)'), findsOneWidget);
    expect(sends, 0);
    await tester.tap(find.text('Finalizar no E-Desk'));
    await tester.pumpAndSettle();
    expect(sends, 1);
    expect(find.text('Finalização conferida.'), findsOneWidget);
    expect(find.text('Finalizar no E-Desk'), findsNothing);
  });

  testWidgets('wrong receipt never reports success or offers automatic resend',
      (tester) async {
    await open(
        tester,
        () async => {
              'confirmed': true,
              'responseBody': jsonEncode({
                'operation': 'finalizar',
                'finished': true,
                'solicitacao': '2266963',
                'workId': '4'
              })
            });
    await tester.tap(find.text('Finalizar no E-Desk'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Finalização não confirmada.'), findsOneWidget);
    expect(find.text('Finalizar no E-Desk'), findsNothing);
  });

  testWidgets(
      'uncertain send shows an error and cannot be repeated in the dialog',
      (tester) async {
    var sends = 0;
    await open(tester, () async {
      sends++;
      throw StateError('Sem confirmação de retorno.');
    });
    await tester.tap(find.text('Finalizar no E-Desk'));
    await tester.pumpAndSettle();
    expect(sends, 1);
    expect(find.textContaining('Confira o E-Desk antes de repetir'),
        findsOneWidget);
    expect(find.text('Finalizar no E-Desk'), findsNothing);
  });
}
