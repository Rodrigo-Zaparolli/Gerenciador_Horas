import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/features/dashboard/comentario/dialogs/comment_settings_dialog.dart';

void main() {
  for (final outcome in ['cancel', 'save', 'failure']) {
    testWidgets('settings copies and callback ordering: $outcome',
        (tester) async {
      tester.view.physicalSize = const Size(1100, 950);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final labels = ['Enterprise'];
      final fields = {
        'Enterprise': [
          {'nome': 'Cronograma', 'intervalo': 'A1:E16'}
        ]
      };
      final models = [
        {'nome': 'Modelo', 'conteudo': 'Texto preservado'}
      ];
      final events = <String>[];
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: Builder(
                  builder: (context) => TextButton(
                      onPressed: () => showCommentSettingsDialog(context,
                              etiquetasComentario: labels,
                              camposExcelPorEtiqueta: fields,
                              modelosDescricao: models,
                              etiquetaSelecionada: 'Enterprise',
                              salvarConfiguracoesComentariosEdesk: (
                                  {required etiquetas,
                                  required campos,
                                  required modelos}) async {
                            events.add('save');
                            expect(identical(campos, fields), isFalse);
                            expect(
                                identical(campos['Enterprise']!.first,
                                    fields['Enterprise']!.first),
                                isFalse);
                            expect(identical(modelos.first, models.first),
                                isFalse);
                            if (outcome == 'failure') {
                              throw StateError('offline');
                            }
                          }, onSaved: (etiquetas, campos, modelos) {
                            events.add('apply');
                          }),
                      child: const Text('Open'))))));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Excel'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).last, ' b2:h12 ');
      await tester.pumpAndSettle();
      expect(labels, ['Enterprise']);
      expect(fields.keys, ['Enterprise']);
      if (outcome == 'cancel') {
        await tester.tap(find.widgetWithText(OutlinedButton, 'Cancelar'));
        await tester.pumpAndSettle();
        expect(events, isEmpty);
      } else {
        await tester.tap(find.textContaining('Salvar configura'));
        await tester.pumpAndSettle();
        expect(events, outcome == 'save' ? ['save', 'apply'] : ['save']);
        if (outcome == 'failure') {
          expect(find.textContaining('offline'), findsOneWidget);
        }
      }
      expect(labels, ['Enterprise']);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
