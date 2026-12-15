part of '../tabela_projetos_widget.dart';

/// Preserves the existing table behavior and callbacks.
extension _ProjectTableChecklist on _TabelaProjetosWidgetState {
  void _showCheckListDialog(ProjectModel project) {
    final newItemController = TextEditingController();
    final checklistScrollController = ScrollController();
    String? selectedFormatId;
    List<ChecklistFormat> availableFormats = [];
    bool isLoadingFormats = true;

    showDialog(
      context: context,
      builder: (dialogContext) {
        AppAppearance.watch(dialogContext);

        return StatefulBuilder(
          builder: (context, setDialogState) {
            AppAppearance.watch(context);
            if (isLoadingFormats) {
              widget.firebaseService.getChecklistFormats().then((formats) {
                if (dialogContext.mounted) {
                  setDialogState(() {
                    availableFormats = formats;
                    isLoadingFormats = false;
                  });
                }
              }).catchError((_) {
                if (dialogContext.mounted) {
                  setDialogState(() {
                    isLoadingFormats = false;
                  });
                }
              });
            }

            final checklistItems = project.checklist;
            final int totalItems = checklistItems.length;
            final int completedItems = checklistItems
                .where((item) => item['completed'] == true)
                .length;
            final double progressValue =
                totalItems > 0 ? completedItems / totalItems : 0.0;
            final int progressPercent = (progressValue * 100).round();

            return AlertDialog(
              backgroundColor: CoresTelas.fundoModal,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: CoresApp.borda),
              ),
              title: Row(
                children: [
                  Icon(
                    Icons.checklist_rounded,
                    color: CoresApp.destaque,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Check List - Projeto ${project.id}',
                    style: TextStyle(
                      color: CoresApp.textoPrincipal,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: 550,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: isLoadingFormats
                              ? const Center(
                                  child: SizedBox(
                                    height: 25,
                                    width: 25,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                )
                              : DropdownButtonFormField<String>(
                                  initialValue: selectedFormatId,
                                  dropdownColor: CoresApp.superficie,
                                  decoration: _dialogInputDecoration(
                                    label: 'Importar Modelo de Checklist',
                                    icon: Icons.library_books_rounded,
                                  ),
                                  hint: Text(
                                    'Selecione um modelo...',
                                    style: TextStyle(
                                      color: CoresApp.textoSecundario,
                                      fontSize: 13,
                                    ),
                                  ),
                                  items: availableFormats.map((format) {
                                    final String formatId = format.id;
                                    final String formatName =
                                        format.name.trim().isNotEmpty
                                            ? format.name
                                            : 'Sem nome';

                                    return DropdownMenuItem<String>(
                                      value: formatId,
                                      child: Text(
                                        formatName,
                                        style: TextStyle(
                                          color: CoresApp.textoPrincipal,
                                          fontSize: 13,
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: (value) {
                                    setDialogState(() {
                                      selectedFormatId = value;
                                    });
                                  },
                                ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: CoresApp.destaque,
                            foregroundColor:
                                AppPalette.foregroundOn(CoresApp.destaque),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 14,
                            ),
                          ),
                          onPressed: selectedFormatId == null
                              ? null
                              : () async {
                                  ChecklistFormat? chosenFormat;

                                  for (final format in availableFormats) {
                                    if (format.id == selectedFormatId) {
                                      chosenFormat = format;
                                      break;
                                    }
                                  }

                                  if (chosenFormat != null) {
                                    for (final formatItem
                                        in chosenFormat.items) {
                                      final name = formatItem['name']
                                              ?.toString()
                                              .trim() ??
                                          '';

                                      if (name.isEmpty) continue;

                                      project.checklist.add({
                                        'order':
                                            formatItem['order']?.toString() ??
                                                '',
                                        'name': name,
                                        'completed': false,
                                      });
                                    }

                                    try {
                                      await widget.firebaseService
                                          .salvarProjeto(project);

                                      widget.onEditProject(project);

                                      setDialogState(() {
                                        selectedFormatId = null;
                                      });

                                      if (mounted && context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: const Text(
                                              'Modelo importado com sucesso!',
                                            ),
                                            backgroundColor: CoresApp.sucesso,
                                          ),
                                        );
                                      }
                                    } catch (e) {
                                      if (mounted && context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'Erro ao importar modelo: $e',
                                            ),
                                            backgroundColor: CoresApp.erro,
                                          ),
                                        );
                                      }
                                    }
                                  }
                                },
                          child: const Text(
                            'Aplicar',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Divider(height: 1),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: newItemController,
                            style: TextStyle(
                              color: CoresApp.textoPrincipal,
                              fontSize: 13,
                            ),
                            decoration: _dialogInputDecoration(
                              label: 'Nova tarefa manual',
                              icon: Icons.add_task_rounded,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: CoresApp.destaque,
                            foregroundColor:
                                AppPalette.foregroundOn(CoresApp.destaque),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                          ),
                          onPressed: () async {
                            final text = newItemController.text.trim();

                            if (text.isNotEmpty) {
                              final nextOrder =
                                  (project.checklist.length + 1).toString();

                              project.checklist.add({
                                'order': nextOrder,
                                'name': text,
                                'completed': false,
                              });

                              newItemController.clear();

                              try {
                                await widget.firebaseService
                                    .salvarProjeto(project);

                                widget.onEditProject(project);

                                setDialogState(() {});
                              } catch (e) {
                                if (mounted && context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Erro ao salvar item: $e'),
                                      backgroundColor: CoresApp.erro,
                                    ),
                                  );
                                }
                              }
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
                    ),
                    const SizedBox(height: 16),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 250),
                      child: (project.checklist.isEmpty)
                          ? Padding(
                              padding: const EdgeInsets.all(20.0),
                              child: Center(
                                child: Text(
                                  'Nenhum item cadastrado no checklist.',
                                  style: TextStyle(
                                    color: CoresApp.textoSecundario,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            )
                          : Scrollbar(
                              controller: checklistScrollController,
                              thumbVisibility: true,
                              child: ListView.separated(
                                controller: checklistScrollController,
                                shrinkWrap: true,
                                itemCount: project.checklist.length,
                                separatorBuilder: (_, __) =>
                                    const Divider(height: 1),
                                itemBuilder: (context, index) {
                                  final item = project.checklist[index];
                                  final bool isCompleted =
                                      item['completed'] == true;
                                  final String order =
                                      item['order']?.toString() ??
                                          '${index + 1}';
                                  final String name =
                                      item['name']?.toString() ?? '';

                                  return ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title: Text(
                                      '$order. $name',
                                      style: TextStyle(
                                        color: isCompleted
                                            ? CoresApp.textoSecundario
                                            : CoresApp.textoPrincipal,
                                        decoration: isCompleted
                                            ? TextDecoration.lineThrough
                                            : null,
                                        fontSize: 13,
                                      ),
                                    ),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: Icon(
                                            Icons.delete_outline_rounded,
                                            color: CoresApp.erro,
                                            size: 20,
                                          ),
                                          onPressed: () async {
                                            project.checklist.removeAt(index);

                                            try {
                                              await widget.firebaseService
                                                  .salvarProjeto(project);

                                              widget.onEditProject(project);

                                              setDialogState(() {});
                                            } catch (e) {
                                              if (mounted && context.mounted) {
                                                ScaffoldMessenger.of(context)
                                                    .showSnackBar(
                                                  SnackBar(
                                                    content: Text(
                                                      'Erro ao excluir item: $e',
                                                    ),
                                                    backgroundColor:
                                                        CoresApp.erro,
                                                  ),
                                                );
                                              }
                                            }
                                          },
                                        ),
                                        Checkbox(
                                          activeColor: CoresApp.destaque,
                                          checkColor: AppPalette.onPrimary,
                                          value: isCompleted,
                                          onChanged: (bool? value) async {
                                            setDialogState(() {
                                              item['completed'] =
                                                  value ?? false;
                                            });

                                            try {
                                              await widget.firebaseService
                                                  .salvarProjeto(project);

                                              widget.onEditProject(project);
                                            } catch (e) {
                                              if (mounted && context.mounted) {
                                                ScaffoldMessenger.of(context)
                                                    .showSnackBar(
                                                  SnackBar(
                                                    content: Text(
                                                      'Erro ao atualizar checklist: $e',
                                                    ),
                                                    backgroundColor:
                                                        CoresApp.erro,
                                                  ),
                                                );
                                              }
                                            }
                                          },
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ),
                    ),
                  ],
                ),
              ),
              actions: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Progresso',
                                style: TextStyle(
                                  color: CoresApp.textoSecundario,
                                  fontSize: 12,
                                ),
                              ),
                              Text(
                                '$progressPercent%',
                                style: TextStyle(
                                  color: CoresApp.destaque,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: progressValue,
                              backgroundColor: CoresApp.borda,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                CoresApp.destaque,
                              ),
                              minHeight: 8,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: CoresApp.destaque,
                      ),
                      onPressed: () => Navigator.pop(dialogContext),
                      child: Text(
                        'Fechar',
                        style: TextStyle(
                          color: AppPalette.onPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    ).whenComplete(() {
      newItemController.dispose();
      checklistScrollController.dispose();
    });
  }
}
