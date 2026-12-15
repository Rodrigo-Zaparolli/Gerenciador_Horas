import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/features/solicitacoes/tracking_table_layout.dart';

void main() {
  for (final width in [800.0, 1100.0, 1366.0, 1857.0]) {
    for (final scale in [1.0, 1.5]) {
      testWidgets('tracking columns never overlap at $width / $scale',
          (tester) async {
        tester.view.physicalSize = Size(width, 600);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(MaterialApp(
            home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: Scaffold(
              body: SingleChildScrollView(
                  child: TrackingTableViewport(
            child: DataTable(
              headingRowHeight: 56,
              columnSpacing: 24,
              columns: const [
                DataColumn(
                    label: SizedBox(
                        width: 360, child: Text('Solicitacao + Cliente'))),
                DataColumn(label: Text('Entrega')),
                DataColumn(label: Text('Atualizacao')),
                DataColumn(
                    label: TrackingTableHeader('Dias sem atualizacao',
                        key: ValueKey('days'))),
                DataColumn(
                    label: TrackingTableHeader('Atualizacao obrigatoria',
                        key: ValueKey('required'))),
                DataColumn(label: Text('NS', key: ValueKey('ns'))),
                DataColumn(label: Text('Plugin')),
                DataColumn(label: Text('Acoes')),
              ],
              rows: const [
                DataRow(cells: [
                  DataCell(Text('2260946 - Cliente do projeto')),
                  DataCell(Text('18/12/2026')),
                  DataCell(Text('02/12/2026')),
                  DataCell(Text('10')),
                  DataCell(Text('16/12/2026')),
                  DataCell(Text('81985000')),
                  DataCell(Text('Plugin de desenvolvimento')),
                  DataCell(Text('Em testes cliente')),
                ])
              ],
            ),
          ))),
        )));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final days = tester.getRect(find.byKey(const ValueKey('days')));
        final required = tester.getRect(find.byKey(const ValueKey('required')));
        final ns = tester.getRect(find.byKey(const ValueKey('ns')));
        expect(days.right, lessThan(required.left));
        expect(required.right, lessThan(ns.left));
        final scrollable = find
            .descendant(
                of: find.byType(TrackingTableViewport),
                matching: find.byType(Scrollable))
            .first;
        await tester.drag(scrollable, const Offset(-1600, 0));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }
}
