import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/shared/widgets/user_account_menu.dart';

void main() {
  testWidgets('compact account menu preserves actions and admin visibility',
      (tester) async {
    String? selected;
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => Scaffold(
                body: TextButton(
                    onPressed: () async {
                      selected = await showDialog<String>(
                          context: context,
                          builder: (_) => Center(
                              child: SizedBox(
                                  width: 440,
                                  height: 640,
                                  child: UserAccountMenu(
                                      name: 'Consultor',
                                      avatar: const CircleAvatar(),
                                      administrator: false,
                                      feedbackEnabled: true,
                                      webIntegration: true,
                                      credentials: Future.value(true)))));
                    },
                    child: const Text('Perfil'))))));
    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();
    expect(find.text('Gerenciar usuários'), findsNothing);
    expect(find.text('Acesso rápido'), findsOneWidget);
    await tester.ensureVisible(find.text('Configurar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Configurado'), findsOneWidget);
    await tester.tap(find.text('Configurar'));
    await tester.pumpAndSettle();
    expect(selected, 'edesk');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'small screen scrolls and keeps logout accessible without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Center(
                child: SizedBox(
                    width: 336,
                    height: 540,
                    child: UserAccountMenu(
                        name: 'Nome completo do administrador',
                        avatar: const CircleAvatar(),
                        administrator: true,
                        feedbackEnabled: true,
                        webIntegration: true,
                        credentials: Future.value(false)))))));
    await tester.pumpAndSettle();
    expect(find.text('Gerenciar usuários'), findsOneWidget);
    expect(find.text('Sair'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
