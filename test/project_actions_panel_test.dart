import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/features/projects/widgets/project_actions_panel.dart';

void main() {
  for (final brightness in Brightness.values) {
    for (final width in [320.0, 650.0]) {
      testWidgets('Search preserves groups and unavailable actions at $width $brightness', (tester) async {
        tester.view.physicalSize = Size(width, 768);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(MaterialApp(theme: ThemeData(brightness: brightness),
          home: Scaffold(body: SingleChildScrollView(child: ProjectActionsPanel(
            projectId: '123', client: 'Cliente', serviceType: 'Enterprise', actions: const [
              ProjectPanelAction('folder', Icons.folder_outlined, 'Abrir pasta', 'Arquivos vinculados',
                'Documentos e planejamento', Colors.amber, enabled: false),
              ProjectPanelAction('phases', Icons.sync, 'Enviar fases', 'Revisar e sincronizar',
                'Integração E-Desk', Colors.teal),
            ])))));
        expect(find.text('2 ações'), findsOneWidget);
        final tile = tester.widget<InkWell>(find.ancestor(of: find.text('Abrir pasta'), matching: find.byType(InkWell)).first);
        expect(tile.onTap, isNull);
        await tester.enterText(find.byType(TextField), 'integracao');
        await tester.pumpAndSettle();
        expect(find.text('1 ação'), findsOneWidget);
        expect(find.text('Enviar fases'), findsOneWidget);
        expect(find.text('Abrir pasta'), findsNothing);
        await tester.enterText(find.byType(TextField), 'inexistente');
        await tester.pumpAndSettle();
        expect(find.text('Nenhuma ação encontrada.'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
