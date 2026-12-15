part of '../tabela_projetos_widget.dart';

/// Original editor panel; draft ownership remains with the editor session.
extension _WorkFooter on _ProjectWorkEditorSession {
  Widget _buildWorkFooter(
      {required BuildContext dialogContext,
      required void Function(void Function()) setDialogState,
      required BuildContext context}) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        22,
        13,
        22,
        13,
      ),
      decoration: BoxDecoration(
        color: CoresTelas.fundoModalSecundario,
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(18),
        ),
        border: Border(
          top: BorderSide(
            color: CoresApp.bordaSuave,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton(
            onPressed: savingLinks
                ? null
                : () => Navigator.of(
                      dialogContext,
                    ).pop(),
            child: Text(
              'Cancelar',
              style: TextStyle(
                color: CoresApp.textoSecundario,
              ),
            ),
          ),
          const SizedBox(width: 10),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: CoresApp.destaque,
              foregroundColor: AppPalette.foregroundOn(CoresApp.destaque),
              padding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 12,
              ),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(
                  TamanhosApp.raioBotao,
                ),
              ),
            ),
            icon: const Icon(
              Icons.save_rounded,
              size: 17,
            ),
            label: const Text(
              'Salvar alterações',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
            onPressed: savingLinks
                ? null
                : () async {
                    final edeskLink = edeskLinkController.text.trim();
                    if (edeskLink.isNotEmpty && edeskProjectLink(edeskLink) == null) {
                      ScaffoldMessenger.of(dialogContext).showSnackBar(const SnackBar(
                        content: Text('Cole o endereço completo da solicitação ou trabalho no portal promob.e-desk.com.br.'),
                      ));
                      return;
                    }
                    project.edeskRequestUrl = edeskLink.isEmpty
                        ? null : edeskProjectLink(edeskLink)!.toString();
                    // ======================================
                    // ATUALIZA HORAS DAS ETAPAS
                    // ======================================

                    for (int i = 0; i < tempSubTasks.length; i++) {
                      tempSubTasks[i].estimatedHours =
                          subHoursControllers[i].text.trim();
                    }

                    // ======================================
                    // ATUALIZA PROJETO
                    // ======================================

                    project.id = idController.text.trim();

                    project.client = clientController.text.trim();

                    project.status = selectedStatus;

                    project.serviceType = serviceTypeController.text.trim();

                    project.subTasks = tempSubTasks;

                    project.estimatedHours =
                        estimatedHoursController.text.trim();

                    project.observacao = observacaoController.text.trim();

                    if (tempSubTasks.isNotEmpty) {
                      project.startDate = tempSubTasks.first.startDate;
                    }

                    project.leader = leaderController.text.trim();

                    project.hourType = hourTypeController.text.trim();

                    // ======================================
                    // SALVA
                    // ======================================

                    if (savingLinks) return;
                    setDialogState(() => savingLinks = true);
                    final previousFolderPath = linkEdit.previousFolder;
                    final previousExcelLink = linkEdit.previousExcel;
                    try {
                      final excelLink = ProjectFileService.editedReference(
                          excelController.text, previousExcelLink);
                      project.folderPath = ProjectFileService.editedReference(
                          folderController.text, previousFolderPath);
                      project.excelLink = excelLink;

                      await linkEdit.save(widget.firebaseService);

                      widget.onEditProject(
                        project,
                      );

                      if (mounted && context.mounted) {
                        _updateTableState(() {});
                      }

                      if (dialogContext.mounted) {
                        ScaffoldMessenger.of(
                          dialogContext,
                        ).showSnackBar(
                          SnackBar(
                            content: const Text(
                              'Trabalho salvo com sucesso no banco de dados!',
                            ),
                            backgroundColor: CoresApp.sucesso,
                          ),
                        );
                        Navigator.of(dialogContext).pop();
                      }
                    } catch (e) {
                      if (dialogContext.mounted) {
                        setDialogState(() => savingLinks = false);
                      }
                      var errorMessage = '$e';
                      if (dialogContext.mounted) {
                        ScaffoldMessenger.of(
                          dialogContext,
                        ).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Erro ao salvar no Firebase: $errorMessage',
                            ),
                            backgroundColor: CoresApp.erro,
                          ),
                        );
                      }
                    }
                  },
          ),
        ],
      ),
    );
  }
}
