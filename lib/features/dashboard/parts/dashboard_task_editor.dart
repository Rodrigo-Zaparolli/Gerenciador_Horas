part of '../dashboard_screen.dart';

/// Existing dashboard behavior; state and lifecycle remain owned by the screen.
extension _DashboardTaskEditor on _DashboardScreenState {
  void _editSubTaskDialog(
    ProjectModel project,
    TaskModel task,
  ) {
    final subIdController = TextEditingController(text: task.subId);
    final stageController = TextEditingController(text: task.stage);
    final serviceTypeController =
        TextEditingController(text: project.serviceType);
    final hoursController = TextEditingController(text: task.estimatedHours);
    final hourTypeController = TextEditingController(text: task.hourType);

    DateTime startDate = task.startDate;
    DateTime endDate = task.planEnd ?? task.startDate;

    showDialog(
      context: context,
      builder: (context) {
        AppAppearance.watch(context);
        return StatefulBuilder(
          builder: (context, setDialogState) {
            AppAppearance.watch(context);
            return AlertDialog(
              backgroundColor: CoresDashboard.card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: CoresApp.borda,
                ),
              ),
              title: Text(
                'Editar Subtrabalho (Etapa ${task.subId})',
                style: TextStyle(
                  fontSize: 16,
                  color: CoresApp.textoPrincipal,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: subIdController,
                      style: TextStyle(
                        color: CoresApp.textoPrincipal,
                      ),
                      decoration: _inputDecoration('Número (Nº)'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: serviceTypeController,
                      style: TextStyle(
                        color: CoresApp.textoPrincipal,
                      ),
                      decoration: _inputDecoration('Tipo de Serviço'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: stageController,
                      style: TextStyle(
                        color: CoresApp.textoPrincipal,
                      ),
                      decoration: _inputDecoration('Trabalho / Etapa'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: hoursController,
                      style: TextStyle(
                        color: CoresApp.textoPrincipal,
                      ),
                      decoration: _inputDecoration(
                        'Horas Estimadas (ex: 10:00)',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: hourTypeController,
                      style: TextStyle(
                        color: CoresApp.textoPrincipal,
                      ),
                      decoration: _inputDecoration(
                        'Tipo de Horas (ex: Hs Cobradas)',
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton.icon(
                            style: TextButton.styleFrom(
                              backgroundColor: CoresDashboard.fundoSecundario,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                                side: BorderSide(
                                  color: CoresApp.bordaSuave,
                                ),
                              ),
                            ),
                            icon: Icon(
                              Icons.calendar_today,
                              color: CoresApp.destaque,
                              size: 16,
                            ),
                            label: Text(
                              'Início: ${_formatDateShort(startDate)}',
                              style: TextStyle(
                                color: CoresApp.textoPrincipal,
                                fontSize: 11,
                              ),
                            ),
                            onPressed: () async {
                              final DateTime? picked =
                                  await _selectCustomDate(endDate);

                              if (picked != null) {
                                setDialogState(() {
                                  endDate = picked;
                                });
                              }

                              if (picked != null) {
                                setDialogState(() {
                                  startDate = picked;
                                });
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextButton.icon(
                            style: TextButton.styleFrom(
                              backgroundColor: CoresDashboard.fundoSecundario,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                                side: BorderSide(
                                  color: CoresApp.bordaSuave,
                                ),
                              ),
                            ),
                            icon: Icon(
                              Icons.calendar_today,
                              color: CoresApp.destaque,
                              size: 16,
                            ),
                            label: Text(
                              'Fim: ${_formatDateShort(endDate)}',
                              style: TextStyle(
                                color: CoresApp.textoPrincipal,
                                fontSize: 11,
                              ),
                            ),
                            onPressed: () async {
                              // CORREÇÃO APLICADA AQUI:
                              // Passa e atualiza a endDate em vez da startDate
                              final DateTime? picked = await _selectCustomDate(
                                endDate,
                              );

                              if (picked != null) {
                                setDialogState(() {
                                  endDate = picked;
                                });
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    'Cancelar',
                    style: TextStyle(
                      color: CoresApp.textoSecundario,
                    ),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: CoresApp.primaria,
                    foregroundColor: AppPalette.foregroundOn(CoresApp.primaria),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () async {
                    _updateDashboardState(() {
                      task.subId = subIdController.text.trim();
                      task.stage = stageController.text.trim();
                      task.estimatedHours = hoursController.text.trim();
                      task.hourType = hourTypeController.text.trim();

                      task.startDate = startDate;
                      task.planStart = startDate;
                      task.planEnd = endDate; // Salva o fim corretamente
                    });

                    await _firebaseService.saveProject(
                      project,
                    );

                    if (mounted && context.mounted) {
                      Navigator.of(context).pop();

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: const Text(
                            'Subtrabalho atualizado com sucesso!',
                          ),
                          backgroundColor: CoresApp.sucesso,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      );
                    }
                  },
                  child: const Text(
                    'Salvar',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _addNewTaskDialog(ProjectModel project) {
    final subIdController = TextEditingController(
      text: ((project.subTasks?.length ?? 0) + 1).toString(),
    );

    final stageController = TextEditingController();

    final serviceTypeController =
        TextEditingController(text: project.serviceType);

    final hoursController = TextEditingController(text: '10:00');

    final hourTypeController = TextEditingController(text: project.hourType);

    DateTime startDate = DateTime.now();
    DateTime endDate = DateTime.now().add(const Duration(days: 15));

    showDialog(
      context: context,
      builder: (context) {
        AppAppearance.watch(context);
        return StatefulBuilder(
          builder: (context, setDialogState) {
            AppAppearance.watch(context);
            return AlertDialog(
              backgroundColor: CoresDashboard.card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: CoresApp.borda,
                ),
              ),
              title: Text(
                'Adicionar Nova Etapa ao Projeto ${project.id}',
                style: TextStyle(
                  fontSize: 16,
                  color: CoresApp.textoPrincipal,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: subIdController,
                      style: TextStyle(
                        color: CoresApp.textoPrincipal,
                      ),
                      decoration: _inputDecoration(
                        'Número da Etapa (Nº)',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: stageController,
                      style: TextStyle(
                        color: CoresApp.textoPrincipal,
                      ),
                      decoration: _inputDecoration('Trabalho / Etapa'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: serviceTypeController,
                      style: TextStyle(
                        color: CoresApp.textoPrincipal,
                      ),
                      decoration: _inputDecoration('Tipo de Serviço'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: hoursController,
                      style: TextStyle(
                        color: CoresApp.textoPrincipal,
                      ),
                      decoration: _inputDecoration(
                        'Horas Estimadas (ex: 10:00)',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: hourTypeController,
                      style: TextStyle(
                        color: CoresApp.textoPrincipal,
                      ),
                      decoration: _inputDecoration('Tipo de Horas'),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton.icon(
                            style: TextButton.styleFrom(
                              backgroundColor: CoresDashboard.fundoSecundario,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                                side: BorderSide(
                                  color: CoresApp.bordaSuave,
                                ),
                              ),
                            ),
                            icon: Icon(
                              Icons.calendar_today,
                              color: CoresApp.destaque,
                              size: 16,
                            ),
                            label: Text(
                              'Início: ${_formatDateShort(startDate)}',
                              style: TextStyle(
                                color: CoresApp.textoPrincipal,
                                fontSize: 11,
                              ),
                            ),
                            onPressed: () async {
                              final DateTime? picked = await _selectCustomDate(
                                startDate,
                              );

                              if (picked != null) {
                                setDialogState(() {
                                  startDate = picked;
                                });
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextButton.icon(
                            style: TextButton.styleFrom(
                              backgroundColor: CoresDashboard.fundoSecundario,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                                side: BorderSide(
                                  color: CoresApp.bordaSuave,
                                ),
                              ),
                            ),
                            icon: Icon(
                              Icons.calendar_today,
                              color: CoresApp.destaque,
                              size: 16,
                            ),
                            label: Text(
                              'Fim: ${_formatDateShort(endDate)}',
                              style: TextStyle(
                                color: CoresApp.textoPrincipal,
                                fontSize: 11,
                              ),
                            ),
                            onPressed: () async {
                              final DateTime? picked = await _selectCustomDate(
                                startDate,
                              );

                              if (picked != null) {
                                setDialogState(() {
                                  startDate = picked;
                                });
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    'Cancelar',
                    style: TextStyle(
                      color: CoresApp.textoSecundario,
                    ),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: CoresApp.primaria,
                    foregroundColor: AppPalette.foregroundOn(CoresApp.primaria),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () async {
                    final stageName = stageController.text.trim();

                    if (stageName.isEmpty) {
                      return;
                    }

                    _updateDashboardState(() {
                      project.subTasks ??= [];

                      project.subTasks!.add(
                        TaskModel(
                          subId: subIdController.text.trim().isNotEmpty
                              ? subIdController.text.trim()
                              : (project.subTasks!.length + 1).toString(),
                          stage: stageName,
                          status: 'INI_PRO',
                          startDate: startDate,
                          planStart: startDate,
                          planEnd: endDate,
                          estimatedHours: hoursController.text.trim(),
                          hourType: hourTypeController.text.trim(),
                        ),
                      );

                      _expandedProjectIds.add(project.id);
                    });

                    await _firebaseService.saveProject(
                      project,
                    );

                    if (mounted && context.mounted) {
                      Navigator.of(context).pop();

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Etapa "$stageName" adicionada com sucesso!',
                          ),
                          backgroundColor: CoresApp.sucesso,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      );
                    }
                  },
                  child: const Text(
                    'Adicionar',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
