import '../features/reminders/personal_reminders.dart';
import '../core/theme/app_background.dart';
import 'dart:async';
import '../features/admin/account_access_controller.dart';
import '../features/admin/usage_recorder.dart';
import '../shared/widgets/cabecalho.dart';
import '../core/platform/pilot_route.dart';
import '../features/assistant/beta_access.dart';
import '../features/assistant/beta_assistant.dart';
import '../features/edesk/adv_work_dialog.dart';
import '../features/edesk/adv_project_picker.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:gerenciador_horas/domain/models/work_format_model.dart';
import 'package:gerenciador_horas/data/services/time_log_store.dart';
import 'package:gerenciador_horas/data/services/firebase_service.dart';

import 'package:gerenciador_horas/features/dashboard/dashboard_screen.dart';
import 'package:gerenciador_horas/features/tasks/tarefas_executadas_screen.dart';

import 'package:gerenciador_horas/features/metrics/metrics_screen.dart'
    as metrics;

import 'package:gerenciador_horas/features/completed_projects/completed_projects_screen.dart'
    as completed;

import 'package:gerenciador_horas/features/orientations/orientacao_screen.dart';
import 'package:gerenciador_horas/features/work_formats/work_formats_screen.dart';
import 'package:gerenciador_horas/features/checklist_formats/checklist_formats_screen.dart';
import 'package:gerenciador_horas/features/solicitacoes/solicitacoes_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  final FirebaseService _firebaseService = FirebaseService();

  static const _modules = [
    'projects',
    'formats',
    'metrics',
    'completed',
    'orientations',
    'hours',
    'checklists',
    'requests'
  ];
  void _accessChanged() {
    if (mounted) setState(() {});
  }

  Widget _moduleScreen(int index, Widget screen) {
    final access = AccountAccessController.instance;
    if (access.allows(_modules[index])) return screen;
    return Scaffold(
        appBar: Cabecalho(
            selectedIndex: _selectedIndex,
            onSelectTab: _onSelectTab,
            searchQuery: '',
            onSearchChanged: (_) {},
            userName: _userName),
        body: const Center(
            child: Text('Este módulo não foi liberado para sua conta.')));
  }

  int _selectedIndex = 0;
  int _dashboardEntryVersion = 0;
  final Set<int> _visitedTabs = {0};

  final TimeLogStore _timeLogStore = TimeLogStore();
  final _betaTasksKey = GlobalKey<TarefasScreenState>();

  List<WorkFormat> _workFormats = [];

  bool _isLoadingFormats = true;

  String _userName = 'Usuário';

  @override
  void initState() {
    super.initState();

    final account = FirebaseAuth.instance.currentUser;
    if (redirectPilotAccount(uid: account?.uid, email: account?.email)) return;

    AccountAccessController.instance.addListener(_accessChanged);
    unawaited(UsageRecorder.instance.registerSession());
    _loadUserData();
    _loadWorkFormats();
  }

  // ============================================================
  // CARREGAR USUÁRIO
  // ============================================================

  void _loadUserData() {
    final user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      if (user.displayName != null && user.displayName!.isNotEmpty) {
        _userName = user.displayName!;
      } else if (user.email != null && user.email!.isNotEmpty) {
        _userName = user.email!.split('@').first;
      }
    }
  }

  // ============================================================
  // CARREGAR MODELOS DE TRABALHO
  // ============================================================

  Future<void> _loadWorkFormats() async {
    try {
      final formats = await _firebaseService.getWorkFormats();

      if (mounted) {
        setState(() {
          _workFormats = formats;
          _isLoadingFormats = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingFormats = false;
        });
      }
    }
  }

  // ============================================================
  // NAVEGAÇÃO
  // ============================================================

  void _onSelectTab(int index) {
    if (index < 0 || index > 7) {
      return;
    }

    if (!AccountAccessController.instance.allows(_modules[index])) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Módulo sem acesso. Consulte o administrador.')));
      return;
    }
    unawaited(UsageRecorder.instance.record(_modules[index], 'screen_open'));
    if (index != 5) unawaited(_timeLogStore.setHistoryPeriod(null, null));

    // Sempre que voltar para o Dashboard,
    // atualizamos os modelos de trabalho.
    if (index == 0) {
      _loadWorkFormats();
    }

    setState(() {
      _selectedIndex = index;
      if (index == 0) _dashboardEntryVersion++;
      _visitedTabs.add(index);
    });
  }

  // ============================================================
  // FUNDO GLOBAL
  // ============================================================

  Widget _buildGlobalBackground({
    required Widget child,
  }) {
    return AppBackground(
      child: Theme(
        data: Theme.of(context)
            .copyWith(scaffoldBackgroundColor: Colors.transparent),
        child: child,
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    if (_isLoadingFormats) {
      return _buildGlobalBackground(
        child: const Scaffold(
          backgroundColor: Colors.transparent,
          body: Center(
            child: CircularProgressIndicator(),
          ),
        ),
      );
    }

    // ==========================================================
    // TELAS
    // ==========================================================

    final List<Widget> screens = <Widget>[
      // --------------------------------------------------------
      // 0 - DASHBOARD
      // --------------------------------------------------------

      DashboardScreen(
        entryVersion: _dashboardEntryVersion,
        selectedIndex: _selectedIndex,
        onSelectTab: _onSelectTab,
        workFormats: _workFormats,
        timeLogStore: _timeLogStore,
      ),

      // --------------------------------------------------------
      // 1 - MODELOS / TRABALHOS
      // --------------------------------------------------------

      WorkFormatsScreen(
        selectedIndex: _selectedIndex,
        onSelectTab: _onSelectTab,
        userName: _userName,
      ),

      // --------------------------------------------------------
      // 2 - MÉTRICAS
      // --------------------------------------------------------

      metrics.MetricsScreen(
        selectedIndex: _selectedIndex,
        onSelectTab: _onSelectTab,
        timeLogStore: _timeLogStore,
        userName: _userName,
      ),

      // --------------------------------------------------------
      // 3 - PROJETOS FINALIZADOS
      // --------------------------------------------------------

      completed.CompletedProjectsScreen(
        firebaseService: _firebaseService,
        selectedIndex: _selectedIndex,
        onSelectTab: _onSelectTab,
        userName: _userName,
      ),

      // --------------------------------------------------------
      // 4 - ORIENTAÇÕES
      // --------------------------------------------------------

      OrientacaoScreen(
        selectedIndex: _selectedIndex,
        onSelectTab: _onSelectTab,
        userName: _userName,
      ),

      // --------------------------------------------------------
      // 5 - TAREFAS EXECUTADAS
      // --------------------------------------------------------

      TarefasScreen(
        key: _betaTasksKey,
        selectedIndex: _selectedIndex,
        onSelectTab: _onSelectTab,
        timeLogStore: _timeLogStore,
        userName: _userName,
      ),

      // --------------------------------------------------------
      // 6 - MODELOS DE CHECK LIST
      // --------------------------------------------------------

      ChecklistFormatsScreen(
        selectedIndex: _selectedIndex,
        onSelectTab: _onSelectTab,
        timeLogStore: _timeLogStore,
        userName: _userName,
      ),

      // --------------------------------------------------------
      // 7 - SOLICITAÇÕES
      // --------------------------------------------------------

      SolicitacoesScreen(
        selectedIndex: _selectedIndex,
        onSelectTab: _onSelectTab,
        userName: _userName,
      ),
    ];

    // ==========================================================
    // ÍNDICE SEGURO
    // ==========================================================

    final int safeIndex =
        (_selectedIndex >= 0 && _selectedIndex < screens.length)
            ? _selectedIndex
            : 0;

    // ==========================================================
    // PÁGINA ATUAL COM FUNDO GLOBAL ÚNICO
    // ==========================================================

    final dashboardContent = _buildGlobalBackground(
      child: IndexedStack(
        index: safeIndex,
        children: [
          for (var index = 0; index < screens.length; index++)
            _visitedTabs.contains(index)
                ? _moduleScreen(index, screens[index])
                : const SizedBox.shrink(),
        ],
      ),
    );
    final user = FirebaseAuth.instance.currentUser;
    final tracked = Listener(
        onPointerDown: (_) => UsageRecorder.instance.touch(_modules[safeIndex]),
        child: dashboardContent);
    final content = user == null
        ? tracked
        : PersonalReminderHost(
            key: ValueKey('reminders/${user.uid}'),
            owner: user.uid,
            child: tracked);
    if (!BetaAccess.allows(uid: user?.uid, email: user?.email)) return content;
    return BetaAssistant(
        key: ValueKey('beta/${user!.uid}'),
        owner: user.uid,
        openAdv: () async {
          bool authorized() =>
              mounted && FirebaseAuth.instance.currentUser?.uid == user.uid;
          if (!authorized() || ModalRoute.of(context)?.isCurrent == false)
            return;
          final project =
              await showAdvProjectPicker(context, authorized: authorized);
          if (!authorized() || !context.mounted || project == null) return;
          await AdvWorkDialog.show(context, project);
        },
        loadDay: _timeLogStore.loadRegisteredDay,
        canNavigate: () => ModalRoute.of(context)?.isCurrent != false,
        openTasks: () {
          if (ModalRoute.of(context)?.isCurrent != false) _onSelectTab(5);
        },
        send: (logs) async {
          if (ModalRoute.of(context)?.isCurrent == false)
            throw StateError('Feche a edição aberta antes de enviar horas.');
          _onSelectTab(5);
          await WidgetsBinding.instance.endOfFrame;
          final tasks = _betaTasksKey.currentState;
          if (tasks == null)
            throw StateError('Não foi possível abrir Tarefas.');
          return tasks.sendForBeta(logs);
        },
        child: content);
  }

  @override
  void dispose() {
    AccountAccessController.instance.removeListener(_accessChanged);
    _timeLogStore.dispose();
    super.dispose();
  }
}
