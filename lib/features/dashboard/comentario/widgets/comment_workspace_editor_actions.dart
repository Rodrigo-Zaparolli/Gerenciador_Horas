part of '../comentario_modal.dart';

/// Original editor actions subtree, with explicit captured inputs.
extension _CommentWorkspaceEditorActions on _CommentSession {
  Widget _buildCommentEditorActions(
          {required BuildContext dialogContext,
          required void Function(void Function()) setDialogState,
          required Widget Function() seletorImagemExcelAnexo,
          required Widget Function(
                  {required BuildContext context,
                  required IconData icon,
                  required void Function()? onTap,
                  required String texto})
              botaoAcaoAnexo}) =>
      LayoutBuilder(
        builder: (context, constraints) {
          AppAppearance.watch(context);
          final title = Row(
            children: [
              Text(
                'Descrição do comentário',
                style: TextStyle(
                  color: CoresApp.textoSecundario,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              TextButton.icon(
                  onPressed: (salvando || testandoEdesk || enviandoEdesk)
                      ? null
                      : () async {
                          final block = await editCommentAdditionalBlock(
                              dialogContext,
                              modelosDescricao,
                              project.subTasks ?? []);
                          if (block == null ||
                              !dialogContext.mounted ||
                              !stageAllowed()) {
                            return;
                          }
                          setDialogState(() {
                            if (block.separate) {
                              additionalBlocks.add(block);
                            } else {
                              final offset =
                                  editorController.document.length - 1;
                              final text = '\n${block.title}\n${block.text}\n';
                              editorController.replaceText(
                                  offset,
                                  0,
                                  text,
                                  TextSelection.collapsed(
                                      offset: offset + text.length));
                            }
                          });
                        },
                  icon: const Icon(Icons.add_comment_outlined, size: 18),
                  label: const Text('Adicionar bloco')),
              const SizedBox(width: 12),
              const Spacer(),
              // Atualiza somente o contador de caracteres.
              //
              // Antes, cada tecla chamava setDialogState(),
              // reconstruindo todo o modal e causando o efeito
              // visual de "piscar" durante a digitação.
              ValueListenableBuilder<int>(
                valueListenable: contadorCaracteresComentario,
                builder: (
                  context,
                  quantidadeCaracteres,
                  child,
                ) {
                  AppAppearance.watch(context);

                  return Text(
                    '$quantidadeCaracteres / 2000',
                    style: TextStyle(
                      color: CoresApp.textoSecundario,
                      fontSize: 9,
                    ),
                  );
                },
              ),
            ],
          );
          final attachments = Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: InkWell(
                  onTap: (salvando || testandoEdesk || enviandoEdesk)
                      ? null
                      : () => selecionarImagem(
                            dialogContext,
                            setDialogState,
                          ),
                  borderRadius: BorderRadius.circular(9),
                  child: Container(
                    height: 40,
                    // Sem padding vertical: com a borda sobrariam 26px para dois textos de ~29px.
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: AppPalette.surface,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color: CoresApp.borda,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: CoresApp.destaque.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(7),
                            border: Border.all(
                              color: CoresApp.borda,
                            ),
                          ),
                          child: Icon(
                            Icons.image_outlined,
                            color: CoresApp.destaque,
                            size: 17,
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Imagem',
                                style: TextStyle(
                                  color: CoresApp.textoPrincipal,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                imagensBase64.isEmpty
                                    ? 'Selecionar imagem'
                                    : '${imagensBase64.length} arquivo(s)',
                                style: TextStyle(
                                  color: CoresApp.textoSecundario,
                                  fontSize: 9,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              seletorImagemExcelAnexo(),
              const SizedBox(width: 8),
              botaoAcaoAnexo(
                context: dialogContext,
                icon: Icons.content_paste_rounded,
                texto: 'Colar Ctrl+V',
                onTap: (salvando || testandoEdesk || enviandoEdesk)
                    ? null
                    : () => colarConteudoRicoDoClipboard(
                          setDialogState,
                        ),
              ),
            ],
          );
          if (constraints.maxWidth < 980) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [title, const SizedBox(height: 8), attachments],
            );
          }
          return Row(
            children: [
              Expanded(child: title),
              const SizedBox(width: 20),
              SizedBox(width: 490, child: attachments),
            ],
          );
        },
      );
}
