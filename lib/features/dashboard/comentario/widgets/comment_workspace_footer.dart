part of '../comentario_modal.dart';

/// Original footer subtree, with explicit captured inputs.
extension _CommentWorkspaceFooter on _CommentSession {
  Widget _buildCommentFooter(
          {required double paddingConteudo,
          required void Function(void Function()) setDialogState,
          required BuildContext dialogContext}) =>
      Container(
          decoration: BoxDecoration(
            color: AppPalette.surface,
            border: Border(top: BorderSide(color: AppVisuals.divider)),
          ),
          padding: EdgeInsets.fromLTRB(paddingConteudo, 4, paddingConteudo, 16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(height: 8),
            const SizedBox(height: 2),
            const SizedBox(height: 10),

            // Rodapé com botões de ação responsivos
            LayoutBuilder(
              builder: (context, constraints) {
                AppAppearance.watch(context);
                final bool compacto = constraints.maxWidth < 650;

                final botoesEsquerda = Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: (salvando || testandoEdesk || enviandoEdesk)
                          ? null
                          : () => limparFormulario(setDialogState),
                      icon: const Icon(Icons.delete_outline_rounded, size: 16),
                      label:
                          const Text('Limpar', style: TextStyle(fontSize: 11)),
                    ),
                    ElevatedButton.icon(
                      onPressed: (salvando || testandoEdesk || enviandoEdesk)
                          ? null
                          : () =>
                              salvarComentario(dialogContext, setDialogState),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: CoresApp.sucesso,
                        foregroundColor: AppPalette.onPrimary,
                      ),
                      icon: salvando
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(
                              Icons.check_circle_rounded,
                              size: 16,
                            ),
                      label: Text(
                        salvando ? 'Salvando...' : 'Salvar',
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                  ],
                );

                final botoesDireita = Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    TextButton(
                        onPressed: (salvando || testandoEdesk || enviandoEdesk)
                            ? null
                            : () => Navigator.of(dialogContext).pop(),
                        child: const Text('Cancelar')),
                    OutlinedButton.icon(
                      onPressed: (salvando || testandoEdesk || enviandoEdesk)
                          ? null
                          : () => executarEdesk(
                                dialogContext: dialogContext,
                                setDialogState: setDialogState,
                                enviar: false,
                              ),
                      icon: testandoEdesk
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(
                              Icons.science_outlined,
                              size: 16,
                            ),
                      label: Text(
                        testandoEdesk ? 'Testando...' : 'Testar',
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                    OutlinedButton.icon(
                        onPressed: salvando || testandoEdesk || enviandoEdesk
                            ? null
                            : () => executarEdesk(
                                dialogContext: dialogContext,
                                setDialogState: setDialogState,
                                enviar: false,
                                adicionarFila: true),
                        icon: const Icon(Icons.playlist_add, size: 16),
                        label: const Text('Adicionar à fila')),
                    TextButton(
                        onPressed: salvando || testandoEdesk || enviandoEdesk
                            ? null
                            : () => CommentQueueDialog.show(dialogContext),
                        child: const Text('Fila de comentários')),
                    OutlinedButton.icon(
                        onPressed: salvando || testandoEdesk || enviandoEdesk
                            ? null
                            : () => enviarSomentePercentual(
                                dialogContext, setDialogState),
                        icon: const Icon(Icons.percent, size: 16),
                        label: const Text('Enviar só %')),
                    ElevatedButton.icon(
                      onPressed: (salvando || testandoEdesk || enviandoEdesk)
                          ? null
                          : () => executarEdesk(
                                dialogContext: dialogContext,
                                setDialogState: setDialogState,
                                enviar: true,
                              ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: CoresApp.destaque,
                        foregroundColor: AppPalette.onPrimary,
                      ),
                      icon: enviandoEdesk
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(
                              Icons.send_rounded,
                              size: 16,
                            ),
                      label: Text(
                        enviandoEdesk ? 'Enviando...' : 'Enviar comentário',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                );

                if (compacto) {
                  return Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      botoesEsquerda,
                      botoesDireita,
                    ],
                  );
                }

                return Row(
                  children: [
                    botoesEsquerda,
                    const Spacer(),
                    botoesDireita,
                  ],
                );
              },
            ),
          ]));
}
