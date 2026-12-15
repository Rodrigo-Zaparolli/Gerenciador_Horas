part of '../dashboard_screen.dart';

/// Existing dashboard behavior; state and lifecycle remain owned by the screen.
extension _DashboardProjectDeletion on _DashboardScreenState {
  Future<void> _confirmDeleteProject(
    ProjectModel project,
  ) async {
    await showDialog(
      context: context,
      builder: (dialogContext) {
        AppAppearance.watch(dialogContext);

        return AlertDialog(
          backgroundColor: CoresDashboard.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: CoresApp.borda,
            ),
          ),
          title: Text(
            'Excluir Projeto',
            style: TextStyle(
              color: CoresApp.textoPrincipal,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            'Deseja realmente excluir o projeto '
            '"${project.client}" (${project.id})?',
            style: TextStyle(
              color: CoresApp.textoSecundario,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(
                'Cancelar',
                style: TextStyle(
                  color: CoresApp.textoSecundario,
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: CoresApp.erro,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () async {
                if (_activeTimerTargetId == project.id ||
                    (_activeTimerTargetId?.startsWith(
                          '${project.id}_',
                        ) ??
                        false)) {
                  await _stopTimer();
                  if (_activeTimerTargetId != null) return;
                }

                if (!mounted || !context.mounted) return;
                _updateDashboardState(() {
                  _projects.removeWhere(
                    (p) => p.id == project.id,
                  );

                  _expandedProjectIds.remove(
                    project.id,
                  );

                  if (_selectedTargetId == project.id) {
                    _selectedTargetId = null;
                  }
                });

                try {
                  await _firebaseService.deleteProject(project.id);

                  if (!mounted || !dialogContext.mounted || !context.mounted) {
                    return;
                  }

                  Navigator.of(dialogContext).pop();

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Projeto ${project.id} removido do Firebase!',
                      ),
                      backgroundColor: CoresApp.sucesso,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  );
                } catch (e) {
                  if (!mounted || !dialogContext.mounted || !context.mounted) {
                    return;
                  }

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Erro ao excluir projeto: $e',
                      ),
                      backgroundColor: CoresApp.erro,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  );
                }
              },
              child: Text(
                'Excluir',
                style: TextStyle(
                  color: CoresApp.textoPrincipal,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _confirmDeleteSubTask(
    ProjectModel project,
    TaskModel task,
  ) async {
    await showDialog(
      context: context,
      builder: (dialogContext) {
        AppAppearance.watch(dialogContext);

        return AlertDialog(
          backgroundColor: CoresDashboard.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: CoresApp.borda,
            ),
          ),
          title: Text(
            'Excluir Subtrabalho (Etapa)',
            style: TextStyle(
              color: CoresApp.textoPrincipal,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            'Deseja realmente excluir a etapa '
            '"${task.stage}" (Nº ${task.subId})?',
            style: TextStyle(
              color: CoresApp.textoSecundario,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(
                'Cancelar',
                style: TextStyle(
                  color: CoresApp.textoSecundario,
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: CoresApp.erro,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () async {
                final subTargetId = '${project.id}_${task.subId}';

                if (_activeTimerTargetId == subTargetId) {
                  await _stopTimer();
                  if (_activeTimerTargetId != null) return;
                }

                if (!mounted || !context.mounted) return;
                _updateDashboardState(() {
                  project.subTasks?.removeWhere(
                    (t) => t.subId == task.subId,
                  );

                  widget.timeLogStore.removeByTargetId(
                    subTargetId,
                  );

                  if (_selectedTargetId == subTargetId) {
                    _selectedTargetId = null;
                  }
                });

                try {
                  await _firebaseService.saveProject(project);

                  if (!mounted || !dialogContext.mounted || !context.mounted) {
                    return;
                  }

                  Navigator.of(dialogContext).pop();

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text(
                        'Subtrabalho excluído com sucesso!',
                      ),
                      backgroundColor: CoresApp.sucesso,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  );
                } catch (e) {
                  if (!mounted || !dialogContext.mounted || !context.mounted) {
                    return;
                  }

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Erro ao excluir subtrabalho: $e',
                      ),
                      backgroundColor: CoresApp.erro,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  );
                }
              },
              child: Text(
                'Excluir',
                style: TextStyle(
                  color: CoresApp.textoPrincipal,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
