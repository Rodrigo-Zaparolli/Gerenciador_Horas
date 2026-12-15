import 'package:flutter/material.dart';
import 'package:gerenciador_horas/features/dashboard/widgets/tabela_projetos_widget.dart';
import 'package:gerenciador_horas/domain/models/dashboard_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/data/services/firebase_service.dart';
import 'package:gerenciador_horas/domain/models/project_model.dart';
import 'received_work_store_test.dart' show ImportAuth, ImportDatabase;

import 'project_link_edit_test.dart' show project;

void main() {
  testWidgets(
      'project row toggles works on each click without changing child selection or action clicks',
      (tester) async {
    tester.view.physicalSize = const Size(2200, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = ImportDatabase();
    final service = FirebaseService(database: db, auth: ImportAuth());
    final original =
        project('2262248', r'C:\Clientes\Mesaro', r'C:\Desktop\Orquinare.xlsm');
    const path = 'users/owner/projects/2262248';
    db.documents[path] = original.toJson();
    final horizontal = ScrollController(), vertical = ScrollController();
    addTearDown(horizontal.dispose);
    addTearDown(vertical.dispose);
    final expanded = <String>{};
    var selections = 0, toggles = 0, historyLoads = 0;
    String? openedRequest;
    TimeLog saved(String id, String target, String description,
            {bool registered = true}) =>
        TimeLog(
            id: id,
            targetId: target,
            date: DateTime(2026, 9, 2),
            startTime: '08:00',
            endTime: '10:00',
            durationFormatted: '02:00',
            isRegistered: registered,
            description: description);
    late StateSetter update;
    original.subTasks = [
      TaskModel(
          subId: '2',
          stage: 'Work',
          status: 'TRAB',
          startDate: DateTime(2026, 11, 1),
          estimatedHours: '08:00',
          hourType: 'Hs Cobradas')
    ];
    await tester.pumpWidget(StatefulBuilder(builder: (context, rebuild) {
      update = rebuild;
      return MaterialApp(
          // Keep the test font's wide glyphs inside the legacy table headers.
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(.5)),
              child: child!),
          home: Scaffold(
              body: TabelaProjetosWidget(
            projects: [original],
            statusList: const ['INI_PRO', 'TRAB'],
            expandedProjectIds: expanded,
            selectedTargetId: null,
            timeLogs: [],
            onLoadWorkHistory: (projectId, targetId) async {
              historyLoads++;
              expect(projectId, '2262248');
              expect(targetId, '2262248_2');
              return [
                saved('a', '2262248_2', 'Atendimento de setembro'),
                saved('b', '2262248_3', 'Outro trabalho'),
                saved('c', '999_2', 'Outro projeto'),
                saved('d', '2262248_2', 'Rascunho', registered: false)
              ];
            },
            activeTimerTargetId: null,
            activeStartTime: DateTime(2026, 11, 25, 8),
            timerState: TimerState.stopped,
            secondsElapsed: 0,
            showPostStopButton: false,
            horizontalController: horizontal,
            verticalController: vertical,
            onSelectTarget: (_) {
              selections++;
            },
            onToggleExpand: (id) {
              toggles++;
              update(() {
                if (!expanded.add(id)) expanded.remove(id);
              });
            },
            onEditProject: (_) {},
            onDeleteProject: (_) {},
            onAddSubTask: (_) {},
            onProjectStatusChanged: (_, __) async {},
            onSubTaskStatusChanged: (_, __) {},
            onEditSubTask: (_, __) {},
            onDeleteSubTask: (_, __) {},
            onStartTimer: (_) {},
            onPauseTimer: () {},
            onStopTimer: () {},
            onDiscardTimer: () {},
            onManualTime: (_) {},
            onEditLog: (_) {},
            onDeleteLog: (_) {},
            onRegisterLog: (_) {},
            onMarkTaskCompleted: (_) {},
            formatDuration: (_) => '00:00',
            firebaseService: service,
            onOpenEdeskRequest: (request) async => openedRequest = request,
          )));
    }));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Work'), findsNothing);
    await tester.tap(find.text('MESARO').first);
    await tester.pump();
    expect(find.text('Work'), findsOneWidget);
    expect(toggles, 1);
    expect(selections, 1);
    await tester.tap(find.text('Work'));
    await tester.pump();
    expect(toggles, 1);
    expect(selections, 2);
    expect(find.text('Atendimento de setembro'), findsOneWidget);
    expect(find.text('Outro trabalho'), findsNothing);
    expect(find.text('Outro projeto'), findsNothing);
    expect(find.text('Rascunho'), findsNothing);
    expect(find.text('02/09/2026'), findsOneWidget);
    expect(historyLoads, 1);
    await tester.tap(find.text('Work'));
    await tester.pump();
    expect(find.text('Atendimento de setembro'), findsNothing);
    expect(historyLoads, 1);
    await tester.tap(find.text('MESARO').first);
    await tester.pump();
    expect(find.text('Work'), findsNothing);
    expect(toggles, 2);
    await tester.tap(find.byTooltip('Abrir no E-Desk').first);
    await tester.pump();
    expect(toggles, 2);
    expect(find.text('Work'), findsNothing);
    expect(openedRequest, original.id);
    await tester.tap(find.text('MESARO').first);
    await tester.pump();
    expect(toggles, 3);
    expect(find.text('Work'), findsOneWidget);
    final before = toggles;
    await tester.tap(find.byType(DropdownButton<String>).first);
    await tester.pump();
    expect(toggles, before);
    await tester.pumpWidget(const SizedBox());
  });
}
