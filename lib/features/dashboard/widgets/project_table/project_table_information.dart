part of '../tabela_projetos_widget.dart';

/// Preserves the existing table behavior and callbacks.
extension _ProjectTableInformation on _TabelaProjetosWidgetState {
  Future<void> _openProjectInfoDialog(ProjectModel project) async {
    final controller = _getInlineController(project);

    await showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (dialogContext) {
        AppAppearance.watch(dialogContext);

        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Container(
            width: 520,
            constraints: const BoxConstraints(maxWidth: 520),
            decoration: BoxDecoration(
              color: CoresTelas.campoFormulario,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: CoresApp.bordaSuave,
                width: TamanhosApp.espessuraBorda,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.30),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Cabeçalho do modal.
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 18, 14, 16),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: CoresApp.destaque.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.info_outline_rounded,
                          color: CoresApp.destaque,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Informações do Projeto',
                              style: TextStyle(
                                color: CoresApp.textoPrincipal,
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Projeto ${project.id}',
                              style: TextStyle(
                                color: CoresApp.textoSecundario,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Fechar',
                        onPressed: () => Navigator.of(dialogContext).pop(),
                        icon: Icon(
                          Icons.close_rounded,
                          color: CoresApp.textoSecundario,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                ),

                Divider(
                  height: 1,
                  thickness: 1,
                  color: CoresApp.bordaSuave,
                ),

                // Conteúdo editável.
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'INFORMAÇÕES ÚTEIS',
                        style: TextStyle(
                          color: CoresApp.textoSecundario,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: controller,
                        autofocus: true,
                        minLines: 5,
                        maxLines: 8,
                        style: TextStyle(
                          color: CoresApp.textoPrincipal,
                          fontSize: TamanhosApp.tabelaFonte,
                          height: 1.45,
                        ),
                        decoration: InputDecoration(
                          hintText:
                              'Adicione observações ou informações importantes sobre este projeto...',
                          hintStyle: TextStyle(
                            color: CoresApp.textoSecundario
                                .withValues(alpha: 0.55),
                            fontSize: 11,
                          ),
                          filled: true,
                          fillColor: CoresTelas.campoFormulario
                              .withValues(alpha: 0.55),
                          contentPadding: const EdgeInsets.all(14),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(
                              color: CoresApp.bordaSuave,
                              width: TamanhosApp.espessuraBorda,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(
                              color: CoresApp.bordaSuave,
                              width: TamanhosApp.espessuraBorda,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(
                              color: CoresApp.destaque,
                              width: 1.4,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                Divider(
                  height: 1,
                  thickness: 1,
                  color: CoresApp.bordaSuave,
                ),

                // Rodapé com as mesmas ações de cancelar e salvar.
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 14, 22, 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(dialogContext).pop(),
                        style: TextButton.styleFrom(
                          foregroundColor: CoresApp.textoSecundario,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 12,
                          ),
                        ),
                        child: const Text('Cancelar'),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        onPressed: () async {
                          final previousInfo = project.observacao;
                          project.observacao = controller.text.trim();

                          try {
                            await widget.firebaseService.salvarProjeto(project);
                            widget.onEditProject(project);
                            if (mounted) _updateTableState(() {});

                            if (dialogContext.mounted) {
                              Navigator.of(dialogContext).pop();
                            }

                            if (mounted && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: const Text(
                                    'Informação salva com sucesso!',
                                  ),
                                  backgroundColor: CoresApp.sucesso,
                                  duration: const Duration(seconds: 1),
                                ),
                              );
                            }
                          } catch (e) {
                            project.observacao = previousInfo;
                            if (mounted && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Erro ao salvar: $e'),
                                  backgroundColor: CoresApp.erro,
                                ),
                              );
                            }
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: CoresApp.destaque,
                          foregroundColor:
                              AppPalette.foregroundOn(CoresApp.destaque),
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(9),
                          ),
                        ),
                        icon: const Icon(Icons.save_rounded, size: 17),
                        label: const Text(
                          'Salvar',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
