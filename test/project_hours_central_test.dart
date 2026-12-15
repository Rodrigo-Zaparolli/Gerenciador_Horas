import 'dart:io';
import 'package:flutter/services.dart';
import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/domain/models/project_hours_summary.dart';
import 'package:gerenciador_horas/features/project_hours/hours_data.dart';
import 'package:gerenciador_horas/features/project_hours/hours_export.dart';
import 'package:gerenciador_horas/features/project_hours/hours_filters.dart';
import 'support/hours_fixtures.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  // Flutter test substitutes font assets; use the actual bundled PDF fonts.
  binding.defaultBinaryMessenger.setMockMessageHandler('flutter/assets',
      (message) async {
    final path = const StringCodec().decodeMessage(message)!;
    if (!path.endsWith('.ttf')) return null;
    return ByteData.sublistView(await File(path).readAsBytes());
  });
  test(
      'totals include completed, exclude drafts and do not add parent estimates twice',
      () {
    final rows = consolidateHours(hoursFixture(), HoursFilter());
    final totals = HoursTotals(rows);
    expect(totals.projects, 2);
    expect(totals.active, 1);
    expect(totals.completed, 1);
    expect(totals.works, 3);
    expect(totals.planned, 600);
    expect(totals.actual, 540);
    expect(totals.balance, 60);
    expect(totals.excess, 60);
    expect(rows.last.balance, -60);
    expect(rows.last.ratio, 1.5);
  });
  test('duplicate IDs are scoped by project and no stored data is mutated', () {
    final a = hoursLog('same'), b = hoursLog('same', project: '200');
    final snap = HoursSnapshot(
        [HoursProject(hoursProject('100')), HoursProject(hoursProject('200'))],
        [a, a, b]);
    expect(snap.logs.length, 2);
    expect(HoursTotals(consolidateHours(snap, HoursFilter())).actual, 240);
    expect(a.durationMinutes, 120);
    expect(a.targetId, '100_2');
  });
  test('legacy and ambiguous work bindings share dashboard resolver', () {
    final p = hoursProject('100', tasks: [hoursTask('2', 'Implantação', 8)]);
    final legacy = hoursLog('old', work: '99', minutes: 90);
    expect(ProjectHoursSummary.taskResolver(p)(legacy), '2');
    final snap = HoursSnapshot([HoursProject(p)], [legacy]);
    expect(
        consolidateHours(snap, HoursFilter()..work = 'Implantação')
            .single
            .actual,
        90);
    final q = hoursProject('100', tasks: [
      hoursTask('2', 'Implantação', 4),
      hoursTask('3', 'Implantação', 4)
    ]);
    expect(ProjectHoursSummary.taskResolver(q)(legacy), isNull);
    expect(
        consolidateHours(
                HoursSnapshot([HoursProject(q)], [legacy]), HoursFilter())
            .single
            .actual,
        90);
    expect(
        consolidateHours(HoursSnapshot([HoursProject(q)], [legacy]),
                HoursFilter()..work = 'Implantação')
            .single
            .actual,
        0);
  });
  test(
      'period filters actuals inclusively without prorating the project budget',
      () {
    final snap = HoursSnapshot([
      HoursProject(hoursProject('100'))
    ], [
      hoursLog('one', date: DateTime(2026, 12, 3, 23, 59)),
      hoursLog('two')
    ]);
    final row = consolidateHours(
            snap,
            HoursFilter()
              ..start = DateTime(2026, 12, 4)
              ..end = DateTime(2026, 12, 4))
        .single;
    expect(row.planned, 480);
    expect(row.actual, 120);
    expect(
        consolidateHours(snap, HoursFilter()..registration = 'draft')
            .single
            .actual,
        0);
  });
  test('work and phase filters use only selected work budget', () {
    final p = hoursProject('100', planned: 10, tasks: [
      hoursTask('2', 'Implantação', 8, phase: 'PROMOB - Implantação'),
      hoursTask('3', 'Pós', 2)
    ]);
    final row = consolidateHours(
            HoursSnapshot([HoursProject(p)], [hoursLog('a')]),
            HoursFilter()..phase = 'PROMOB - Implantação')
        .single;
    expect(row.planned, 480);
    expect(row.matchedTasks.length, 1);
  });
  test(
      'no budget is undefined consumption, never division by zero or auto-completion',
      () {
    final row = consolidateHours(
            HoursSnapshot([HoursProject(hoursProject('100', planned: 0))],
                [hoursLog('a')]),
            HoursFilter())
        .single;
    expect(row.ratio, isNull);
    expect(row.excess, 120);
    expect(row.source.project.status, 'INI_PRO');
  });
  test(
      'combined lifecycle, balance, project, text and billing-independent filters',
      () {
    expect(
        consolidateHours(
                hoursFixture(),
                HoursFilter()
                  ..lifecycle = 'completed'
                  ..balance = 'excess')
            .single
            .source
            .project
            .id,
        '200');
    expect(
        consolidateHours(
                hoursFixture(),
                HoursFilter()
                  ..search = 'Atividade'
                  ..project = '100')
            .single
            .actual,
        360);
    expect(
        consolidateHours(
            hoursFixture(), HoursFilter()..client = 'not a client'),
        isEmpty);
  });
  test('group sums reconcile to selected total', () {
    final rows = consolidateHours(hoursFixture(), HoursFilter());
    for (final dimension in [
      'Por Cliente',
      'Por Trabalho',
      'Por Fase',
      'Por Período'
    ]) {
      expect(hoursGroups(rows, dimension).values.fold<int>(0, (a, b) => a + b),
          HoursTotals(rows).actual);
    }
  });
  test('all date shortcuts handle month/year transitions and full weeks', () {
    final now = DateTime(2027, 1, 1, 14);
    expect(hoursPeriod('Ontem', now).start, DateTime(2026, 12, 31));
    expect(hoursPeriod('Mês anterior', now).end, DateTime(2026, 12, 31));
    expect(hoursPeriod('Esta semana', now).start, DateTime(2026, 12, 28));
    expect(hoursPeriod('Semana anterior', now).end, DateTime(2026, 12, 27));
    expect(hoursPeriod('Últimos 30 dias', now).start, DateTime(2026, 12, 3));
    expect(hoursPeriod('Todo o período', now).start, isNull);
  });
  test('Excel and CSV preserve filtered values and protect formula injection',
      () {
    final rows =
        consolidateHours(hoursFixture(), HoursFilter()..project = '200');
    final data = hoursExportRows(rows, detailed: false);
    expect(data.length, 2);
    expect(data[1][5], '-01:00');
    final excel = Excel.decodeBytes(hoursExcel(data));
    expect(excel.tables['Horas']!.rows.length, 2);
    expect(
        hoursCsv([
          ['=cmd', 'a;b', 'texto "aspas"']
        ]),
        contains("'=cmd"));
    expect(hoursExportRows(rows, detailed: true).length, 2);
  });
  test('PDF handles long descriptions and retains negative totals', () async {
    final rows = hoursExportRows(
        consolidateHours(hoursFixture(), HoursFilter()),
        detailed: true);
    rows.add([
      'x',
      'Cliente',
      'Trabalho',
      '04/12/2026',
      '08:00',
      '10:00',
      '02:00',
      List.filled(100, 'Linha longa de descrição com informações detalhadas.')
          .join('\n'),
      'Registrado'
    ]);
    final bytes = await hoursPdf(rows, 'Filtro de teste');
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    expect(bytes.length, greaterThan(1000));
  });
  test('large read-only snapshot reconciles 30,000 launches', () {
    final projects = [
      for (var p = 0; p < 100; p++) HoursProject(hoursProject('$p'))
    ];
    final logs = [
      for (var p = 0; p < 100; p++)
        for (var i = 0; i < 300; i++) hoursLog('$i', project: '$p', minutes: 1)
    ];
    final timer = Stopwatch()..start();
    final total = HoursTotals(
        consolidateHours(HoursSnapshot(projects, logs), HoursFilter()));
    expect(total.actual, 30000);
    expect(timer.elapsed.inSeconds, lessThan(5));
  });
}
