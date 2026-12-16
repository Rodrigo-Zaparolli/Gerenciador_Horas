part of '../comentario_modal.dart';

/// Workspace layout and its original completion/cleanup callback.
extension _CommentWorkspace on _CommentSession {
  void _openWorkspace() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        AppAppearance.watch(dialogContext);

        return StatefulBuilder(
          builder: (context, setDialogState) {
            AppAppearance.watch(context);
            atualizarImagensComentario = () {
              if (context.mounted) {
                setDialogState(() {});
              }
            };

            // =========================================================
            // CARREGA CONFIGURAÇÕES SALVAS NO FIREBASE
            // =========================================================
            //
            // Executa somente uma vez ao abrir o modal.
            // Depois do carregamento, o Firebase passa a definir
            // quais etiquetas e campos do Excel serão exibidos.
            // =========================================================

            if (!configuracoesEdeskCarregadas &&
                !carregandoConfiguracoesEdesk) {
              WidgetsBinding.instance.addPostFrameCallback((_) async {
                if (!dialogContext.mounted) {
                  return;
                }

                await carregarConfiguracoesComentariosEdesk(
                  dialogContext,
                  setDialogState,
                );

                if (!dialogContext.mounted) {
                  return;
                }

                await carregarEtiquetaProjeto(
                  dialogContext,
                  setDialogState,
                );
              });
            }

            final tamanhoTela = MediaQuery.of(dialogContext).size;

            final bool telaMuitoPequena = tamanhoTela.width < 700;
            final bool telaCompacta = tamanhoTela.width < 1050;

            final double larguraPadrao =
                (tamanhoTela.width * 0.96).clamp(280.0, 1440.0).toDouble();

            final double alturaPadrao =
                (tamanhoTela.height * 0.97).clamp(320.0, 960.0).toDouble();

            final double larguraFinal = larguraCustomizada ?? larguraPadrao;

            final double alturaFinal = alturaCustomizada ?? alturaPadrao;

            final double paddingConteudo = telaMuitoPequena ? 8 : 12;
            final double paddingCard = telaMuitoPequena ? 10 : 12;

            Widget seletorTipoComentario() {
              return SizedBox(
                  width: 270,
                  child: CommentTypeSelector(
                    value: tipoComentario,
                    onChanged: (salvando || testandoEdesk || enviandoEdesk)
                        ? null
                        : (value) {
                            setDialogState(() {
                              tipoComentario = value;
                            });
                          },
                  ));
            }

            Widget botaoAcaoAnexo({
              required BuildContext context,
              required IconData icon,
              required String texto,
              required VoidCallback? onTap,
            }) {
              return InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(9),
                child: Container(
                  width: 110,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppPalette.surface,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: CoresApp.borda),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon, size: 18, color: CoresApp.textoPrincipal),
                      const SizedBox(width: 6),
                      Text(
                        texto,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: CoresApp.textoPrincipal,
                          fontSize: 9,
                          height: 1.2,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            Widget seletorImagemExcelAnexo() {
              return PopupMenuButton<Map<String, String>>(
                tooltip: 'Selecionar área da planilha para inserir',
                enabled: !(salvando ||
                    testandoEdesk ||
                    enviandoEdesk ||
                    carregandoExcel),
                color: CoresTelas.fundoModal,
                onSelected: (campo) async {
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
                  });
                  await carregarExcelProjeto(dialogContext, setDialogState);
                },
                itemBuilder: (context) {
                  final campos = camposExcelEtiquetaAtual();
                  if (campos.isEmpty) {
                    return [
                      PopupMenuItem<Map<String, String>>(
                        enabled: false,
                        child: Text(
                          'Nenhum campo do Excel configurado para "$etiquetaSelecionada".',
                          style: TextStyle(
                            color: CoresApp.textoSecundario,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ];
                  }
                  return campos
                      .map(
                        (campo) => PopupMenuItem<Map<String, String>>(
                          value: campo,
                          child: SizedBox(
                            width: 220,
                            child: Row(
                              children: [
                                Icon(
                                  Icons.table_view_outlined,
                                  size: 17,
                                  color: CoresApp.destaque,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        campo['nome']?.trim().isNotEmpty == true
                                            ? campo['nome']!.trim()
                                            : 'Campo sem nome',
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: CoresApp.textoPrincipal,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        campo['intervalo']
                                                ?.trim()
                                                .toUpperCase() ??
                                            '',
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
                      )
                      .toList();
                },
                child: Container(
                  width: 190,
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: AppPalette.surface,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: CoresApp.borda),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.table_view_outlined,
                        size: 20,
                        color: CoresApp.destaque,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Tabela do Excel',
                              style: TextStyle(
                                color: CoresApp.textoPrincipal,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              campoExcelSelecionado ?? 'Selecionar intervalo',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: CoresApp.textoSecundario,
                                fontSize: 9,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (carregandoExcel)
                        SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: CoresApp.destaque,
                          ),
                        )
                      else
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 17,
                          color: CoresApp.textoSecundario,
                        ),
                    ],
                  ),
                ),
              );
            }

            Widget construirPainelHistoricoIntegrado() => _CommentHistoryPanel(
                  comentariosRef: comentariosRef,
                  buscaHistorico: buscaHistorico,
                  onSearchChanged: (value) =>
                      setDialogState(() => buscaHistorico = value),
                  onDelete: (id) =>
                      excluirComentario(dialogContext, setDialogState, id),
                  onLoad: (selection) {
                    final dados = selection.dados;
                    final texto = selection.texto;
                    final imagem = selection.imagem;
                    final imagensSalvas = selection.imagens;
                    final blocosSalvos = selection.blocos;
                    final tipoSalvo = selection.tipo;
                    comentarioController.clear();
                    comentarioFocusNode.unfocus();
                    setDialogState(() {
                      comentarioSelecionadoId =
                          selection.editar ? selection.id : null;
                      idRascunhoParaSalvar = null;

                      percentualController.text =
                          (dados['percentualRealizado'] ?? '').toString();
                      additionalBlocks
                        ..clear()
                        ..addAll(CommentAdditionalBlock.restore(
                            dados['comentariosSeparados']));
                      if (dados['percentuaisTrabalhos'] is List) {
                        workPercentages.restore(dados['percentuaisTrabalhos']);
                      }
                      controllersBlocosTexto.clear();
                      focosBlocosTexto.clear();
                      blocosComentario
                        ..clear()
                        ..addAll(blocosSalvos
                            .map((e) => Map<String, String>.from(e)));
                      imagensBase64
                        ..clear()
                        ..addAll(imagensSalvas);
                      if (imagensBase64.isEmpty &&
                          imagem != null &&
                          imagem.isNotEmpty) {
                        imagensBase64.add(imagem);
                      }
                      imagemBase64 = imagensBase64.isNotEmpty
                          ? imagensBase64.last
                          : imagem;
                      carregarDocumentoComentario(
                        blocos: blocosSalvos,
                        texto: texto,
                        imagens: [
                          ...imagensSalvas,
                          if (imagensSalvas.isEmpty &&
                              imagem != null &&
                              imagem.isNotEmpty)
                            imagem,
                        ],
                      );
                      if (tipoSalvo != null &&
                          ['Interno', 'Externo', 'Padrão', 'Padrão (Interno)']
                              .contains(tipoSalvo)) {
                        tipoComentario = tipoSalvo;
                      }
                    });
                    comentarioFocusNode.requestFocus();
                  },
                );

            return Dialog(
              insetPadding: EdgeInsets.zero,
              backgroundColor: Colors.transparent,
              child: Transform.translate(
                offset: offsetModal,
                child: Center(
                  child: Stack(
                    children: [
                      Container(
                        width: larguraFinal,
                        height: alturaFinal,
                        constraints: BoxConstraints(
                          maxWidth: tamanhoTela.width,
                          maxHeight: tamanhoTela.height,
                        ),
                        decoration: BoxDecoration(
                          color: AppPalette.field,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: CoresApp.borda),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.35),
                              blurRadius: 30,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            // =================================================
                            // CABEÇALHO (Com função de arrastar/mover o modal)
                            // =================================================

                            _buildCommentHeader(
                                setDialogState: setDialogState,
                                telaMuitoPequena: telaMuitoPequena,
                                telaCompacta: telaCompacta,
                                dialogContext: dialogContext),

                            // =================================================
                            // CONTEÚDO PRINCIPAL (Flexível e Responsivo)
                            // =================================================

                            _buildCommentOptions(
                                paddingConteudo: paddingConteudo,
                                setDialogState: setDialogState,
                                dialogContext: dialogContext,
                                seletorTipoComentario: seletorTipoComentario),
                            Expanded(
                              child: Padding(
                                padding: EdgeInsets.all(paddingConteudo),
                                child: CommentBodyViewport(
                                    minimumHeight: telaCompacta ? 720 : 520,
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Expanded(
                                          child: Container(
                                            width: double.infinity,
                                            padding:
                                                EdgeInsets.all(paddingCard),
                                            decoration: BoxDecoration(
                                              color: AppPalette.surface,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              border: Border.all(
                                                  color: CoresApp.borda),
                                            ),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                const SizedBox.shrink(),
                                                if (telaCompacta) ...[
                                                  SizedBox(
                                                      height: 160,
                                                      child: PreviousSentCommentPanel(
                                                          reference:
                                                              commentReference,
                                                          editorChanges:
                                                              editorController,
                                                          currentText: () =>
                                                              editorController
                                                                  .document
                                                                  .toPlainText(),
                                                          compact: true)),
                                                  const SizedBox(height: 8),
                                                ],

                                                // Mantido oculto: os mesmos controles foram
                                                // reposicionados na seção de anexos abaixo.
                                                _buildCommentStages(
                                                    dialogContext:
                                                        dialogContext,
                                                    setDialogState:
                                                        setDialogState),

                                                const SizedBox(height: 10),

                                                CommentStagePanel(
                                                  compact: true,
                                                  autoLoad: true,
                                                  editorChanges:
                                                      editorController,
                                                  currentStageName: () =>
                                                      commentStageNameFromText(
                                                          editorController
                                                              .document
                                                              .toPlainText()),
                                                  load: loadCommentStages,
                                                  allowed: stageAllowed,
                                                  onInvalidated: () =>
                                                      commentStage = null,
                                                  disabled: salvando ||
                                                      testandoEdesk ||
                                                      enviandoEdesk,
                                                  onSelected: (stage) {
                                                    if (!stageAllowed()) {
                                                      return;
                                                    }
                                                    setDialogState(() =>
                                                        lastReferenceCorrection =
                                                            null);
                                                    if (!applyingReferenceCorrection) {
                                                      applyCommentStage(
                                                          editorController,
                                                          stage);
                                                    }
                                                    commentStage = stage;
                                                  },
                                                  onAutoSelected: (stage) {
                                                    if (!stageAllowed()) return;
                                                    if (!applyingReferenceCorrection &&
                                                        lastReferenceCorrection ==
                                                            null) {
                                                      applyCommentStage(
                                                          editorController,
                                                          stage);
                                                    }
                                                    commentStage = stage;
                                                  },
                                                ),

                                                // Descrição do comentário
                                                _buildCommentEditorActions(
                                                    dialogContext:
                                                        dialogContext,
                                                    setDialogState:
                                                        setDialogState,
                                                    seletorImagemExcelAnexo:
                                                        seletorImagemExcelAnexo,
                                                    botaoAcaoAnexo:
                                                        botaoAcaoAnexo),

                                                Wrap(
                                                    spacing: 8,
                                                    runSpacing: 4,
                                                    crossAxisAlignment:
                                                        WrapCrossAlignment
                                                            .center,
                                                    children: [
                                                      for (var i = 0;
                                                          i <
                                                              additionalBlocks
                                                                  .length;
                                                          i++)
                                                        InputChip(
                                                            label: Text(
                                                                '${additionalBlocks[i].title} \u00b7 separado'),
                                                            onPressed: (salvando ||
                                                                    testandoEdesk ||
                                                                    enviandoEdesk)
                                                                ? null
                                                                : () async {
                                                                    final value = await editCommentAdditionalBlock(
                                                                        dialogContext,
                                                                        modelosDescricao,
                                                                        project.subTasks ??
                                                                            [],
                                                                        initial:
                                                                            additionalBlocks[i]);
                                                                    if (value ==
                                                                            null ||
                                                                        !dialogContext
                                                                            .mounted ||
                                                                        !stageAllowed()) {
                                                                      return;
                                                                    }
                                                                    setDialogState(
                                                                        () {
                                                                      if (value
                                                                          .separate) {
                                                                        additionalBlocks[i] =
                                                                            value;
                                                                      } else {
                                                                        additionalBlocks
                                                                            .removeAt(i);
                                                                        final offset =
                                                                            editorController.document.length -
                                                                                1;
                                                                        final text =
                                                                            '\n${value.title}\n${value.text}\n';
                                                                        editorController.replaceText(
                                                                            offset,
                                                                            0,
                                                                            text,
                                                                            TextSelection.collapsed(offset: offset + text.length));
                                                                      }
                                                                    });
                                                                  },
                                                            onDeleted: (salvando ||
                                                                    testandoEdesk ||
                                                                    enviandoEdesk)
                                                                ? null
                                                                : () => setDialogState(() =>
                                                                    additionalBlocks
                                                                        .removeAt(
                                                                            i))),
                                                    ]),
                                                CommentWorkPercentagesEditor(
                                                  model: workPercentages,
                                                  enabled: !(salvando ||
                                                      testandoEdesk ||
                                                      enviandoEdesk),
                                                  changed: () =>
                                                      setDialogState(() {}),
                                                ),
                                                const SizedBox(height: 5),

                                                const SizedBox(height: 4),
                                                // Editor principal no estilo Word.
                                                // Ocupa TODO o espaço vertical livre do painel esquerdo.
                                                // A barra de anexos/ações permanece ancorada na parte inferior.
                                                Expanded(
                                                  child: Container(
                                                    width: double.infinity,
                                                    decoration: BoxDecoration(
                                                      color:
                                                          CoresTelas.fundoModal,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              8),
                                                      border: Border.all(
                                                          color:
                                                              CoresApp.borda),
                                                    ),
                                                    clipBehavior:
                                                        Clip.antiAlias,
                                                    child: Column(
                                                      children: [
                                                        // =================================================
                                                        // BARRA DE FORMATAÇÃO RICA
                                                        // A formatação é aplicada ao bloco de texto atual.
                                                        // Ao inserir uma tabela/imagem, o bloco é consolidado
                                                        // mantendo fonte, tamanho e estilos escolhidos.
                                                        // =================================================
                                                        _buildCommentEditorToolbar(
                                                            setDialogState:
                                                                setDialogState,
                                                            dialogContext:
                                                                dialogContext),
                                                        Expanded(
                                                            child:
                                                                CommentEditorComparisonLayout(
                                                          editor:
                                                              Column(children: [
                                                            _buildCommentEditorDocument(
                                                                dialogContext:
                                                                    dialogContext,
                                                                setDialogState:
                                                                    setDialogState),
                                                          ]),
                                                          comparison: CommentDateDifferencesPanel(
                                                              busy: salvando ||
                                                                  testandoEdesk ||
                                                                  enviandoEdesk,
                                                              onCorrect: () =>
                                                                  corrigirNomeEDatas(
                                                                      dialogContext,
                                                                      setDialogState),
                                                              onUndo: lastReferenceCorrection == null
                                                                  ? null
                                                                  : () => desfazerCorrecaoReferencia(
                                                                      dialogContext,
                                                                      setDialogState),
                                                              reference:
                                                                  commentReference,
                                                              editorChanges:
                                                                  editorController,
                                                              currentText: () =>
                                                                  editorController
                                                                      .document
                                                                      .toPlainText(),
                                                              enabled:
                                                                  modeloDescricaoSelecionado !=
                                                                      null),
                                                        )),
                                                      ],
                                                    ),
                                                  ),
                                                ),

                                                if (imagensBase64
                                                    .isNotEmpty) ...[
                                                  _buildCommentAttachments(
                                                      dialogContext:
                                                          dialogContext,
                                                      setDialogState:
                                                          setDialogState),
                                                ],
                                              ],
                                            ),
                                          ),
                                        ),
                                        if (!telaCompacta) ...[
                                          const SizedBox(width: 12),
                                          SizedBox(
                                              width: (larguraFinal * .32)
                                                  .clamp(280.0, 430.0),
                                              child: Column(children: [
                                                Expanded(
                                                    child: PreviousSentCommentPanel(
                                                        reference:
                                                            commentReference,
                                                        editorChanges:
                                                            editorController,
                                                        currentText: () =>
                                                            editorController
                                                                .document
                                                                .toPlainText())),
                                                if (historicoVisivel) ...[
                                                  const SizedBox(height: 8),
                                                  Expanded(
                                                      child:
                                                          construirPainelHistoricoIntegrado()),
                                                ],
                                              ])),
                                        ],
                                      ],
                                    )),
                              ),
                            ),
                            _buildCommentFooter(
                                paddingConteudo: paddingConteudo,
                                setDialogState: setDialogState,
                                dialogContext: dialogContext),
                          ],
                        ),
                      ),

                      // ===============================================================
                      // ALÇA DE REDIMENSIONAMENTO NO CANTO INFERIOR DIREITO
                      // ===============================================================

                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: MouseRegion(
                          cursor: SystemMouseCursors.resizeDownRight,
                          child: GestureDetector(
                            onPanUpdate: (details) {
                              setDialogState(() {
                                final novaLargura =
                                    larguraFinal + details.delta.dx;
                                final novaAltura =
                                    alturaFinal + details.delta.dy;

                                larguraCustomizada =
                                    novaLargura.clamp(400.0, tamanhoTela.width);
                                alturaCustomizada =
                                    novaAltura.clamp(350.0, tamanhoTela.height);
                              });
                            },
                            child: Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                color: CoresApp.destaque.withValues(alpha: 0.3),
                                borderRadius: const BorderRadius.only(
                                  topLeft: Radius.circular(8),
                                  bottomRight: Radius.circular(14),
                                ),
                              ),
                              child: Icon(
                                Icons.signal_cellular_null,
                                size: 12,
                                color: CoresApp.textoPrincipal,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(_dispose);
  }
}
