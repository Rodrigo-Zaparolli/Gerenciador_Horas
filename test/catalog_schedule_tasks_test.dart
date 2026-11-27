import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:gerenciador_horas/features/projects/dialogs/catalog_schedule_tasks.dart';

void main() {
  testWidgets(
      'reads every page in the configured interval and opens attendance table',
      (tester) async {
    final starts = <int>[];
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: CatalogScheduleTasks(
      allowed: () => true,
      identity: 'external.xlsm|B5:I31',
      sheet: 'Cronograma Treinamento Catalog',
      range: 'B5:I31',
      search: '',
      filter: 'Todas',
      call: (args) async {
        final row = args['firstRow'] as int;
        starts.add(row);
        return {
          'worksheet': args['worksheet'],
          'firstRow': row,
          'fields': [
            {'cell': 'B${row + 1}', 'display': '15/03/2027 seg'},
            {'cell': 'I${row + 1}', 'display': 'Treinamento Promob Catalog'},
          ]
        };
      },
    ))));
    await tester.pumpAndSettle();
    expect(starts, [5, 30]);
    expect(find.text('2 atendimentos'), findsOneWidget);
    await tester.tap(find.text('Treinamento / Acompanhamento'));
    await tester.pumpAndSettle();
    expect(find.byType(DataTable), findsOneWidget);
    expect(find.text('Treinamento Promob Catalog'), findsNWidgets(2));
  });
  test('attendance range excludes headers, totals and rows outside selection',
      () {
    final fields = <Map<String, dynamic>>[
      {'cell': 'B5', 'display': 'Data'},
      {'cell': 'B6', 'display': '15/03/2027 seg'},
      {'cell': 'H6', 'display': 'Programado'},
      {'cell': 'I6', 'display': 'Treinamento Promob Catalog'},
      {'cell': 'B7', 'display': '16/03/2027 ter'},
      {'cell': 'H7', 'display': 'Realizado'},
      {'cell': 'I7', 'display': 'Acompanhamento'},
      {'cell': 'B8', 'display': 'Total'},
      {'cell': 'B31', 'display': '14/05/2027 sex'},
    ];
    expect(catalogAttendanceRows(fields, 'B5:I8', '', 'Todas').length, 2);
    expect(catalogAttendanceRows(fields, 'B5:I8', '', 'Pendentes').length, 1);
    expect(
        catalogAttendanceRows(fields, 'B5:I8', '', 'Conclu\u00eddas').single[7],
        'Acompanhamento');
    expect(
        catalogAttendanceRows(fields, 'B5:I8', 'Catalog', 'Todas').length, 1);
  });
}
