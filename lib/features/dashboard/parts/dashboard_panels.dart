part of '../dashboard_screen.dart';

/// Existing dashboard behavior; state and lifecycle remain owned by the screen.
extension _DashboardPanels on _DashboardScreenState {
  Widget _buildTopDashboardPanels({
    required ProjectModel activeProject,
    required List<DailyHoursPoint> dailyHoursPoints,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        AppAppearance.watch(context);
        final width = constraints.maxWidth;
        final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final panelHeight =
            (288 + (textScale - 1).clamp(0.0, 1.0) * 80).toDouble();

        if (width < 1000) {
          return Column(
            children: [
              _buildDashboardPanel(
                height: panelHeight,
                child: ControleProjetosWidget(
                  searchQuery: _filters.busca,
                  onSearchChanged: (value) =>
                      _updateDashboardState(() => _filters.busca = value),
                  onReset: _clearPersonalFilters,
                  agrupar: _filters.agrupar,
                  ordenarPrioridade: _filters.ordenarPrioridade,
                  somenteAtivos: _filters.somenteAtivos,
                  dataInicio: _filters.dataInicio,
                  dataFim: _filters.dataFim,
                  filtroAtivo: _filters.advanced.hasFilter ||
                      (_filters.tipoServico != null &&
                          _filters.tipoServico!.isNotEmpty) ||
                      _filters.projetos.isNotEmpty ||
                      _filters.dataInicio != null ||
                      _filters.dataFim != null ||
                      _filters.status != null ||
                      _filters.apenasAtivosCard,
                  expandedProjectIds: _expandedProjectIds,
                  onNewProject: _createNewProject,
                  onImportById: PilotFeatureAccess.allows(
                          uid: FirebaseAuth.instance.currentUser?.uid,
                          email: FirebaseAuth.instance.currentUser?.email)
                      ? _importWorkById
                      : null,
                  onSynchronize: () {
                    _loadDataFromFirebase(
                      showLoader: false,
                    );
                  },
                  onFilter: () {},
                  onManual: () {
                    final target = _selectedTargetId ??
                        (_projects.isNotEmpty ? _projects.first.id : 'Geral');

                    _showManualTimeDialog(target);
                  },
                  onStart: () {
                    final target = _selectedTargetId ??
                        (_projects.isNotEmpty ? _projects.first.id : null);

                    if (target != null) {
                      _startTimer(target);
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: const Text(
                            'Selecione um trabalho na tabela para iniciar!',
                          ),
                          backgroundColor: CoresApp.aviso,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      );
                    }
                  },
                  onPause: _pauseTimer,
                  onStop: _stopTimer,
                  onAgruparChanged: (value) {
                    _updateDashboardState(() {
                      _filters.agrupar = value ?? false;
                    });
                  },
                  onOrdenarPrioridadeChanged: (value) {
                    _updateDashboardState(() {
                      _filters.ordenarPrioridade = value ?? false;
                    });
                  },
                  onSomenteAtivosChanged: (value) {
                    _updateDashboardState(() {
                      _filters.somenteAtivos = value ?? false;
                    });
                  },
                  filtroProjetos: _filters.projetos,
                  tipoServicoSelecionado: _filters.tipoServico ?? '',
                  onFiltroProjetosChanged: (String? value) {
                    _updateDashboardState(() {
                      _filters.projetos = value ?? '';
                    });
                  },
                  onTipoServicoChanged: (String? value) {
                    _updateDashboardState(() {
                      _filters.tipoServico = value;
                    });
                  },
                  tiposServicoOpcoes: _getServiceTypeNames(),
                  onDataInicioChanged: (DateTime? value) {
                    _updateDashboardState(() {
                      _filters.dataInicio = value;
                    });
                  },
                  onDataFimChanged: (DateTime? value) {
                    _updateDashboardState(() {
                      _filters.dataFim = value;
                    });
                  },
                ),
              ),
              const SizedBox(height: 12),
              _buildDashboardPanel(
                height: panelHeight,
                child: ProgressoProjetoWidget(
                  activeProject: activeProject,
                  timeLogs: _timeLogs,
                  parseTimeToHours: _parseTimeToHours,
                  formatHours: _formatHours,
                  formatDateShort: _formatDateShort,
                ),
              ),
              const SizedBox(height: 12),
              _buildDashboardPanel(
                height: panelHeight,
                child: MonthlyHoursChart(
                  logs: _timeLogs,
                  points: dailyHoursPoints,
                  formatHours: _formatHours,
                  onDayTap: _abrirHorasDoDia,
                ),
              ),
            ],
          );
        }

        return SizedBox(
          height: panelHeight,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ========================================================
              // CONTROLE DE PROJETOS
              // ========================================================

              Expanded(
                flex: 3,
                child: _buildDashboardPanel(
                  height: panelHeight,
                  child: ControleProjetosWidget(
                    searchQuery: _filters.busca,
                    onSearchChanged: (value) =>
                        _updateDashboardState(() => _filters.busca = value),
                    onReset: _clearPersonalFilters,
                    agrupar: _filters.agrupar,
                    ordenarPrioridade: _filters.ordenarPrioridade,
                    somenteAtivos: _filters.somenteAtivos,
                    dataInicio: _filters.dataInicio,
                    dataFim: _filters.dataFim,
                    filtroAtivo: _filters.advanced.hasFilter ||
                        (_filters.tipoServico != null &&
                            _filters.tipoServico!.isNotEmpty) ||
                        _filters.projetos.isNotEmpty ||
                        _filters.dataInicio != null ||
                        _filters.dataFim != null,
                    expandedProjectIds: _expandedProjectIds,
                    onNewProject: _createNewProject,
                    onImportById: PilotFeatureAccess.allows(
                            uid: FirebaseAuth.instance.currentUser?.uid,
                            email: FirebaseAuth.instance.currentUser?.email)
                        ? _importWorkById
                        : null,
                    onSynchronize: () {
                      _loadDataFromFirebase(
                        showLoader: false,
                      );
                    },
                    onFilter: () {},
                    onManual: () {
                      final target = _selectedTargetId ??
                          (_projects.isNotEmpty ? _projects.first.id : 'Geral');

                      _showManualTimeDialog(target);
                    },
                    onStart: () {
                      final target = _selectedTargetId ??
                          (_projects.isNotEmpty ? _projects.first.id : null);

                      if (target != null) {
                        _startTimer(target);
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: const Text(
                              'Selecione um trabalho na tabela para iniciar!',
                            ),
                            backgroundColor: CoresApp.aviso,
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        );
                      }
                    },
                    onPause: _pauseTimer,
                    onStop: _stopTimer,
                    onAgruparChanged: (value) {
                      _updateDashboardState(() {
                        _filters.agrupar = value ?? false;
                      });
                    },
                    onOrdenarPrioridadeChanged: (value) {
                      _updateDashboardState(() {
                        _filters.ordenarPrioridade = value ?? false;
                      });
                    },
                    onSomenteAtivosChanged: (value) {
                      _updateDashboardState(() {
                        _filters.somenteAtivos = value ?? false;
                      });
                    },
                    filtroProjetos: _filters.projetos,
                    tipoServicoSelecionado: _filters.tipoServico ?? '',
                    onFiltroProjetosChanged: (String? value) {
                      _updateDashboardState(() {
                        _filters.projetos = value ?? '';
                      });
                    },
                    onTipoServicoChanged: (String? value) {
                      _updateDashboardState(() {
                        _filters.tipoServico = value;
                      });
                    },
                    tiposServicoOpcoes: _getServiceTypeNames(),
                    onDataInicioChanged: (DateTime? value) {
                      _updateDashboardState(() {
                        _filters.dataInicio = value;
                      });
                    },
                    onDataFimChanged: (DateTime? value) {
                      _updateDashboardState(() {
                        _filters.dataFim = value;
                      });
                    },
                  ),
                ),
              ),

              const SizedBox(width: 12),

              // ========================================================
              // ETAPAS DO PROJETO
              // ========================================================

              Expanded(
                flex: 6,
                child: _buildDashboardPanel(
                  height: panelHeight,
                  child: ProgressoProjetoWidget(
                    activeProject: activeProject,
                    timeLogs: _timeLogs,
                    parseTimeToHours: _parseTimeToHours,
                    formatHours: _formatHours,
                    formatDateShort: _formatDateShort,
                  ),
                ),
              ),

              const SizedBox(width: 12),

              // ========================================================
              // EVOLUÇÃO DE HORAS
              // ========================================================

              Expanded(
                flex: 4,
                child: _buildDashboardPanel(
                  height: panelHeight,
                  child: MonthlyHoursChart(
                    logs: _timeLogs,
                    points: dailyHoursPoints,
                    formatHours: _formatHours,
                    onDayTap: _abrirHorasDoDia,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDashboardPanel({
    required Widget child,
    double height = 272,
  }) {
    return Container(
      height: height,
      width: double.infinity,
      decoration: AppVisuals.card.copyWith(boxShadow: AppVisuals.shadows),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppVisuals.cardRadius),
        child: child,
      ),
    );
  }
}
