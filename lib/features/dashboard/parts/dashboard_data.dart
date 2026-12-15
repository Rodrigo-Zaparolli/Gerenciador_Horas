part of '../dashboard_screen.dart';

/// Existing dashboard behavior; state and lifecycle remain owned by the screen.
extension _DashboardData on _DashboardScreenState {
  Future<void> _loadDataFromFirebase({
    bool showLoader = false,
    bool checkCommentUpdates = false,
  }) async {
    final visit = widget.entryVersion;
    if (showLoader) {
      _updateDashboardState(() {
        _isLoadingProjects = true;
      });
    }

    try {
      final results = await Future.wait([
        _firebaseService.getProjects(),
        _firebaseService.getWorkFormats(),
        _firebaseService
            .getCompletedProjectCount()
            .then<int?>((count) => count)
            .catchError((_) => null),
      ]);

      final loadedProjects = results[0] as List<ProjectModel>;
      final loadedWorkFormats = results[1] as List<WorkFormat>;

      final projectIds = loadedProjects
          .map((project) => project.id.trim())
          .where((id) => id.isNotEmpty)
          .toList();

      await widget.timeLogStore.startListeningToProjects(projectIds);

      if (!mounted || !context.mounted) {
        return;
      }

      _updateDashboardState(() {
        _projects = loadedProjects;
        _completedProjectCount = results[2] as int?;
        _workFormatsFirebase = loadedWorkFormats;
        _isLoadingProjects = false;

        if (_projects.isNotEmpty && _selectedTargetId == null) {
          _selectedTargetId = _projects.first.id;
        }
      });
      _restoreTimerSession();
      if (checkCommentUpdates && visit == widget.entryVersion) {
        unawaited(_checkPendingCommentUpdates());
      }
    } catch (e) {
      if (!mounted || !context.mounted) {
        return;
      }

      _updateDashboardState(() {
        _isLoadingProjects = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(recoveryError(e, operation: 'carregar os projetos')),
          action: SnackBarAction(
              label: 'Tentar novamente',
              onPressed: () => _loadDataFromFirebase(showLoader: true)),
          backgroundColor: CoresApp.erro,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    }
  }

  ProjectModel? _findProjectByTargetId(String targetId) {
    final projectId = targetId.split('_').first;

    for (final project in _projects) {
      if (project.id == projectId) {
        return project;
      }
    }

    return null;
  }

  TaskModel? _findTaskByTargetId(
    String targetId,
    ProjectModel project,
  ) {
    if (!targetId.contains('_')) {
      return null;
    }

    final projectId = targetId.split('_').first;

    if (project.id != projectId) {
      return null;
    }

    final subId = targetId.substring(projectId.length + 1);

    for (final task in project.subTasks ?? <TaskModel>[]) {
      if (task.subId == subId) {
        return task;
      }
    }

    return null;
  }

  List<String> _getServiceTypeNames() {
    final availableWorkFormats = _workFormatsFirebase.isNotEmpty
        ? _workFormatsFirebase
        : widget.workFormats;

    return availableWorkFormats.map((wf) => wf.name).toList();
  }
}
