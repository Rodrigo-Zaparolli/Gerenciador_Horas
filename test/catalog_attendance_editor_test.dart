import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/features/projects/dialogs/catalog_attendance_editor.dart';

void main() {
  testWidgets(
      'inline hours preserve original cell and revision on explicit save',
      (tester) async {
    final calls = <Map<String, dynamic>>[];
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: CatalogAttendanceEditor(
                fields: [
          {'cell': 'B6', 'display': '15/03/2027 seg', 'readOnly': true},
          {'cell': 'C6', 'value': '', 'display': '', 'kind': 'time'},
          {'cell': 'H6', 'value': 'Programado', 'display': 'Programado', 'kind': 'text'},
          {'cell': 'G6', 'value': 0, 'display': '00:00', 'readOnly': true},
        ],
                visibleRows: [
          ['15/03/2027 seg']
        ],
                sheet: 'Catalog',
                range: 'B5:I31',
                revision: 'r1',
                allowed: () => true,
                call: (args) async {
                  calls.add(args);
                  return {
                    'saved': true,
                    'worksheet': 'Catalog',
                    'revision': 'r2'
                  };
                }))));
    await tester.enterText(find.byType(TextField).first, '0930');
    await tester.pump();
    final status = tester.widget<DropdownButtonFormField<String>>(find.byType(DropdownButtonFormField<String>));
    status.onChanged!('Realizado');
    await tester.pump();
    expect(calls, isEmpty);
    await tester.tap(find.text('Salvar na planilha'));
    await tester.pumpAndSettle();
    expect(calls.single['revision'], 'r1');
    expect(calls.single['firstRow'], 5);
    expect(calls.single['changes'], [
      {'sheet': 'Catalog', 'cell': 'C6', 'before': '', 'value': '09:30'},
      {'sheet': 'Catalog', 'cell': 'H6', 'before': 'Programado', 'value': 'Realizado'}
    ]);
  });
}
