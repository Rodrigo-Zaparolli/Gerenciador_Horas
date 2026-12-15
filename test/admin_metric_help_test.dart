import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/features/admin/widgets/admin_panel.dart';

void main() {
  testWidgets('metric explains its displayed value without navigation or writes',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: AdminMetric(
        label: 'Tempo de uso', value: '0.1 h', icon: Icons.schedule,
        color: Colors.purple,
        explanation: 'Não corresponde às horas lançadas nos projetos.',
      )),
    ));
    await tester.tap(find.text('Tempo de uso'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.textContaining('Valor exibido: 0.1 h'), findsOneWidget);
    expect(find.textContaining('Não corresponde às horas'), findsOneWidget);
    await tester.tap(find.text('Entendi'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('0.1 h'), findsOneWidget);
  });
}
