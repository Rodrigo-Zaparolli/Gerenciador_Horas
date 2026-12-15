// ignore_for_file: depend_on_referenced_packages
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/domain/models/dashboard_models.dart';
import 'package:gerenciador_horas/domain/models/project_model.dart';
import 'package:gerenciador_horas/domain/models/project_hours_summary.dart';
import 'package:gerenciador_horas/features/dashboard/widgets/progresso_projeto_widget.dart';
import 'dashboard_cards_test.dart' as fixtures;

ProjectModel project2262412() {
  final p = fixtures.project([
    fixtures.task('1', '01:00')..stage = 'Gerência do Projeto',
    fixtures.task('2', '01:00')..stage = 'Contato Inicial',
    fixtures.task('4', '26:00')..stage = 'Implantação',
    fixtures.task('5', '02:00')..stage = 'Pós-Implantação',
  ]);
  p.id = '2262412';
  p.estimatedHours = '30:00';
  return p;
}

TimeLog log(String work, String duration,
        {String? name = 'Implantação', String? parent, String id = 'x'}) =>
    TimeLog(
        id: id,
        targetId: '2262412_$work',
        projectId: parent,
        taskName: name,
        date: DateTime(2026, 9, 2),
        startTime: '08:30',
        endTime: '12:00',
        durationFormatted: duration,
        hours: '0',
        isRegistered: true);
List<TimeLog> recorded() => [
      log('3', '03:30', id: 'a'),
      log('4', '03:00', id: 'b'),
      log('4', '01:30', id: 'c')
    ];

void main() {
  test('2262412 includes 3h30 from historical work 3 plus 4h30 from work 4',
      () {
    final records = recorded();
    final summary = ProjectHoursSummary.calculate(project2262412(), records);
    expect(summary.totalMinutes, 480);
    expect(summary.minutesForTask('4'), 480);
    expect(summary.unassignedMinutes, 0);
    expect(records.map((l) => l.targetId),
        ['2262412_3', '2262412_4', '2262412_4']);
  });
  test('All work IDs remain distinct when both still exist', () {
    final p = project2262412();
    p.subTasks!.add(fixtures.task('3', '00:00')..stage = 'Implantação');
    final summary = ProjectHoursSummary.calculate(p, recorded());
    expect(summary.totalMinutes, 480);
    expect(summary.minutesForTask('3'), 210);
    expect(summary.minutesForTask('4'), 270);
  });
  test('Ambiguous stage names do not double-count or guess a work ID', () {
    final p = project2262412();
    p.subTasks!.add(fixtures.task('6', '00:00')..stage = 'Implantação');
    final summary = ProjectHoursSummary.calculate(p, recorded());
    expect(summary.totalMinutes, 480);
    expect(summary.minutesForTask('4'), 270);
    expect(summary.minutesForTask('6'), 0);
    expect(summary.unassignedMinutes, 210);
  });
  test(
      'Historical hours with no recognizable stage still count in project total',
      () {
    final summary = ProjectHoursSummary.calculate(
        project2262412(), [log('3', '03:30', name: null)]);
    expect(summary.totalMinutes, 210);
    expect(summary.minutesForTask('4'), 0);
    expect(summary.unassignedMinutes, 210);
  });
  test('Other projects with the same prefix or a different parent are excluded',
      () {
    final other = log('3', '10:00')..projectId = '22624120';
    final prefix = TimeLog(
        id: 'other',
        targetId: '22624120_3',
        date: DateTime(2026),
        startTime: '',
        endTime: '',
        durationFormatted: '10:00',
        isRegistered: true);
    final summary = ProjectHoursSummary.calculate(
        project2262412(), [...recorded(), other, prefix]);
    expect(summary.totalMinutes, 480);
  });
  test(
      'Explicit root-level project hours count once without assigning to a work',
      () {
    final root = TimeLog(
        id: 'root',
        targetId: '2262412',
        date: DateTime(2026),
        startTime: '',
        endTime: '',
        durationFormatted: '01:00',
        isRegistered: true);
    final summary =
        ProjectHoursSummary.calculate(project2262412(), [...recorded(), root]);
    expect(summary.totalMinutes, 540);
    expect(summary.unassignedMinutes, 60);
  });
  for (final width in [480.0, 650.0]) {
    testWidgets('2262412 project and stage show 08:00 at width $width',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SizedBox(
                  width: width,
                  height: 300,
                  child: ProgressoProjetoWidget(
                      activeProject: project2262412(),
                      timeLogs: recorded(),
                      parseTimeToHours: fixtures.parseHours,
                      formatHours: fixtures.formatHours,
                      formatDateShort: (_) => '03/08/26')))));
      expect(find.text('08:00'), findsNWidgets(2));
      expect(find.text('04:30'), findsNothing);
      expect(find.text('22:00'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
