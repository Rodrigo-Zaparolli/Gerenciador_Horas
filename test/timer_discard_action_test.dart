import 'package:flutter/material.dart';
import 'package:gerenciador_horas/features/dashboard/widgets/tabela_projetos_widget.dart';
import 'package:gerenciador_horas/features/projects/widgets/project_reference_field.dart';
import 'package:gerenciador_horas/domain/models/dashboard_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/data/services/firebase_service.dart';
import 'package:gerenciador_horas/data/services/project_link_edit.dart';
import 'package:gerenciador_horas/domain/models/project_model.dart';
import 'received_work_store_test.dart' show ImportAuth, ImportDatabase;

import 'project_link_edit_test.dart' show project;
void main() {
 for(final state in [TimerState.running,TimerState.paused]) {
 testWidgets('discard active execution without stopping review: $state', (tester) async {
    tester.view.physicalSize = const Size(2200, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final db = ImportDatabase();
    final service = FirebaseService(database: db, auth: ImportAuth());
    final original =
        project('2262248', r'C:\Clientes\Mesaro', r'C:\Desktop\Orquinare.xlsm');
    const path = 'users/owner/projects/2262248';
    db.documents[path] = original.toJson();
    final horizontal = ScrollController(), vertical = ScrollController();
    addTearDown(horizontal.dispose);
    addTearDown(vertical.dispose);
    var discarded=false,stopped=false;
    original.subTasks=[TaskModel(subId:'2',stage:'Work',status:'TRAB',startDate:DateTime(2026,11,1),estimatedHours:'08:00',hourType:'Hs Cobradas')];
    await tester.pumpWidget(MaterialApp(
        // Keep the test font's wide glyphs inside the legacy table headers.
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(.5)),
          child: child!),
        home: Scaffold(
            body: TabelaProjetosWidget(
      projects: [original],
      statusList: const ['INI_PRO', 'TRAB'],
      expandedProjectIds: {'2262248'},
      selectedTargetId: null,
      timeLogs: [],
      activeTimerTargetId: '2262248_2',
      activeStartTime: DateTime(2026,11,25,8),
      timerState: state,
      secondsElapsed: 0,
      showPostStopButton: false,
      horizontalController: horizontal,
      verticalController: vertical,
      onSelectTarget: (_) {},
      onToggleExpand: (_) {},
      onEditProject: (_) {},
      onDeleteProject: (_) {},
      onAddSubTask: (_) {},
      onProjectStatusChanged: (_, __) async {},
      onSubTaskStatusChanged: (_, __) {},
      onEditSubTask: (_, __) {},
      onDeleteSubTask: (_, __) {},
      onStartTimer: (_) {},
      onPauseTimer: () {},
      onStopTimer: () {stopped=true;},
      onDiscardTimer: () {discarded=true;},
      onManualTime: (_) {},
      onEditLog: (_) {},
      onDeleteLog: (_) {},
      onRegisterLog: (_) {},
      onMarkTaskCompleted: (_) {},
      formatDuration: (_) => '00:00',
      firebaseService: service,
    ))));
    await tester.pump(const Duration(milliseconds: 400));

    await tester.ensureVisible(find.byTooltip('Descartar Execu\u00e7\u00e3o Atual'));
    await tester.tap(find.byTooltip('Descartar Execu\u00e7\u00e3o Atual'));
    expect(discarded,isTrue);expect(stopped,isFalse);
    await tester.pumpWidget(const SizedBox());
 });
 }
}
