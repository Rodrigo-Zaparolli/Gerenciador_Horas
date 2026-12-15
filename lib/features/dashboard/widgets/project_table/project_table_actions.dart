part of '../tabela_projetos_widget.dart';

/// Preserves the existing table behavior and callbacks.
extension _ProjectTableActions on _TabelaProjetosWidgetState {
  Widget _buildProjectActionControls({
    required ProjectModel project,
    VoidCallback? onDelete,
    VoidCallback? onAddSubTask,
    VoidCallback? onActionSelected,
  }) {
    final hasFolder =
        project.folderPath != null && project.folderPath!.trim().isNotEmpty;
    final hasExcel =
        project.excelLink != null && project.excelLink!.trim().isNotEmpty;

    final user =
        Firebase.apps.isEmpty ? null : FirebaseAuth.instance.currentUser;
    if (PilotFeatureAccess.allows(uid: user?.uid, email: user?.email)) {
      void run(VoidCallback action) {
        final current = FirebaseAuth.instance.currentUser;
        if (current?.uid != user?.uid ||
            !PilotFeatureAccess.allows(
                uid: current?.uid, email: current?.email)) return;
        onActionSelected?.call();
        action();
      }

      return ProjectActionsPilot(
          hasFolder: hasFolder,
          hasExcel: hasExcel,
          onZendesk: () => run(() => ZendeskDialog.show(context, project)),
          onDocuments: () =>
              run(() => ProjectDocumentsDialog.show(context, project)),
          onReport: project.serviceType.toLowerCase().contains('consultoria') ||
                  project.serviceType.toLowerCase().contains('plugin')
              ? () => run(() => ProjectDocumentsDialog.show(context, project,
                  initialMode: 'report'))
              : null,
          projectId: project.id,
          client: project.client,
          serviceType: project.serviceType,
          onPhases: () => run(() {
                showSpreadsheetPhaseSend(context,
                    project: project,
                    authorized: () =>
                        FirebaseAuth.instance.currentUser?.uid == user?.uid);
              }),
          onFolder: () => run(() async {
                try {
                  final reference = project.folderPath!;
                  if (ProjectStorageService.isStorageReference(reference)) {
                    await showProjectStorageFilesDialog(context,
                        folderReference: reference);
                  } else {
                    await ProjectFileService.openFile(reference,
                        projectId: project.id, field: 'folderPath');
                  }
                } catch (e) {
                  if (mounted && context.mounted)
                    showLocalFileError(context, e, resource: 'a pasta');
                }
              }),
          onExcel: () => run(() async {
                try {
                  await ProjectFileService.openFile(project.excelLink!,
                      projectId: project.id, field: 'excelLink');
                } catch (e) {
                  if (mounted && context.mounted)
                    showLocalFileError(context, e, resource: 'a planilha');
                }
              }),
          onEditSpreadsheet: () => run(() {
                ProjectSpreadsheetDialog.show(context, project);
              }),
          onEditWork: () => run(() => _showLinksDialog(project)),
          onChecklist: () => run(() => _showCheckListDialog(project)),
          onComment: () => run(() {
                ComentarioModal.show(context, project);
              }),
          onEmail: () => run(() {
                ProjectEmailModal.show(context, project);
              }),
          onAdv: () => run(() {
                AdvWorkDialog.show(context, project);
              }),
          onPluginNs: () => run(() {
                AdvWorkDialog.showPluginNs(context, project);
              }),
          onAudit: () => run(() {
                WorkAuditDialog.show(
                    context, widget.auditProjects ?? widget.projects,
                    selectedProject: project);
              }));
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 3,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: CoresApp.textoPrincipal.withValues(alpha: 0.018),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: Icon(
              Icons.folder_rounded,
              color: hasFolder
                  ? CoresApp.destaque
                  : CoresApp.textoSecundario.withValues(alpha: 0.3),
              size: TamanhosApp.iconeAcao,
            ),
            tooltip: hasFolder
                ? 'Abrir Pasta: ${project.folderPath}'
                : 'Nenhuma pasta definida',
            onPressed: hasFolder
                ? () async {
                    onActionSelected?.call();
                    try {
                      final reference = project.folderPath!;
                      if (ProjectStorageService.isStorageReference(reference)) {
                        if (kIsWeb && !WebConfig.storageEnabled) {
                          throw StateError(
                              'O armazenamento de anexos não está configurado.');
                        }
                        await showProjectStorageFilesDialog(context,
                            folderReference: reference);
                      } else {
                        await ProjectFileService.openFile(reference,
                            projectId: project.id, field: 'folderPath');
                      }
                    } catch (e) {
                      if (mounted && context.mounted) {
                        showLocalFileError(context, e, resource: 'a pasta');
                      }
                    }
                  }
                : null,
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: Icon(
              Icons.insert_drive_file_rounded,
              color: hasExcel
                  ? CoresDashboard.statusTrabalhando
                  : CoresApp.textoSecundario.withValues(alpha: 0.3),
              size: TamanhosApp.iconeAcao,
            ),
            tooltip: hasExcel
                ? 'Abrir Arquivo/Excel: ${project.excelLink}'
                : 'Nenhum arquivo/link definido',
            onPressed: hasExcel
                ? () async {
                    onActionSelected?.call();
                    try {
                      await ProjectFileService.openFile(project.excelLink!,
                          projectId: project.id, field: 'excelLink');
                    } catch (e) {
                      if (mounted && context.mounted) {
                        showLocalFileError(context, e,
                            resource: 'o arquivo ou planilha');
                      }
                    }
                  }
                : null,
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: Icon(
              Icons.edit_rounded,
              color: AppPalette.secondary,
              size: TamanhosApp.iconeAcao,
            ),
            tooltip: 'Editar Trabalho',
            onPressed: () {
              onActionSelected?.call();
              _showLinksDialog(project);
            },
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: Icon(
              Icons.checklist_rounded,
              color: AppPalette.secondary,
              size: TamanhosApp.iconeAcao,
            ),
            tooltip: 'Checklist',
            onPressed: () {
              onActionSelected?.call();
              _showCheckListDialog(project);
            },
          ),

          //////////////////////////////////////////////
          /// Enviar comentário para o E-desk
          /// ///////////////////////////////////////////

          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: 'Enviar Comentário E-desk',
            icon: Icon(
              Icons.comment_rounded,
              color: AppPalette.secondary,
              size: TamanhosApp.iconeAcao,
            ),
            onPressed: () {
              onActionSelected?.call();
              ComentarioModal.show(context, project);
            },
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: 'E-mails do projeto',
            icon: CustomPaint(
              size: Size.square(TamanhosApp.iconeAcao),
              painter: _ProjectEmailIconPainter(AppPalette.secondary),
            ),
            onPressed: () {
              onActionSelected?.call();
              ProjectEmailModal.show(context, project);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSubTaskActionControls({
    required ProjectModel project,
    required TaskModel task,
    required String targetId,
    required String title,
  }) {
    final isCurrentTarget = widget.activeTimerTargetId == targetId;
    final isRunning =
        isCurrentTarget && widget.timerState == TimerState.running;
    final isPaused = isCurrentTarget && widget.timerState == TimerState.paused;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isRunning) ...[
          _buildActionIconButton(
            icon: Icons.pause_circle_filled_rounded,
            color: CoresApp.destaqueAmarelo,
            tooltip: 'Pausar',
            onPressed: widget.onPauseTimer,
          ),
          _buildActionIconButton(
            icon: Icons.stop_circle_rounded,
            color: CoresApp.erro,
            tooltip: 'Stop',
            onPressed: widget.onStopTimer,
          ),
        ] else if (isPaused) ...[
          _buildActionIconButton(
            icon: Icons.play_circle_fill_rounded,
            color: CoresDashboard.statusTrabalhando,
            tooltip: 'Retomar',
            onPressed: () => widget.onStartTimer(
              targetId,
            ),
          ),
          _buildActionIconButton(
            icon: Icons.stop_circle_rounded,
            color: CoresApp.erro,
            tooltip: 'Stop',
            onPressed: widget.onStopTimer,
          ),
        ] else ...[
          _buildActionIconButton(
            icon: Icons.play_circle_fill_rounded,
            color: CoresDashboard.statusTrabalhando,
            tooltip: 'Iniciar Cronômetro',
            onPressed: () => widget.onStartTimer(
              targetId,
            ),
          ),
        ],
        if (!isCurrentTarget)
          _buildActionIconButton(
            icon: Icons.task_alt_rounded,
            color: AppPalette.secondary,
            tooltip: 'Finalizar no E-Desk',
            onPressed: () async {
              final owner = FirebaseAuth.instance.currentUser?.uid;
              final confirmed = await showDialog<bool>(
                context: context, barrierDismissible: false,
                builder: (_) => FinishWorkDialog(requestId: project.id,
                    workId: task.edeskWorkNumber, stage: task.stage));
              if (confirmed != true || !mounted || owner == null ||
                  FirebaseAuth.instance.currentUser?.uid != owner) return;
              // Remote completion is already confirmed. A local save failure
              // must not lead to another remote termination attempt.
              final oldStatus = task.status;
              task.status = 'TRAB_FIM';
              try {
                await widget.firebaseService.salvarProjeto(project);
                widget.onSubTaskStatusChanged(task, 'TRAB_FIM');
              } catch (_) {
                task.status = oldStatus;
                if (!mounted || !context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('Finalizado no E-Desk, mas não foi possível salvar o status no sistema. Recarregue e confira.')));
              }
            },
          ),
        _buildActionIconButton(
          icon: Icons.delete_outline_rounded,
          color: CoresApp.erro,
          tooltip: 'Excluir Subtrabalho',
          onPressed: () async {
            final bool? confirmar = await showDialog<bool>(
              context: context,
              builder: (BuildContext dialogContext) {
                AppAppearance.watch(dialogContext);

                return AlertDialog(
                  backgroundColor: CoresTelas.fundoModal,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      16,
                    ),
                    side: BorderSide(
                      color: CoresApp.borda,
                    ),
                  ),
                  title: Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        color: CoresApp.erro,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Confirmar Exclusão',
                        style: TextStyle(
                          color: CoresApp.textoPrincipal,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                  content: Text(
                    'Deseja realmente excluir a etapa "${task.subId} - ${task.stage}"? Esta ação não poderá ser desfeita.',
                    style: TextStyle(
                      color: CoresApp.textoSecundario,
                      fontSize: 13,
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(
                        dialogContext,
                      ).pop(false),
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
                        foregroundColor: AppPalette.foregroundOn(CoresApp.erro),
                      ),
                      onPressed: () => Navigator.of(
                        dialogContext,
                      ).pop(true),
                      child: const Text(
                        'Excluir',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                );
              },
            );

            if (confirmar != true) return;

            project.subTasks?.removeWhere(
              (s) => s.subId == task.subId,
            );

            _updateTableState(() {});

            try {
              await widget.firebaseService.salvarProjeto(project);

              widget.onEditProject(
                project,
              );

              if (mounted && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text(
                      'Etapa excluída com sucesso!',
                    ),
                    backgroundColor: CoresApp.sucesso,
                  ),
                );
              }
            } catch (e) {
              if (mounted && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Erro ao excluir etapa: $e',
                    ),
                    backgroundColor: CoresApp.erro,
                  ),
                );
              }
            }
          },
        ),
      ],
    );
  }

  Widget _buildActionIconButton({
    required IconData icon,
    required Color color,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    return IconButton(
      visualDensity: VisualDensity.compact,
      padding: const EdgeInsets.all(5),
      constraints: const BoxConstraints(
        minWidth: 30,
        minHeight: 30,
      ),
      icon: Icon(
        icon,
        color: color,
        size: TamanhosApp.iconeAcao,
      ),
      tooltip: tooltip,
      onPressed: onPressed,
    );
  }
}
