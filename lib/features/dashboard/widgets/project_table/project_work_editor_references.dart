part of '../tabela_projetos_widget.dart';

/// Original editor panel; draft ownership remains with the editor session.
extension _WorkReferences on _ProjectWorkEditorSession {
  Widget _buildWorkReferences(
      {required BuildContext dialogContext,
      required void Function(void Function()) setDialogState,
      required BuildContext context}) {
    return Row(
      children: [
        Expanded(
          child: ProjectReferenceField(
            controller: folderController,
            style: TextStyle(
              color: CoresApp.textoPrincipal,
              fontSize: 12,
            ),
            decoration: _dialogInputDecoration(
              label: 'Pasta de Documentos',
              icon: Icons.folder_rounded,
              suffix: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: Icon(
                      Icons.create_new_folder_rounded,
                      color: CoresApp.destaque,
                      size: 19,
                    ),
                    tooltip: 'Criar Pasta do Projeto',
                    onPressed: () async {
                      if (kIsWeb) {
                        try {
                          if (idController.text.trim().isEmpty ||
                              clientController.text.trim().isEmpty) {
                            throw StateError(
                                'Informe o ID e o Cliente antes de criar a pasta.');
                          }
                          final reference = await BrowserLocalFiles.pickFolder(
                              createName:
                                  '${idController.text.trim()} - ${clientController.text.trim()}');
                          if (reference == null || !dialogContext.mounted) {
                            return;
                          }
                          setDialogState(
                              () => folderController.text = reference);
                        } catch (error) {
                          ScaffoldMessenger.of(dialogContext)
                              .showSnackBar(SnackBar(content: Text('$error')));
                        }
                        return;
                      }
                      try {
                        final pastaBase =
                            await FilePicker.platform.getDirectoryPath(
                          dialogTitle: 'Escolha onde criar a pasta do projeto',
                        );

                        if (pastaBase == null) return;

                        final idProjeto = idController.text.trim();
                        final cliente = clientController.text.trim();

                        if (idProjeto.isEmpty || cliente.isEmpty) {
                          if (dialogContext.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Informe o ID e o Cliente antes de criar a pasta.',
                                ),
                              ),
                            );
                          }
                          return;
                        }

                        String limparNomePasta(
                          String valor,
                        ) {
                          return valor
                              .replaceAll(
                                RegExp(r'[<>:"/\\|?*]'),
                                '-',
                              )
                              .replaceAll(
                                RegExp(r'\s+'),
                                ' ',
                              )
                              .trim();
                        }

                        final nomePasta = limparNomePasta(
                          '$idProjeto - $cliente',
                        );
                        final caminhoPasta =
                            await createLocalFolder(pastaBase, nomePasta);

                        if (!mounted ||
                            !dialogContext.mounted ||
                            !context.mounted) {
                          return;
                        }
                        setDialogState(() {
                          folderController.text = caminhoPasta;
                        });
                      } catch (e) {
                        debugPrint(
                          'Erro ao criar pasta do projeto: $e',
                        );
                        if (dialogContext.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Não foi possível criar a pasta: $e',
                              ),
                            ),
                          );
                        }
                      }
                    },
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.search_rounded,
                      color: CoresApp.destaque,
                      size: 18,
                    ),
                    tooltip: 'Selecionar Pasta',
                    onPressed: () async {
                      if (kIsWeb) {
                        try {
                          final reference =
                              await BrowserLocalFiles.pickFolder();
                          if (reference != null && dialogContext.mounted) {
                            setDialogState(
                                () => folderController.text = reference);
                          }
                        } catch (error) {
                          if (dialogContext.mounted) {
                            ScaffoldMessenger.of(dialogContext).showSnackBar(
                                SnackBar(
                                    content: Text(error
                                        .toString()
                                        .replaceFirst('Bad state: ', ''))));
                          }
                        }
                        return;
                      }
                      try {
                        final selectedDirectory =
                            await FilePicker.platform.getDirectoryPath(
                          dialogTitle: 'Selecione a Pasta do Projeto',
                        );

                        if (selectedDirectory != null &&
                            dialogContext.mounted) {
                          setDialogState(() {
                            folderController.text = selectedDirectory;
                          });
                        }
                      } catch (e) {
                        debugPrint(
                          'Erro ao abrir seletor de pastas: $e',
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ProjectReferenceField(
            controller: excelController,
            style: TextStyle(
              color: CoresApp.textoPrincipal,
              fontSize: 12,
            ),
            decoration: _dialogInputDecoration(
              label: 'Arquivo / Link',
              icon: Icons.insert_drive_file_rounded,
              suffix: IconButton(
                icon: Icon(
                  Icons.attach_file_rounded,
                  color: CoresApp.destaque,
                  size: 18,
                ),
                tooltip: 'Selecionar Arquivo',
                onPressed: () async {
                  try {
                    final reference =
                        await ProjectFileService.pickFile(idController.text);
                    if (reference == null || !dialogContext.mounted) {
                      return;
                    }
                    setDialogState(() {
                      excelController.text = reference;
                      if (kIsWeb &&
                          WebConfig.storageEnabled &&
                          folderController.text.trim().isEmpty) {
                        folderController.text =
                            ProjectFileService.cloudFolder(idController.text);
                      }
                    });
                  } catch (error) {
                    if (dialogContext.mounted) {
                      ScaffoldMessenger.of(dialogContext)
                          .showSnackBar(SnackBar(content: Text('$error')));
                    }
                  }
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}
