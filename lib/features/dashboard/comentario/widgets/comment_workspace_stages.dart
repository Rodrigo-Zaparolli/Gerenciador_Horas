part of '../comentario_modal.dart';

/// Original stages subtree, with explicit captured inputs.
extension _CommentWorkspaceStages on _CommentSession {
  Widget _buildCommentStages(
          {required BuildContext dialogContext,
          required void Function(void Function()) setDialogState}) =>
      Visibility(
        visible: false,
        child: Wrap(
          spacing: 10,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'USAR IMAGEM',
                  style: TextStyle(
                    color: CoresApp.textoSecundario,
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    PopupMenuButton<Map<String, String>>(
                      tooltip: 'Usar imagem do Excel',

                      enabled: !(salvando ||
                          testandoEdesk ||
                          enviandoEdesk ||
                          carregandoExcel),

                      color: CoresTelas.fundoModal,
                      elevation: 12,

                      offset: const Offset(0, 42),

                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: BorderSide(
                          color: CoresApp.borda,
                        ),
                      ),

                      onSelected: (campo) async {
                        final nome = campo['nome']?.trim() ?? '';
                        final intervalo =
                            campo['intervalo']?.trim().toUpperCase() ?? '';

                        if (intervalo.isEmpty) {
                          ScaffoldMessenger.of(dialogContext).showSnackBar(
                            SnackBar(
                              content: const Text(
                                'Este campo não possui um intervalo do Excel configurado.',
                              ),
                              backgroundColor: CoresApp.erro,
                            ),
                          );

                          return;
                        }

                        setDialogState(() {
                          campoExcelSelecionado = intervalo;

                          // Mantém as tabelas já adicionadas.
                          // Selecionar outro campo acrescenta uma nova imagem.
                        });

                        // No próximo bloco esta função será modificada
                        // para utilizar campoExcelSelecionado.
                        await carregarExcelProjeto(
                          dialogContext,
                          setDialogState,
                        );

                        debugPrint(
                          'Excel selecionado: $nome - $intervalo',
                        );
                      },

                      itemBuilder: (context) {
                        final campos = camposExcelEtiquetaAtual();

                        // -------------------------------------------------------------
                        // NENHUM CAMPO CONFIGURADO
                        // -------------------------------------------------------------

                        if (campos.isEmpty) {
                          return [
                            PopupMenuItem<Map<String, String>>(
                              enabled: false,
                              child: SizedBox(
                                width: 270,
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.info_outline_rounded,
                                      size: 17,
                                      color: CoresApp.textoSecundario,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Nenhum campo do Excel configurado para "$etiquetaSelecionada".',
                                        style: TextStyle(
                                          color: CoresApp.textoSecundario,
                                          fontSize: 10,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ];
                        }

                        // -------------------------------------------------------------
                        // CAMPOS CONFIGURADOS PARA A ETIQUETA
                        // -------------------------------------------------------------

                        return campos.map((campo) {
                          final nome = campo['nome']?.trim() ?? '';
                          final intervalo =
                              campo['intervalo']?.trim().toUpperCase() ?? '';

                          return PopupMenuItem<Map<String, String>>(
                            value: campo,
                            child: SizedBox(
                              width: 270,
                              child: Row(
                                children: [
                                  Container(
                                    width: 30,
                                    height: 30,
                                    decoration: BoxDecoration(
                                      color: CoresApp.destaque
                                          .withValues(alpha: 0.10),
                                      borderRadius: BorderRadius.circular(7),
                                    ),
                                    child: Icon(
                                      Icons.table_view_outlined,
                                      size: 16,
                                      color: CoresApp.destaque,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          nome.isEmpty
                                              ? 'Campo sem nome'
                                              : nome,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: CoresApp.textoPrincipal,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          intervalo,
                                          style: TextStyle(
                                            color: CoresApp.textoSecundario,
                                            fontSize: 9,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    size: 17,
                                    color: CoresApp.textoSecundario,
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList();
                      },

                      // ---------------------------------------------------------------
                      // APARÊNCIA DO BOTÃO
                      // ---------------------------------------------------------------

                      child: Container(
                        height: 38,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: CoresApp.borda,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (carregandoExcel)
                              SizedBox(
                                width: 15,
                                height: 15,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: CoresApp.destaque,
                                ),
                              )
                            else
                              Icon(
                                Icons.table_view_outlined,
                                size: 16,
                                color: CoresApp.destaque,
                              ),
                            const SizedBox(width: 8),
                            Text(
                              carregandoExcel
                                  ? 'Carregando Excel...'
                                  : 'Usar imagem do Excel',
                              style: TextStyle(
                                color: CoresApp.textoPrincipal,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 7),
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 17,
                              color: CoresApp.textoSecundario,
                            ),
                          ],
                        ),
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: (salvando || testandoEdesk || enviandoEdesk)
                          ? null
                          : () {
                              selecionarImagem(
                                dialogContext,
                                setDialogState,
                              );
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: CoresApp.destaque,
                        foregroundColor: AppPalette.onPrimary,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      icon: const Icon(
                        Icons.image_outlined,
                        size: 16,
                      ),
                      label: const Text(
                        'Buscar imagem',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                ),
              ],
            ),
          ],
        ),
      );
}
