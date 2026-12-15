import 'project_table_viewport.dart';
import 'dart:convert';
import '../../../data/services/edesk_project_link.dart';
import '../../../data/services/edesk_request_opener.dart';
import '../../projects/dialogs/checklist_dates_button.dart';
import '../../projects/dialogs/checklist_hours_button.dart';
import '../../../data/services/project_link_edit.dart';
import 'package:gerenciador_horas/core/theme/app_visuals.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart' show Firebase;
import '../../../core/config/pilot_feature_access.dart';
import '../../projects/widgets/project_actions_pilot.dart';
import '../../zendesk/zendesk_dialog.dart';
import '../../edesk/work_audit_dialog.dart';
import '../../edesk/adv_work_dialog.dart';
import '../../edesk/finish_work_dialog.dart';
import '../../projects/dialogs/spreadsheet_phase_send_dialog.dart';
import '../../projects/dialogs/project_spreadsheet_dialog.dart';
import '../../projects/dialogs/project_documents_dialog.dart';
import 'package:gerenciador_horas/features/project_emails/project_email_modal.dart';
import 'package:gerenciador_horas/core/theme/app_appearance.dart';
import 'package:gerenciador_horas/core/theme/app_palette.dart';
import 'package:gerenciador_horas/core/theme/arctic_ruby_colors.dart';
import '../../projects/widgets/edesk_phase_send_button.dart';
import 'dart:async';
import 'package:gerenciador_horas/core/platform/local_files.dart';
import 'package:gerenciador_horas/data/services/project_file_service.dart';
import 'package:gerenciador_horas/data/services/browser_local_files_service.dart';
import '../../projects/widgets/project_reference_field.dart';
import '../../projects/widgets/local_file_setup_dialog.dart';
import 'package:gerenciador_horas/core/config/web_config.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../domain/models/project_hours_summary.dart';
import '../../../domain/models/work_duration.dart';
import 'package:flutter/services.dart';
import 'package:gerenciador_horas/data/services/edesk_service.dart';
import 'package:gerenciador_horas/data/services/firebase_service.dart';
import 'package:gerenciador_horas/data/services/project_storage_service.dart';
import 'package:gerenciador_horas/domain/models/dashboard_models.dart';
import 'package:gerenciador_horas/domain/models/checklist_format_model.dart';
import 'package:gerenciador_horas/domain/models/project_model.dart';
import 'package:gerenciador_horas/core/theme/cores_app.dart';
import 'package:gerenciador_horas/features/dashboard/comentario/comentario_modal.dart';
import 'package:gerenciador_horas/features/projects/widgets/project_storage_files_dialog.dart';

// Draw the envelope without a font glyph so cached icon fonts cannot hide it.

part 'project_table/project_table_cells.dart';
part 'project_table/project_table_information.dart';
part 'project_table/project_table_checklist.dart';
part 'project_table/project_table_work_editor.dart';
part 'project_table/project_work_editor_session.dart';
part 'project_table/project_work_editor_workspace.dart';
part 'project_table/project_work_editor_references.dart';
part 'project_table/project_work_editor_phase_actions.dart';
part 'project_table/project_work_editor_stages.dart';
part 'project_table/project_work_editor_footer.dart';
part 'project_table/project_table_rows.dart';
part 'project_table/project_table_records.dart';
part 'project_table/project_work_history.dart';
part 'project_table/project_table_actions.dart';
part 'project_table/project_hours_input_formatter.dart';
part 'project_table/project_email_icon_painter.dart';

class TabelaProjetosWidget extends StatefulWidget {
  final List<ProjectModel> projects;
  final List<ProjectModel>? auditProjects;
  final List<String> statusList;
  final Set<String> expandedProjectIds;
  final String? selectedTargetId;
  final List<String> idsEmAlerta;

  final List<TimeLog> timeLogs;
  final Future<List<TimeLog>> Function(String projectId, String targetId)?
      onLoadWorkHistory;
  final Future<void> Function(String request)? onOpenEdeskRequest;
  final String? activeTimerTargetId;
  final DateTime? activeStartTime;
  final TimerState timerState;
  final int secondsElapsed;
  final bool showPostStopButton;

  final ScrollController horizontalController;
  final ScrollController verticalController;

  final ValueChanged<String> onSelectTarget;
  final ValueChanged<String> onToggleExpand;

  final ValueChanged<ProjectModel> onEditProject;
  final ValueChanged<ProjectModel> onDeleteProject;
  final ValueChanged<ProjectModel> onAddSubTask;

  final Future<void> Function(ProjectModel, String) onProjectStatusChanged;
  final void Function(TaskModel, String) onSubTaskStatusChanged;

  final void Function(ProjectModel, TaskModel) onEditSubTask;
  final void Function(ProjectModel, TaskModel) onDeleteSubTask;

  final ValueChanged<String> onStartTimer;
  final VoidCallback onPauseTimer;
  final VoidCallback onStopTimer;
  final VoidCallback? onDiscardTimer;
  final ValueChanged<String> onManualTime;

  final ValueChanged<TimeLog> onEditLog;
  final ValueChanged<TimeLog> onDeleteLog;
  final ValueChanged<TimeLog> onRegisterLog;
  final ValueChanged<TaskModel> onMarkTaskCompleted;

  final String Function(int) formatDuration;
  final FirebaseService firebaseService;
  final GlobalKey? selectedWorkKey;

  const TabelaProjetosWidget({
    super.key,
    this.selectedWorkKey,
    required this.projects,
    this.auditProjects,
    required this.statusList,
    required this.expandedProjectIds,
    required this.selectedTargetId,
    this.idsEmAlerta = const [],
    required this.timeLogs,
    this.onLoadWorkHistory,
    this.onOpenEdeskRequest,
    required this.activeTimerTargetId,
    required this.activeStartTime,
    required this.timerState,
    required this.secondsElapsed,
    required this.showPostStopButton,
    required this.horizontalController,
    required this.verticalController,
    required this.onSelectTarget,
    required this.onToggleExpand,
    required this.onEditProject,
    required this.onDeleteProject,
    required this.onAddSubTask,
    required this.onProjectStatusChanged,
    required this.onSubTaskStatusChanged,
    required this.onEditSubTask,
    required this.onDeleteSubTask,
    required this.onStartTimer,
    required this.onPauseTimer,
    required this.onStopTimer,
    this.onDiscardTimer,
    required this.onManualTime,
    required this.onEditLog,
    required this.onDeleteLog,
    required this.onRegisterLog,
    required this.onMarkTaskCompleted,
    required this.formatDuration,
    required this.firebaseService,
  });

  @override
  State<TabelaProjetosWidget> createState() => _TabelaProjetosWidgetState();
}

class _TabelaProjetosWidgetState extends State<TabelaProjetosWidget> {
  void _updateTableState(VoidCallback update) => setState(update);

  final Map<String, TextEditingController> _inlineControllers = {};
  final Map<String, TextEditingController> _logCommentControllers = {};

  late List<TimeLog> _localTimeLogs;
  final Set<String> _expandedWorkIds = {};
  String? _openingEdeskProject;
  final Set<String> _loadingWorkIds = {};
  final Map<String, List<TimeLog>> _workHistory = {};
  final Map<String, String> _workHistoryErrors = {};

  final List<String> _tiposHsOpcoes = const [
    'Hs Cobradas',
    'Hs Investimento',
    'Hs Não Cobradas',
    'Hs Internas',
    'Outras',
    'Hs Não Informadas',
  ];

  @override
  void initState() {
    super.initState();
    _localTimeLogs = List.from(widget.timeLogs);
  }

  @override
  void didUpdateWidget(covariant TabelaProjetosWidget oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.timeLogs != oldWidget.timeLogs) {
      _localTimeLogs = List.from(widget.timeLogs);
    }
  }

  @override
  void dispose() {
    for (final controller in _inlineControllers.values) {
      controller.dispose();
    }

    for (final controller in _logCommentControllers.values) {
      controller.dispose();
    }

    super.dispose();
  }

  TextEditingController _getInlineController(ProjectModel project) {
    if (!_inlineControllers.containsKey(project.id)) {
      _inlineControllers[project.id] = TextEditingController(
        text: project.observacao ?? '',
      );
    } else {
      final controller = _inlineControllers[project.id]!;

      if (controller.text != (project.observacao ?? '')) {
        controller.text = project.observacao ?? '';
      }
    }

    return _inlineControllers[project.id]!;
  }

  TextEditingController _getLogCommentController(TimeLog log) {
    final key =
        '${log.targetId}_${log.date.toIso8601String()}_${log.startTime}';

    if (!_logCommentControllers.containsKey(key)) {
      _logCommentControllers[key] = TextEditingController(
        text: log.description ?? '',
      );
    } else {
      final controller = _logCommentControllers[key]!;

      if (controller.text != (log.description ?? '')) {
        controller.text = log.description ?? '';
      }
    }

    return _logCommentControllers[key]!;
  }

  void _handleRegisterLog(TimeLog log) {
    setState(() {
      log.isRegistered = true;
    });

    widget.onRegisterLog(log);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          'Tempo cadastrado e contabilizado com sucesso!',
        ),
        backgroundColor: CoresApp.sucesso,
      ),
    );
  }

  // Abre a Informação Útil do projeto sem ocupar uma coluna fixa na tabela.

  double checklistProgress(
    List<Map<String, dynamic>> checklist,
  ) {
    if (checklist.isEmpty) return 0;

    final completed =
        checklist.where((item) => item['completed'] == true).length;

    return completed / checklist.length;
  }

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    final rows = _generateRows(widget.projects);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: CoresDashboard.tabelaFundo,
        borderRadius: BorderRadius.circular(
          TamanhosApp.raioTabela,
        ),
        border: Border.all(
          color: CoresDashboard.tabelaBorda,
          width: TamanhosApp.espessuraBorda,
        ),
        boxShadow: AppVisuals.shadows,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 1,
            decoration: BoxDecoration(
              color: AppVisuals.divider,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(
                  TamanhosApp.raioTabela,
                ),
              ),
            ),
          ),
          ProjectTableViewport(
            child: DataTable(
              showCheckboxColumn: false,
              columnSpacing: 16.0,
              horizontalMargin: 16.0,
              headingRowHeight: 32,
              dataRowMinHeight: 32,
              dataRowMaxHeight: 40,
              dividerThickness: 0.35,
              headingRowColor: WidgetStateProperty.all(
                CoresDashboard.tabelaCabecalho,
              ),
              dataRowColor: WidgetStateProperty.resolveWith(
                (states) {
                  if (states.contains(
                    WidgetState.hovered,
                  )) {
                    return CoresDashboard.tabelaHover;
                  }

                  return null;
                },
              ),
              columns: [
                DataColumn(
                  label: _buildTableHeader('ID'),
                ),
                DataColumn(
                  label: _buildTableHeader('Nº'),
                ),
                DataColumn(
                  label: _buildTableHeader('Cliente'),
                ),
                DataColumn(
                  label: _buildTableHeader('Tipo de Serviço'),
                ),
                DataColumn(
                  label: _buildTableHeader('Etapa / Ações'),
                ),
                DataColumn(
                  label: _buildTableHeader('Status'),
                ),
                DataColumn(
                  label: _buildTableHeader('Data Início / Fim'),
                ),
                DataColumn(
                  label: _buildTableHeader('Hs Estimadas'),
                ),
                DataColumn(label: _buildTableHeader('Restante')),
                DataColumn(
                  label: _buildTableHeader('Líder Prj'),
                ),
                DataColumn(
                  label: _buildTableHeader('Tipo HS'),
                ),
              ],
              rows: rows,
            ),
          ),
        ],
      ),
    );
  }
}
