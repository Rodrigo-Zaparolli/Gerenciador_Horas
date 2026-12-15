part of '../dashboard_screen.dart';

/// Existing dashboard behavior; state and lifecycle remain owned by the screen.
extension _DashboardProjectCreation on _DashboardScreenState {
  void _toggleExpand(String id) {
    _updateDashboardState(() {
      if (_expandedProjectIds.contains(id)) {
        _expandedProjectIds.remove(id);
      } else {
        _expandedProjectIds.add(id);
      }
    });
  }

  Future<void> _importWorkById() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    await ReceivedWorkDialog.show(context, importById: true,
        onManual: () async {
      if (mounted && FirebaseAuth.instance.currentUser?.uid == uid) {
        await _createNewProject();
      }
    });
    if (mounted && FirebaseAuth.instance.currentUser?.uid == uid) {
      await _loadDataFromFirebase(showLoader: false);
    }
  }

  Future<void> _createNewProject() async {
    final ProjectModel? newProject = await showDialog<ProjectModel>(
      context: context,
      builder: (context) {
        AppAppearance.watch(context);
        return ProjectFormDialog(
            workFormats: _workFormatsFirebase.isNotEmpty
                ? _workFormatsFirebase
                : widget.workFormats,
            firebaseService: null);
      },
    );

    if (newProject == null) {
      return;
    }

    // ============================================================
    // IMPORTANTE:
    //
    // O ProjectFormDialog já cria as subtarefas contendo exatamente
    // as datas escolhidas pelo usuário.
    //
    // Portanto, NÃO devemos recriar as tarefas aqui.
    //
    // Antes havia uma lógica que fazia:
    //
    // planEnd: newProject.startDate.add(
    //   const Duration(days: 30),
    // ),
    //
    // Isso fazia a data final escolhida pelo usuário ser perdida.
    // ============================================================

    final List<TaskModel>? projectSubTasks = newProject.subTasks;

    final ProjectModel projectWithSubtasks = ProjectModel(
      id: newProject.id,
      id2: newProject.id2,
      client: newProject.client,
      email: newProject.email,
      serviceType: newProject.serviceType,
      stage: newProject.stage,
      task: newProject.task,
      status: newProject.status,

      // Mantém exatamente a data inicial que veio do formulário.
      startDate: newProject.startDate,

      estimatedHours: newProject.estimatedHours,
      leader: newProject.leader,
      hourType: newProject.hourType,

      // ==========================================================
      // Mantém as subtarefas criadas pelo ProjectFormDialog.
      //
      // Isso preserva as datas:
      //   - startDate
      //   - planStart
      //   - planEnd
      //
      // sem alterar para +15 ou +30 dias.
      // ==========================================================
      subTasks: projectSubTasks,

      checklist: newProject.checklist,
      observacao: newProject.observacao,
      excelLink: newProject.excelLink,
      folderPath: newProject.folderPath,
    );

    // ============================================================
    // SALVAR NO FIREBASE
    // ============================================================

    await _firebaseService.saveProject(
      projectWithSubtasks,
    );

    // ============================================================
    // ATUALIZAR O DASHBOARD
    // ============================================================

    if (!mounted || !context.mounted) {
      return;
    }

    _updateDashboardState(() {
      _projects.add(projectWithSubtasks);

      if (projectWithSubtasks.subTasks != null &&
          projectWithSubtasks.subTasks!.isNotEmpty) {
        _expandedProjectIds.add(
          projectWithSubtasks.id,
        );
      }

      _selectedTargetId ??= projectWithSubtasks.id;
    });

    // ============================================================
    // MENSAGEM DE SUCESSO
    // ============================================================

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          'Projeto salvo no Firebase com sucesso!',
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
