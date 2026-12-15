import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/domain/models/project_model.dart';
import 'package:gerenciador_horas/features/projects/dialogs/project_spreadsheet_dialog.dart';
import 'project_spreadsheet_dialog_test.dart' as fixture;

void main() {
  testWidgets('entry hides timeline time blocks without changing saved values',
      (tester) async {
    tester.view.physicalSize = const Size(1366, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final data = fixture.snapshot();
    data['fields'] = List<Map<String, dynamic>>.from(data['fields'] as List);
    (data['fields'] as List<Map<String, dynamic>>).addAll(<Map<String, dynamic>>[
      {
        'sheet': 'Timeline',
        'cell': 'J6',
        'label': 'Auxiliar inicio',
        'kind': 'number',
        'group': 'Hora Inicio',
        'value': 1 / 3,
        'timelineTime': true
      },
      {
        'sheet': 'Timeline',
        'cell': 'K6',
        'label': 'Auxiliar duracao',
        'kind': 'number',
        'group': 'Duracao',
        'value': .375,
        'timelineTime': true,
        'timeDuration': true
      },
    ]);
    final store = fixture.MemorySpreadsheetStore()..data = data;
    final calls = <String>[];
    await tester.pumpWidget(MaterialApp(
        home: ProjectSpreadsheetDialog(
      project: ProjectModel.fromJson({'id': '1', 'excelLink': 'file.xlsm'}),
      uidProvider: () => 'owner',
      emailProvider: () => 'rodrigozaparolli79@gmail.com',
      store: store,
      transport: (args) async {
        calls.add(args['action'] as String);
        return data;
      },
    )));
    await tester.pumpAndSettle();
    expect(find.text('Nome do sistema'), findsOneWidget);
    expect(find.text('Hora Inicio'), findsNothing);
    expect(find.text('Duracao'), findsNothing);
    expect(find.text('Auxiliar inicio'), findsNothing);
    expect(find.text('Auxiliar duracao'), findsNothing);
    expect(
        (store.data!['fields'] as List)
            .where((f) => f['timelineTime'] == true)
            .map((f) => f['value']),
        [1 / 3, .375]);
    expect(calls, isNot(contains('excel-editor-write')));
    expect(tester.takeException(), isNull);
  });
}
