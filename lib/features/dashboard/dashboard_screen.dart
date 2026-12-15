import '../../domain/models/dashboard_alert_preferences.dart';
import '../project_hours/hours_central_button.dart';
import '../project_deadlines/deadline_central.dart';
import '../../data/services/dashboard_alert_preferences_store.dart';
import 'dialogs/dashboard_alert_preferences_dialog.dart';
import 'dialogs/external_comment_date_dialog.dart';
import '../reminders/personal_reminders.dart';
import 'dialogs/stop_timer_review_dialog.dart';
import '../edesk/internal_ns_dialog.dart';
import '../projects/widgets/project_toolbar_actions.dart';
import '../comment_queue/comment_queue_dialog.dart';
import '../../core/platform/jarvis_launch.dart';
import '../jarvis/jarvis_request.dart';
import '../jarvis/jarvis_review.dart';
import '../project_emails/project_email_modal.dart';
import 'package:gerenciador_horas/shared/widgets/recovery_error.dart';
import 'package:gerenciador_horas/domain/models/work_duration.dart';
import 'package:gerenciador_horas/core/platform/local_user_state.dart';
import 'package:gerenciador_horas/core/theme/app_visuals.dart';
import 'package:gerenciador_horas/core/theme/app_appearance.dart';
import 'package:gerenciador_horas/core/theme/app_palette.dart';
import 'package:gerenciador_horas/data/services/project_update_service.dart';
import 'package:gerenciador_horas/data/services/project_status_update.dart';
import '../projects/dialogs/project_archive_dialog.dart';
import 'widgets/dashboard_alerts_modal.dart';
import '../../core/config/pilot_feature_access.dart';
import '../edesk/work_audit_dialog.dart';
import '../edesk/received_work_dialog.dart';
import '../../domain/models/deadline_alert.dart';
import 'comentario/comentario_modal.dart';
import 'package:gerenciador_horas/core/platform/timer_session_storage.dart';
import 'package:gerenciador_horas/domain/models/timer_session.dart';
import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:gerenciador_horas/core/theme/cores_app.dart';
import 'package:gerenciador_horas/data/services/firebase_service.dart';
import 'package:gerenciador_horas/data/services/time_log_store.dart';
import 'package:gerenciador_horas/domain/models/dashboard_models.dart';
import 'package:gerenciador_horas/features/dashboard/dashboard_filters.dart';
import '../comment_queue/holiday_notice_dialog.dart';
import 'package:gerenciador_horas/domain/models/project_model.dart';
import 'package:gerenciador_horas/domain/models/work_format_model.dart';

import 'widgets/dashboard_alerts_strip.dart';
import 'package:gerenciador_horas/features/dashboard/widgets/controle_projetos_widget.dart';
import 'package:gerenciador_horas/features/dashboard/widgets/grafico_horas_widget.dart';
import 'widgets/monthly_hours_chart.dart';
import 'package:gerenciador_horas/features/dashboard/widgets/progresso_projeto_widget.dart';
import 'package:gerenciador_horas/features/dashboard/widgets/tabela_projetos_widget.dart';

import 'package:gerenciador_horas/features/projects/dialogs/project_form_dialog.dart';
import 'package:gerenciador_horas/shared/widgets/cabecalho.dart';

// As partes compartilham o estado privado desta biblioteca; cada uma concentra
// uma responsabilidade, mantendo aqui o ciclo de vida e a composi??o da tela.
part 'parts/dashboard_assistant.dart';
part 'parts/dashboard_alerts.dart';
part 'parts/dashboard_data.dart';
part 'parts/dashboard_timer.dart';
part 'parts/dashboard_time_values.dart';
part 'parts/dashboard_daily_hours.dart';
part 'parts/dashboard_date_selection.dart';
part 'parts/dashboard_task_editor.dart';
part 'parts/dashboard_time_entry.dart';
part 'parts/dashboard_project_deletion.dart';
part 'parts/dashboard_project_creation.dart';
part 'parts/dashboard_project_filters.dart';
part 'parts/dashboard_header.dart';
part 'parts/dashboard_panels.dart';
part 'parts/dashboard_project_actions.dart';
part 'parts/dashboard_shared_ui.dart';

/// Tela de projetos, indicadores de horas e alertas do usu?rio conectado.
class DashboardScreen extends StatefulWidget {
  final int selectedIndex;
  final int entryVersion;
  final ValueChanged<int> onSelectTab;
  final List<WorkFormat> workFormats;
  final ValueChanged<ProjectModel>? onProjectCompleted;
  final TimeLogStore timeLogStore;

  const DashboardScreen({
    super.key,
    required this.selectedIndex,
    this.entryVersion = 0,
    required this.onSelectTab,
    required this.workFormats,
    required this.timeLogStore,
    this.onProjectCompleted,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

// Mant?m a propriedade do estado, dos listeners e dos controladores da tela.
class _DashboardScreenState extends State<DashboardScreen> {
  // As partes passam pelo override de setState para persistir os filtros.
  void _updateDashboardState(VoidCallback update) => setState(update);

  final DashboardFilters _filters = DashboardFilters();
  String? _filterOwner;
  String _lastFilterState = '';
  Map<String, dynamic> get _personalFilters => _filters.toJson();
  // Restaura somente as prefer?ncias locais da conta atual.
  void _restorePersonalFilters() {
    _filterOwner = FirebaseAuth.instance.currentUser?.uid;
    final filters = LocalUserState.read(_filterOwner, 'filters.dashboard');
    if (filters == null) return;
    _filters.restore(filters, _statusList);
    _lastFilterState = jsonEncode(_personalFilters);
  }

  // Evita gravar prefer?ncias de outra conta e regravar filtros sem mudan?as.
  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    if (_filterOwner == null ||
        FirebaseAuth.instance.currentUser?.uid != _filterOwner) return;
    final encoded = jsonEncode(_personalFilters);
    if (encoded == _lastFilterState) return;
    _lastFilterState = encoded;
    LocalUserState.write(_filterOwner, 'filters.dashboard', _personalFilters);
  }

  void _clearPersonalFilters() => setState(_filters.clear);

  // Publica??es confirmadas atualizam os alertas sem recarregar a tela.
  StreamSubscription<({String uid, String projectId})>? _commentPublications;
  // Invalida leituras ass?ncronas de alertas anteriores ? atualiza??o atual.
  int _updateCheckGeneration = 0;
  final Set<String> _updatingProjectStatuses = {};
  bool _updateDialogOpen = false;
  final _alertsKey = GlobalKey();
  final _alertWorkKey = GlobalKey();
  List<PendingProjectUpdate> _pendingCommentAlerts = [];
  bool _commentAlertsUnavailable = false;
  DashboardAlertPreferences _alertPreferences =
      const DashboardAlertPreferences();
  Future<void> _alertPreferencesReady = Future.value();
  bool _alertPreferencesLoaded = false;
  // Impede uma leitura antiga de sobrescrever uma prefer?ncia rec?m-editada.
  int _alertPreferencesRevision = 0;

  final Set<String> _expandedProjectIds = {};

  bool _showPostStopButton = false;
  bool _isLoadingProjects = true;

  final ScrollController _verticalTableScroll = ScrollController();
  final ScrollController _horizontalTableScroll = ScrollController();

  String? _selectedTargetId;

  final List<String> _statusList = [
    'INI_PRO',
    'TRAB',
    'EA',
    'TRAB_STOP',
    'TRAB_FIM',
  ];

  List<ProjectModel> _projects = [];
  int? _completedProjectCount;
  List<WorkFormat> _workFormatsFirebase = [];

  final FirebaseService _firebaseService = FirebaseService();

  // O store compartilhado ? a fonte dos apontamentos; n?o cria outra c?pia.
  List<TimeLog> get _timeLogs => widget.timeLogStore.logs;

  String? _activeTimerTargetId;
  DateTime? _activeStartTime;

  // Momento em que o segmento atual de trabalho começou.
  //
  // Exemplo:
  // 14:00 começa
  // 15:00 pausa
  // 15:30 retoma
  // 16:00 para
  //
  // O primeiro segmento é 14:00 -> 15:00.
  // O segundo é 15:30 -> 16:00.
  DateTime? _segmentStartTime;

  // Soma dos trechos anteriores, excluindo o tempo em pausa.
  int _accumulatedWorkedSeconds = 0;

  TimerState _timerState = TimerState.stopped;

  Timer? _timer;
  bool _timerRestored = false;
  bool _stoppingTimer = false;
  int _secondsElapsed = 0;

  @override
  void initState() {
    super.initState();

    _commentPublications = ProjectUpdateService.publications.listen((event) {
      if (!mounted || FirebaseAuth.instance.currentUser?.uid != event.uid) {
        return;
      }
      // Desconsidera consultas iniciadas antes desta publica??o confirmada.
      _updateCheckGeneration++;
      setState(() => _pendingCommentAlerts
          .removeWhere((alert) => alert.project.id.trim() == event.projectId));
    });
    // Restaura prefer?ncias e escuta os apontamentos antes de carregar os dados.
    _alertPreferencesReady = _restoreAlertPreferences();
    _restorePersonalFilters();
    widget.timeLogStore.addListener(_onTimeLogsChanged);

    _loadDataFromFirebase(
            showLoader: true, checkCommentUpdates: !hasJarvisRequest())
        .then((_) => _handleJarvisLaunch());
  }

  @override
  void didUpdateWidget(covariant DashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Transfere a escuta se o componente receber uma nova inst?ncia do store.
    if (oldWidget.timeLogStore != widget.timeLogStore) {
      oldWidget.timeLogStore.removeListener(_onTimeLogsChanged);
      widget.timeLogStore.addListener(_onTimeLogsChanged);
    }
    if (widget.selectedIndex == 0 &&
        (oldWidget.selectedIndex != 0 ||
            oldWidget.entryVersion != widget.entryVersion)) {
      _loadDataFromFirebase(checkCommentUpdates: true);
    }
  }

  void _onTimeLogsChanged() {
    if (mounted && context.mounted) setState(() {});
  }

  @override
  void dispose() {
    // Libera apenas os recursos pertencentes a esta tela.
    _timer?.cancel();
    _commentPublications?.cancel();
    widget.timeLogStore.removeListener(_onTimeLogsChanged);

    _verticalTableScroll.dispose();
    _horizontalTableScroll.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    final filteredProjects = _buildFilteredProjects();

    final activeProject = _getActiveProject();

    final dailyHoursPoints = _buildDailyHoursPoints();

    final totalProjects = _projects.length;

    final activeProjects = _projects
        .where(
          (p) => p.status != 'TRAB_FIM' && p.status != 'TRAB_STOP',
        )
        .length;

    final pausedProjects = _projects
        .where(
          (p) => p.status == 'TRAB_STOP',
        )
        .length;

    final completedProjects = _completedProjectCount;

    // O indicador de horas considera apenas apontamentos j? registrados.
    final totalRegisteredMinutes = _timeLogs
        .where(
          (log) => log.isRegistered,
        )
        .fold<int>(
          0,
          (total, log) => total + WorkDuration.minutes(log),
        );

    final totalHours = _formatHours(
      totalRegisteredMinutes / 60.0,
    );

    // Comp?e os pain?is existentes; cada parte mant?m seus callbacks originais.
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(68),
        child: Cabecalho(
          selectedIndex: widget.selectedIndex,
          onSelectTab: widget.onSelectTab,
          searchQuery: _filters.busca,
          onSearchChanged: (value) {
            setState(() {
              _filters.busca = value;
            });
          },
          userName: '',
        ),
      ),
      body: _isLoadingProjects
          ? _buildLoadingState()
          : SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  16,
                  12,
                  16,
                  24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildDashboardHeader(
                      activeProjects: activeProjects,
                      totalProjects: totalProjects,
                      pausedProjects: pausedProjects,
                      completedProjects: completedProjects,
                      totalHours: totalHours,
                    ),
                    const SizedBox(
                      height: 14,
                    ),
                    _buildTopDashboardPanels(
                      activeProject: activeProject,
                      dailyHoursPoints: dailyHoursPoints,
                    ),
                    const SizedBox(
                      height: 16,
                    ),
                    _buildProjectsTable(
                      filteredProjects,
                    ),
                    const SizedBox(
                      height: 16,
                    ),
                    _buildAlerts(),
                  ],
                ),
              ),
            ),
    );
  }
}
