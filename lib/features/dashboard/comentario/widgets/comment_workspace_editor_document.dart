part of '../comentario_modal.dart';

/// Original editor document subtree, with explicit captured inputs.
extension _CommentWorkspaceEditorDocument on _CommentSession {
  Widget _buildCommentEditorDocument(
          {required BuildContext dialogContext,
          required void Function(void Function()) setDialogState}) =>
      Expanded(
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            children: [
              if (carregandoExcel)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      SizedBox(width: 8),
                      Text('Adicionando nova tabela...'),
                    ],
                  ),
                ),
              if (!carregandoExcel && erroExcel != null)
                Row(children: [
                  Expanded(
                      child: Text(
                    erroExcel!,
                    style: TextStyle(color: CoresApp.erro, fontSize: 10),
                  )),
                  TextButton.icon(
                    onPressed: (salvando || testandoEdesk || enviandoEdesk)
                        ? null
                        : () => carregarExcelProjeto(
                            dialogContext, setDialogState,
                            refresh: true),
                    icon: const Icon(Icons.refresh, size: 16),
                    label: const Text('Tentar novamente'),
                  ),
                ]),
              if (blocosComentario.isNotEmpty &&
                  editorController.document.toDelta().toJson().isEmpty) ...[
                ...List.generate(
                  blocosComentario.length,
                  (index) {
                    final bloco = blocosComentario[index];
                    final tipo = bloco['tipo'] ?? '';
                    final valor = bloco['valor'] ?? '';

                    if (tipo == 'texto') {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: SizedBox(
                            width: double.infinity,
                            child: TextField(
                              key: ValueKey(
                                'bloco_texto_$index',
                              ),
                              controller: controllerParaBlocoTexto(bloco),
                              focusNode: focoParaBlocoTexto(bloco),
                              enabled: !testandoEdesk && !enviandoEdesk,
                              maxLines: null,
                              minLines: 1,
                              textAlign: commentBlockAlignment(bloco),
                              style: estiloDoBloco(bloco),
                              decoration: const InputDecoration(
                                isDense: true,
                                contentPadding: EdgeInsets.zero,
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                              ),
                              onTap: () {
                                setDialogState(() {
                                  fonteComentario = bloco['fonte'] ?? 'Roboto';
                                  tamanhoFonteComentario =
                                      double.tryParse(bloco['tamanho'] ?? '') ??
                                          11;
                                  negritoComentario =
                                      bloco['negrito'] == 'true';
                                  italicoComentario =
                                      bloco['italico'] == 'true';
                                  sublinhadoComentario =
                                      bloco['sublinhado'] == 'true';
                                  tachadoComentario =
                                      bloco['tachado'] == 'true';
                                  corFonteComentario = corDoBloco(bloco);
                                });
                              },
                              onChanged: (novoValor) {
                                bloco['valor'] = novoValor;
                              },
                            ),
                          ),
                        ),
                      );
                    }

                    // Indicador criado pelo próprio editor.
                    // Fica na mesma linha do texto e possui
                    // controles independentes de tamanho.
                    if (bloco['indicador'] == 'true') {
                      final rotuloInline = bloco['rotuloInline'] ?? '';
                      final largura =
                          double.tryParse(bloco['larguraIndicador'] ?? '') ??
                              90.0;
                      final altura =
                          double.tryParse(bloco['alturaIndicador'] ?? '') ??
                              18.0;

                      return Padding(
                        padding: const EdgeInsets.only(
                          bottom: 2,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            if (rotuloInline.isNotEmpty)
                              SizedBox(
                                width: 160,
                                child: TextFormField(
                                  key: ValueKey(
                                    'rotulo_indicador_$index',
                                  ),
                                  initialValue: rotuloInline,
                                  enabled: !testandoEdesk && !enviandoEdesk,
                                  maxLines: null,
                                  minLines: 1,
                                  style: estiloDoBloco(
                                    bloco,
                                  ),
                                  decoration: const InputDecoration(
                                    isDense: true,
                                    contentPadding: EdgeInsets.zero,
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                  ),
                                  onChanged: (novoValor) {
                                    bloco['rotuloInline'] = novoValor;
                                  },
                                ),
                              ),
                            if (rotuloInline.isNotEmpty)
                              const SizedBox(width: 5),
                            Image(
                              image:
                                  editorImages.provider(dialogContext, valor)!,
                              gaplessPlayback: true,
                              width: largura,
                              height: altura,
                              fit: BoxFit.contain,
                            ),
                            const SizedBox(width: 5),
                            SizedBox(
                              width: 24,
                              height: 24,
                              child: IconButton(
                                padding: EdgeInsets.zero,
                                tooltip: 'Diminuir indicador',
                                icon: Icon(
                                  Icons.remove_circle_outline,
                                  size: 16,
                                  color: CoresApp.textoSecundario,
                                ),
                                onPressed: () async {
                                  await redimensionarIndicador(
                                    index,
                                    0.85,
                                    setDialogState,
                                  );
                                },
                              ),
                            ),
                            SizedBox(
                              width: 24,
                              height: 24,
                              child: IconButton(
                                padding: EdgeInsets.zero,
                                tooltip: 'Aumentar indicador',
                                icon: Icon(
                                  Icons.add_circle_outline,
                                  size: 16,
                                  color: CoresApp.destaque,
                                ),
                                onPressed: () async {
                                  await redimensionarIndicador(
                                    index,
                                    1.15,
                                    setDialogState,
                                  );
                                },
                              ),
                            ),
                            SizedBox(
                              width: 24,
                              height: 24,
                              child: IconButton(
                                padding: EdgeInsets.zero,
                                tooltip: 'Remover indicador',
                                icon: Icon(
                                  Icons.delete_outline_rounded,
                                  size: 16,
                                  color: CoresApp.erro,
                                ),
                                onPressed: () {
                                  setDialogState(() {
                                    final removida = valor;
                                    blocosComentario.removeAt(index);
                                    imagensBase64.remove(removida);
                                    imagemBase64 = imagensBase64.isNotEmpty
                                        ? imagensBase64.last
                                        : null;
                                  });
                                },
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    // Imagem que veio do Ctrl+V da linha
                    // "Situação do Projeto:". Ela é exibida
                    // pequena e na mesma linha do rótulo.
                    if (bloco['inline'] == 'true') {
                      final rotuloInline = bloco['rotuloInline'] ?? '';

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(
                              rotuloInline,
                              style: estiloDoBloco(
                                bloco,
                              ),
                            ),
                            const SizedBox(
                              width: 5,
                            ),
                            Container(
                              constraints: const BoxConstraints(
                                maxWidth: 120,
                                maxHeight: 26,
                              ),
                              child: Image.memory(
                                base64Decode(
                                  valor,
                                ),
                                fit: BoxFit.contain,
                              ),
                            ),
                            const SizedBox(
                              width: 4,
                            ),
                            SizedBox(
                              width: 24,
                              height: 24,
                              child: IconButton(
                                padding: EdgeInsets.zero,
                                tooltip: 'Remover esta imagem',
                                icon: Icon(
                                  Icons.delete_outline_rounded,
                                  size: 16,
                                  color: CoresApp.erro,
                                ),
                                onPressed: () {
                                  setDialogState(() {
                                    final removida = valor;
                                    blocosComentario.removeAt(index);
                                    imagensBase64.remove(removida);
                                    imagemBase64 = imagensBase64.isNotEmpty
                                        ? imagensBase64.last
                                        : null;
                                  });
                                },
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    // Imagem/tabela comum do descritivo.
                    // A largura é ajustável somente na interface.
                    // A altura acompanha automaticamente a proporção
                    // real da imagem, sem reservar espaço vazio acima
                    // ou abaixo.
                    final larguraImagem = double.tryParse(
                          bloco['larguraImagemEditor'] ?? '',
                        ) ??
                        760.0;

                    return Padding(
                      padding: const EdgeInsets.only(
                        bottom: 2,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Flexible(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Image(
                                image: editorImages.provider(
                                    dialogContext, valor)!,
                                width: larguraImagem,
                                fit: BoxFit.contain,
                                gaplessPlayback: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),

                          // Controles locais do editor.
                          // Não são persistidos como conteúdo e não
                          // seguem para o comentário do E-Desk.
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 24,
                                height: 24,
                                child: IconButton(
                                  padding: EdgeInsets.zero,
                                  tooltip: 'Diminuir imagem',
                                  icon: Icon(
                                    Icons.remove_circle_outline,
                                    size: 16,
                                    color: CoresApp.textoSecundario,
                                  ),
                                  onPressed: () {
                                    redimensionarImagemEditor(
                                      index,
                                      0.85,
                                      setDialogState,
                                    );
                                  },
                                ),
                              ),
                              SizedBox(
                                width: 24,
                                height: 24,
                                child: IconButton(
                                  padding: EdgeInsets.zero,
                                  tooltip: 'Aumentar imagem',
                                  icon: Icon(
                                    Icons.add_circle_outline,
                                    size: 16,
                                    color: CoresApp.destaque,
                                  ),
                                  onPressed: () {
                                    redimensionarImagemEditor(
                                      index,
                                      1.15,
                                      setDialogState,
                                    );
                                  },
                                ),
                              ),
                              SizedBox(
                                width: 24,
                                height: 24,
                                child: IconButton(
                                  padding: EdgeInsets.zero,
                                  tooltip: 'Remover esta imagem',
                                  icon: Icon(
                                    Icons.delete_outline_rounded,
                                    size: 16,
                                    color: CoresApp.erro,
                                  ),
                                  onPressed: () {
                                    setDialogState(() {
                                      removerImagemDoComentario(valor);
                                    });
                                  },
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
              Expanded(
                child: Shortcuts(
                  shortcuts: const {
                    SingleActivator(
                      LogicalKeyboardKey.keyV,
                      control: true,
                    ): _ColarComentarioIntent(),
                  },
                  child: Actions(
                    actions: {
                      _ColarComentarioIntent: kIsWeb
                          ? BrowserCommentPasteAction()
                          : CallbackAction<_ColarComentarioIntent>(
                              onInvoke: (intent) {
                                colarConteudoRicoDoClipboard(
                                  setDialogState,
                                );
                                return null;
                              },
                            ),
                    },
                    child: WritingReviewTarget(
                      focusNode: editorFocusNode,
                      readText: () => editorController.document.toPlainText(),
                      applyText: (text) =>
                          applyCommentWritingReview(editorController, text),
                      child: commentEditor(
                          controller: editorController,
                          focusNode: editorFocusNode,
                          fallback: quill.QuillEditor.basic(
                            controller: editorController,
                            focusNode: editorFocusNode,
                            scrollController: editorScrollController,
                            config: quill.QuillEditorConfig(
                              // Quill 11.6 hook runs before its one-character Tab handling.
                              // ignore: experimental_member_use
                              onKeyPressed: (event, node) =>
                                  handleCommentTab(editorController, event),
                              customShortcuts:
                                  kIsWeb ? browserCommentPasteShortcuts : null,
                              customActions:
                                  kIsWeb ? browserCommentPasteActions() : null,
                              placeholder:
                                  'Digite sua resposta ou atualização para o E-Desk...',
                              padding: const EdgeInsets.all(
                                8,
                              ),
                              embedBuilders: embedBuilders,
                            ),
                          )),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}
