part of '../dashboard_screen.dart';

/// Existing dashboard behavior; state and lifecycle remain owned by the screen.
extension _DashboardProjectActions on _DashboardScreenState {
  Widget _buildProjectsTable(
    List<ProjectModel> filteredProjects,
  ) {
    return Container(
      width: double.infinity,
      decoration: AppVisuals.card.copyWith(boxShadow: AppVisuals.shadows),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          children: [
            ProjectSectionHeading(
              projectCount: filteredProjects.length,
              actions: Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const HoursCentralButton(),
                    const DeadlineCentralButton(),
                    if (PilotFeatureAccess.allows(
                        uid: FirebaseAuth.instance.currentUser?.uid,
                        email: FirebaseAuth.instance.currentUser?.email))
                      ProjectToolbarActions(
                        onNotice: () => HolidayNoticeDialog.show(context, _projects),
                        onQueue: () => CommentQueueDialog.show(context),
                        onReceived: () => ReceivedWorkDialog.show(context),
                        onAudit: () => WorkAuditDialog.show(context, _projects),
                        onInternalNs: () => InternalNsDialog.show(context),
                        onDocumentation: () =>
                            InternalNsDialog.show(context, documentation: true),
                      ),
                  ]),
            ),
            TabelaProjetosWidget(
              selectedWorkKey: _alertWorkKey,
              projects: filteredProjects,
              auditProjects: _projects,
              statusList: _statusList,
              expandedProjectIds: _expandedProjectIds,
              selectedTargetId: _selectedTargetId,
              timeLogs: _timeLogs,
              onLoadWorkHistory: widget.timeLogStore.loadWorkHistory,
              activeTimerTargetId: _activeTimerTargetId,
              activeStartTime: _activeStartTime,
              timerState: _timerState,
              secondsElapsed: _secondsElapsed,
              showPostStopButton: _showPostStopButton,
              horizontalController: _horizontalTableScroll,
              verticalController: _verticalTableScroll,
              onSelectTarget: (targetId) {
                widget.timeLogStore.selectOpenedWork(targetId);
                _updateDashboardState(() {
                  _selectedTargetId = targetId;
                });
              },
              onToggleExpand: _toggleExpand,
              onEditProject: (project) {
                _updateDashboardState(() {
                  final index = _projects.indexWhere((p) => p.id == project.id);
                  if (index != -1) {
                    _projects[index] = project;
                  }
                });
              },
              onDeleteProject: _confirmDeleteProject,
              onAddSubTask: _addNewTaskDialog,
              onProjectStatusChanged: _handleProjectStatusChanged,
              onSubTaskStatusChanged: _handleSubTaskStatusChanged,
              onEditSubTask: _editSubTaskDialog,
              onDeleteSubTask: _confirmDeleteSubTask,
              onStartTimer: _startTimer,
              onPauseTimer: _pauseTimer,
              onStopTimer: _stopTimer,
              onDiscardTimer: _discardTimer,
              onManualTime: _showManualTimeDialog,
              onEditLog: _editLogDialog,
              onDeleteLog: _confirmDeleteLog,
              onRegisterLog: _handleRegisterLog,
              onMarkTaskCompleted: _handleMarkTaskCompleted,
              formatDuration: _formatDuration,
              firebaseService: _firebaseService,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleProjectStatusChanged(
    ProjectModel project,
    String newStatus,
  ) async {
    final owner = FirebaseAuth.instance.currentUser?.uid;
    if (owner == null) return;
    if (!mounted || !_updatingProjectStatuses.add(project.id)) return;
    try {
      final folderMoved = await updateProjectStatus(
        project: project,
        status: newStatus,
        registerLogs: () => widget.timeLogStore.registerProjectLogs(project.id),
        persist: () async {
          if (FirebaseAuth.instance.currentUser?.uid != owner)
            throw StateError('A conta mudou.');
          await _firebaseService.saveProject(project);
        },
        offerArchive: () async {
          if (!mounted ||
              !context.mounted ||
              FirebaseAuth.instance.currentUser?.uid != owner ||
              !ProjectArchiveDialog.allowed ||
              !ProjectArchiveDialog.acceptsFolder(project.folderPath ?? '')) {
            return false;
          }
          final result = await ProjectArchiveDialog.show(context,
              projectId: project.id,
              folder: project.folderPath!,
              excel: project.excelLink ?? '');
          if (result == null) return false;
          project.folderPath = result['folderReference'] as String;
          project.excelLink = result['excelReference'] as String;
          return true;
        },
      );

      if (newStatus == 'TRAB_FIM' &&
          mounted &&
          context.mounted &&
          FirebaseAuth.instance.currentUser?.uid == owner) {
        widget.onProjectCompleted?.call(
          project,
        );

        if (mounted && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                folderMoved
                    ? 'Projeto ${project.id} finalizado. Pasta movida e vínculos atualizados.'
                    : 'Projeto ${project.id} finalizado.',
              ),
              backgroundColor: CoresApp.sucesso,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted && context.mounted) {
        _updateDashboardState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Erro ao atualizar status: $e',
            ),
            backgroundColor: CoresApp.erro,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    } finally {
      _updatingProjectStatuses.remove(project.id);
    }
  }

  Future<void> _handleSubTaskStatusChanged(
    TaskModel task,
    String newStatus,
  ) async {
    _updateDashboardState(() {
      task.status = newStatus;
    });

    final parent = _projects.firstWhere(
      (p) => p.subTasks?.contains(task) ?? false,
      orElse: () => _projects.first,
    );

    await _firebaseService.saveProject(
      parent,
    );
  }

  Future<void> _handleRegisterLog(
    TimeLog log,
  ) async {
    try {
      await widget.timeLogStore.register(
        log,
      );

      if (!mounted || !context.mounted) {
        return;
      }

      _updateDashboardState(() {
        _showPostStopButton = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Tempo cadastrado e salvo no Firebase com sucesso!',
          ),
          backgroundColor: CoresApp.sucesso,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    } catch (e) {
      if (!mounted || !context.mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Erro ao cadastrar tempo no Firebase: $e',
          ),
          backgroundColor: CoresApp.erro,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    }
  }

  Future<void> _handleMarkTaskCompleted(
    TaskModel task,
  ) async {
    _updateDashboardState(() {
      task.status = 'TRAB';
    });

    final parent = _projects.firstWhere(
      (p) => p.subTasks?.contains(task) ?? false,
      orElse: () => _projects.first,
    );

    await _firebaseService.saveProject(
      parent,
    );

    if (mounted && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Etapa ${task.subId} marcada como realizada!',
          ),
          backgroundColor: CoresApp.sucesso,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    }
  }
}
