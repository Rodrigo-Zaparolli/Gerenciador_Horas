part of '../dashboard_screen.dart';

/// Existing dashboard behavior; state and lifecycle remain owned by the screen.
extension _DashboardProjectFilters on _DashboardScreenState {
  List<ProjectModel> _buildFilteredProjects() {
    return _projects.where((p) {
      final query = _filters.busca.toLowerCase().trim();

      final matchesSearch = query.isEmpty ||
          p.client.toLowerCase().contains(query) ||
          p.id.toLowerCase().contains(query) ||
          p.serviceType.toLowerCase().contains(query);

      final filtroProjeto = _filters.projetos.toLowerCase().trim();

      final matchesProjectFilter = filtroProjeto.isEmpty ||
          p.id.toLowerCase().contains(filtroProjeto) ||
          p.client.toLowerCase().contains(filtroProjeto);

      final matchesServiceType = _filters.tipoServico == null ||
          _filters.tipoServico!.trim().isEmpty ||
          p.serviceType.trim().toLowerCase() ==
              _filters.tipoServico!.trim().toLowerCase();

      final matchesStartDate = _filters.dataInicio == null ||
          (p.startDate.year == _filters.dataInicio!.year &&
              p.startDate.month == _filters.dataInicio!.month &&
              p.startDate.day == _filters.dataInicio!.day);

      final matchesEndDate = _filters.dataFim == null ||
          p.startDate.isBefore(
            _filters.dataFim!.add(const Duration(days: 1)),
          );

      final matchesDateOption = _filters.advanced.selectedDate == null ||
          (p.startDate.year == _filters.advanced.selectedDate!.year &&
              p.startDate.month == _filters.advanced.selectedDate!.month &&
              p.startDate.day == _filters.advanced.selectedDate!.day);

// ============================================================
// FILTRO DOS CARDS DO DASHBOARD
// ============================================================
//
// PROJETOS CADASTRADOS:
//   Todos os projetos.
//
// PROJETOS ATIVOS:
//   Somente projetos que não estão finalizados
//   e não estão pausados.
//
// PROJETOS PAUSADOS:
//   Somente TRAB_STOP.
//
// O filtro do card tem prioridade sobre "_filters.somenteAtivos".
// ============================================================

      // ============================================================
      // FILTRO DOS CARDS DO DASHBOARD
      // ============================================================
      //
      // PROJETOS CADASTRADOS:
      //   Todos os projetos.
      //
      // PROJETOS ATIVOS:
      //   Somente projetos que não estão finalizados
      //   e não estão pausados.
      //
      // PROJETOS PAUSADOS:
      //   Somente TRAB_STOP.
      //
      // O filtro do card tem prioridade sobre "_filters.somenteAtivos".
      // ============================================================

      bool matchesStatus = true;

      if (_filters.todosProjetosCard) {
        // ============================================================
        // TODOS OS PROJETOS
        // Ignora o filtro padrão de ativos.
        // Mantém somente os demais filtros da tela.
        // ============================================================
        matchesStatus = true;
      } else if (_filters.apenasAtivosCard) {
        // ============================================================
        // PROJETOS ATIVOS
        // ============================================================
        matchesStatus = p.status != 'TRAB_FIM' && p.status != 'TRAB_STOP';
      } else if (_filters.status != null) {
        // ============================================================
        // FILTRO POR STATUS ESPECÍFICO
        // Ex.: PROJETOS PAUSADOS = TRAB_STOP
        // ============================================================
        matchesStatus = p.status == _filters.status;
      } else {
        // ============================================================
        // COMPORTAMENTO ORIGINAL
        // ============================================================
        matchesStatus = _filters.somenteAtivos
            ? p.status != 'TRAB_FIM' && p.status != 'TRAB_STOP'
            : true;
      }

      // ============================================================
      // FILTRO POR TURNO
      // ============================================================

      bool matchesShift = true;

      if (_filters.advanced.shift == 'Manhã') {
        final logs = _timeLogs.where(
          (l) => l.targetId.split('_').first == p.id,
        );

        matchesShift = logs.any((l) {
          final hour = int.tryParse(
                l.startTime.split(':').first,
              ) ??
              0;

          return hour < 12;
        });
      } else if (_filters.advanced.shift == 'Tarde') {
        final logs = _timeLogs.where(
          (l) => l.targetId.split('_').first == p.id,
        );

        matchesShift = logs.any((l) {
          final hour = int.tryParse(
                l.startTime.split(':').first,
              ) ??
              0;

          return hour >= 12 && hour < 18;
        });
      }

      return matchesSearch &&
          matchesProjectFilter &&
          matchesServiceType &&
          matchesStartDate &&
          matchesEndDate &&
          matchesDateOption &&
          matchesStatus &&
          matchesShift;
    }).toList();
  }

  ProjectModel _getActiveProject() {
    final defaultTargetId = _projects.isNotEmpty ? _projects.first.id : '';

    return _projects.firstWhere(
      (p) => p.id == (_selectedTargetId?.split('_').first ?? defaultTargetId),
      orElse: () => _projects.isNotEmpty
          ? _projects.first
          : ProjectModel(
              id: '',
              id2: '',
              client: 'Nenhum projeto',
              serviceType: '',
              stage: '',
              task: '',
              status: '',
              startDate: DateTime.now(),
              estimatedHours: '00:00',
              leader: '',
              hourType: '',
            ),
    );
  }

  void _toggleDashboardStatusFilter({
    String? status,
    bool apenasAtivos = false,
    bool todosProjetos = false,
  }) {
    _updateDashboardState(() {
      // Se clicar novamente no card que já está selecionado,
      // mantém a seleção.
      final alreadySelected = (_filters.apenasAtivosCard && apenasAtivos) ||
          (_filters.todosProjetosCard && todosProjetos) ||
          (status != null && _filters.status == status);

      if (alreadySelected) {
        return;
      }

      // Selecionou outro card:
      // limpa completamente a seleção anterior.
      _filters.status = status;
      _filters.apenasAtivosCard = apenasAtivos;
      _filters.todosProjetosCard = todosProjetos;
    });
  }
}
