part of '../completed_projects_screen.dart';

// Compõe o cabeçalho e os indicadores do conjunto de projetos exibido.
extension _CompletedProjectHeader on _CompletedProjectsScreenState {
  Widget _buildStatCard({
    required IconData icon,
    required String label,
    required String value,
    required String description,
    Color? accentColor,
  }) {
    return AppMetricCard(
        icon: icon,
        label: label,
        value: value,
        description: description,
        accent: accentColor,
        emphasizeValue: true);
  }

  Widget _buildPageTitleContent() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 5,
          height: 54,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                CoresApp.sucesso,
                CoresApp.destaque,
              ],
            ),
            borderRadius: BorderRadius.circular(5),
          ),
        ),
        const SizedBox(width: 12),
        Container(
          width: 72,
          height: 72,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: CoresApp.sucesso.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: CoresApp.sucesso.withValues(alpha: 0.20),
            ),
          ),
          child: Icon(
            Icons.task_alt_rounded,
            color: CoresApp.sucesso,
            size: 56,
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Projetos Finalizados',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: CoresApp.textoPrincipal,
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.25,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Histórico completo dos trabalhos concluídos',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: CoresApp.textoSecundario,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPageTitle({
    required List<Map<String, dynamic>> allProjects,
    required List<Map<String, dynamic>> completedProjects,
    required int totalSubTasks,
    required DateTime? latestFinalized,
  }) {
    final int completedCount = allProjects.where((project) {
      final status = project['status']?.toString().trim().toUpperCase() ?? '';
      return status == 'TRAB_FIM';
    }).length;

    final stats = [
      _buildStatCard(
        icon: Icons.folder_copy_rounded,
        label: 'Projetos',
        value: '$completedCount',
        description: 'concluídos',
        accentColor: CoresApp.sucesso,
      ),
      _buildStatCard(
        icon: Icons.account_tree_rounded,
        label: 'Etapas',
        value: '$totalSubTasks',
        description: 'registradas',
        accentColor: CoresApp.destaque,
      ),
      _buildStatCard(
        icon: Icons.event_available_rounded,
        label: 'Última Conclusão',
        value: _formatDate(latestFinalized),
        description: 'data registrada',
        accentColor: AppVisuals.violet,
      ),
      _buildStatCard(
        icon: Icons.filter_alt_rounded,
        label: 'Exibindo',
        value: '${completedProjects.length}',
        description: _searchQuery.trim().isEmpty
            ? 'todos os projetos'
            : 'resultado da busca',
        accentColor: Colors.amber,
      ),
    ];

    return Container(
      width: double.infinity,
      decoration: _cardDecoration(
        radius: 15,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: Stack(
          children: [
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              child: Container(
                width: 5,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      CoresApp.sucesso,
                      CoresApp.destaque,
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(15),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  AppAppearance.watch(context);
                  final double width = constraints.maxWidth;

                  if (width >= 900) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              flex: 3,
                              child: _buildPageTitleContent(),
                            ),
                            const SizedBox(width: 18),
                            Expanded(
                              flex: 7,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  for (int i = 0; i < stats.length; i++) ...[
                                    Expanded(
                                      child: stats[i],
                                    ),
                                    if (i < stats.length - 1)
                                      const SizedBox(width: 8),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildPageTitleContent(),
                      const SizedBox(height: 14),
                      LayoutBuilder(
                        builder: (context, wrapConstraints) {
                          AppAppearance.watch(context);
                          final cardWidth = (wrapConstraints.maxWidth - 8) / 2;
                          return Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: stats
                                .map(
                                  (stat) => SizedBox(
                                    width: cardWidth > 140
                                        ? cardWidth
                                        : wrapConstraints.maxWidth,
                                    child: stat,
                                  ),
                                )
                                .toList(),
                          );
                        },
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
