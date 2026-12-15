part of '../dashboard_screen.dart';

/// Existing dashboard behavior; state and lifecycle remain owned by the screen.
extension _DashboardHeader on _DashboardScreenState {
  Widget _buildDashboardHeader({
    required int activeProjects,
    required int totalProjects,
    required int pausedProjects,
    required int? completedProjects,
    required String totalHours,
  }) {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: AppVisuals.panel(prominent: true, radius: 18),
      child: Column(
        children: [
          Container(
            height: 4,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  CoresApp.primaria,
                  CoresApp.destaque,
                  CoresApp.secundaria,
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 5, 16, 5),
            child: LayoutBuilder(
              builder: (context, constraints) {
                AppAppearance.watch(context);
                final width = constraints.maxWidth;

                final stats = [
                  _buildDashboardStat(
                    icon: Icons.folder_open_rounded,
                    label: 'Projetos ativos',
                    value: '$activeProjects',
                    description: 'em andamento',
                    color: CoresApp.destaque,
                    filterApenasAtivos: true,
                  ),
                  _buildDashboardStat(
                    icon: Icons.folder_rounded,
                    label: 'Projetos',
                    value: '$totalProjects',
                    description: 'cadastrados',
                    color: CoresApp.primaria,
                    filterTodosProjetos: true,
                  ),
                  _buildDashboardStat(
                    icon: Icons.pause_circle_outline_rounded,
                    label: 'Projetos pausados',
                    value: '$pausedProjects',
                    description: 'parados',
                    color: CoresApp.aviso,
                    filterStatus: 'TRAB_STOP',
                  ),
                  _buildDashboardStat(
                    icon: Icons.task_alt_rounded,
                    label: 'Projetos concluídos',
                    value: completedProjects?.toString() ?? '\u2014',
                    description: completedProjects == null
                        ? 'n\u00e3o consultado'
                        : 'finalizados',
                    color: CoresApp.secundaria,
                    onTap: () => widget.onSelectTab(3),
                  ),
                  _buildDashboardStat(
                    icon: Icons.schedule_rounded,
                    label: 'Horas',
                    value: totalHours,
                    description: 'registradas',
                    color: AppVisuals.violet,
                  ),
                ];

                if (width >= 1250) {
                  return Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: _buildDashboardTitle(),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        flex: 8,
                        child: Row(
                          children: [
                            for (int i = 0; i < stats.length; i++) ...[
                              Expanded(child: stats[i]),
                              if (i < stats.length - 1)
                                const SizedBox(width: 8),
                            ],
                          ],
                        ),
                      ),
                    ],
                  );
                }

                if (width >= 800) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildDashboardTitle(),
                      const SizedBox(height: 13),
                      Row(
                        children: [
                          for (int i = 0; i < stats.length; i++) ...[
                            Expanded(child: stats[i]),
                            if (i < stats.length - 1) const SizedBox(width: 8),
                          ],
                        ],
                      ),
                    ],
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildDashboardTitle(),
                    const SizedBox(height: 13),
                    Wrap(
                      spacing: 9,
                      runSpacing: 9,
                      children: [
                        for (final stat in stats)
                          SizedBox(
                            width: _responsiveStatWidth(width),
                            child: stat,
                          ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardTitle() {
    return Row(children: [
      Container(width: 5, height: 48, decoration: AppVisuals.iconTile()),
      const SizedBox(width: 14),
      Expanded(
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
            Text('Gest\u00e3o de Projetos e Horas',
                maxLines: 2,
                style: TextStyle(
                    color: CoresApp.textoPrincipal,
                    fontSize: 23,
                    height: 1.05,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(
                'Acompanhe projetos, etapas, horas e produtividade em um \u00fanico painel.',
                maxLines: 2,
                style:
                    TextStyle(color: CoresApp.textoSecundario, fontSize: 11)),
          ])),
    ]);
  }

  Widget _buildDashboardStat({
    required IconData icon,
    required String label,
    required String value,
    required String description,
    required Color color,
    String? filterStatus,
    bool filterApenasAtivos = false,
    bool filterTodosProjetos = false,
    VoidCallback? onTap,
  }) {
    final bool isSelected = (filterApenasAtivos && _filters.apenasAtivosCard) ||
        (filterTodosProjetos && _filters.todosProjetosCard) ||
        (filterStatus != null && _filters.status == filterStatus);

    final isClickable = onTap != null ||
        filterStatus != null ||
        filterApenasAtivos ||
        filterTodosProjetos;

    return InkWell(
      onTap: onTap ??
          (!isClickable
              ? null
              : () {
                  _toggleDashboardStatusFilter(
                    status: filterStatus,
                    apenasAtivos: filterApenasAtivos,
                    todosProjetos: filterTodosProjetos,
                  );
                }),
      borderRadius: BorderRadius.circular(13),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        constraints: const BoxConstraints(minHeight: 58),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration:
            AppVisuals.panel(accent: color, prominent: isSelected, radius: 13),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    color.withValues(alpha: isSelected ? 0.24 : 0.14),
                    color.withValues(alpha: isSelected ? 0.10 : 0.06),
                  ],
                ),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                  color: color.withValues(alpha: 0.14),
                ),
              ),
              child: Icon(
                isSelected ? Icons.filter_alt_rounded : icon,
                color: color,
                size: 18,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          label.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: CoresApp.textoSecundario,
                            fontSize: 8,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.45,
                          ),
                        ),
                      ),
                      if (isSelected)
                        Icon(
                          Icons.check_circle_rounded,
                          color: color,
                          size: 14,
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: CoresApp.textoPrincipal,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    isSelected ? 'filtro aplicado' : description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: color.withValues(alpha: 0.92),
                      fontSize: 8.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  double _responsiveStatWidth(double width) {
    if (width >= 700) {
      return 175;
    }

    if (width >= 500) {
      return 160;
    }

    if (width >= 360) {
      return 150;
    }

    return width;
  }
}
