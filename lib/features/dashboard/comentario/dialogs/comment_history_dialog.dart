part of '../comentario_modal.dart';

/// Owns search, position and dimensions; persistence stays with the parent.
Future<void> _showCommentHistory(
  BuildContext parentContext, {
  required ProjectModel project,
  required CollectionReference<Map<String, dynamic>> Function() comentariosRef,
  required ValueChanged<_CommentHistorySelection> onLoad,
  required Future<void> Function(BuildContext, StateSetter, String) onDelete,
}) async {
  String buscaHistoricoModal = '';
  Offset offsetHistorico = Offset.zero;
  double? larguraHistoricoCustom;
  double? alturaHistoricoCustom;

  await showDialog<void>(
    context: parentContext,
    barrierDismissible: true,
    builder: (historicoContext) {
      AppAppearance.watch(historicoContext);

      return StatefulBuilder(
        builder: (context, setHistoricoState) {
          AppAppearance.watch(context);
          final tamanhoTela = MediaQuery.of(historicoContext).size;

          final double margem = tamanhoTela.width < 700 ? 8 : 16;
          final double larguraPadrao =
              (tamanhoTela.width - (margem * 2)).clamp(320.0, 950.0).toDouble();
          final double alturaPadrao = (tamanhoTela.height - (margem * 2))
              .clamp(420.0, 850.0)
              .toDouble();

          final double larguraFinal = larguraHistoricoCustom ?? larguraPadrao;
          final double alturaFinal = alturaHistoricoCustom ?? alturaPadrao;

          return Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: EdgeInsets.zero,
            child: Transform.translate(
              offset: offsetHistorico,
              child: Center(
                child: Stack(
                  children: [
                    Container(
                      width: larguraFinal,
                      height: alturaFinal,
                      decoration: BoxDecoration(
                        color: CoresTelas.fundoModal,
                        borderRadius: BorderRadius.circular(14),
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
                          GestureDetector(
                            onPanUpdate: (details) {
                              setHistoricoState(() {
                                offsetHistorico += details.delta;
                              });
                            },
                            child: Container(
                              height: 76,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 20),
                              decoration: BoxDecoration(
                                color: CoresTelas.fundoModal,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(14),
                                ),
                                border: Border(
                                  bottom: BorderSide(color: AppVisuals.divider),
                                ),
                              ),
                              child: Row(
                                children: [
                                  MouseRegion(
                                    cursor: SystemMouseCursors.move,
                                    child: Container(
                                      width: 42,
                                      height: 42,
                                      decoration: BoxDecoration(
                                        color: CoresApp.destaque
                                            .withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(9),
                                      ),
                                      child: Icon(
                                        Icons.open_with_rounded,
                                        color: CoresApp.destaque,
                                        size: 21,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Histórico de comentários',
                                          style: TextStyle(
                                            color: CoresApp.textoPrincipal,
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${project.id} - ${project.client}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: CoresApp.textoSecundario,
                                            fontSize: 10,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Fechar',
                                    onPressed: () {
                                      Navigator.of(historicoContext).pop();
                                    },
                                    icon: Icon(
                                      Icons.close_rounded,
                                      color: CoresApp.textoSecundario,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                            child: SizedBox(
                              height: 42,
                              child: TextField(
                                onChanged: (value) {
                                  setHistoricoState(() {
                                    buscaHistoricoModal =
                                        value.trim().toLowerCase();
                                  });
                                },
                                style: TextStyle(
                                  color: CoresApp.textoPrincipal,
                                  fontSize: 11,
                                ),
                                decoration: InputDecoration(
                                  hintText: 'Pesquisar comentários...',
                                  hintStyle: TextStyle(
                                    color: CoresApp.textoSecundario,
                                    fontSize: 11,
                                  ),
                                  prefixIcon: Icon(
                                    Icons.search_rounded,
                                    color: CoresApp.textoSecundario,
                                    size: 18,
                                  ),
                                  filled: true,
                                  fillColor: CoresApp.fundoSecundario,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: BorderSide(
                                      color: CoresApp.borda,
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: BorderSide(
                                      color: CoresApp.borda,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: BorderSide(
                                      color: CoresApp.destaque,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: StreamBuilder<
                                QuerySnapshot<Map<String, dynamic>>>(
                              stream: comentariosRef()
                                  .orderBy('dataHora', descending: true)
                                  .snapshots(),
                              builder: (context, snapshot) {
                                AppAppearance.watch(context);
                                if (snapshot.connectionState ==
                                    ConnectionState.waiting) {
                                  return Center(
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: CoresApp.destaque,
                                    ),
                                  );
                                }

                                if (snapshot.hasError) {
                                  return Center(
                                    child: Text(
                                      'Erro ao carregar comentários.',
                                      style: TextStyle(
                                        color: CoresApp.erro,
                                        fontSize: 12,
                                      ),
                                    ),
                                  );
                                }

                                final todosComentarios =
                                    snapshot.data?.docs ?? [];
                                final comentarios =
                                    todosComentarios.where((doc) {
                                  if (buscaHistoricoModal.isEmpty) {
                                    return true;
                                  }
                                  final dados = doc.data();
                                  final texto = dados['comentario']
                                          ?.toString()
                                          .toLowerCase() ??
                                      '';
                                  final tipo = dados['tipoComentario']
                                          ?.toString()
                                          .toLowerCase() ??
                                      '';
                                  final usuario = dados['usuario']
                                          ?.toString()
                                          .toLowerCase() ??
                                      '';

                                  return texto.contains(buscaHistoricoModal) ||
                                      tipo.contains(buscaHistoricoModal) ||
                                      usuario.contains(buscaHistoricoModal);
                                }).toList();

                                if (comentarios.isEmpty) {
                                  return Center(
                                    child: Text(
                                      buscaHistoricoModal.isEmpty
                                          ? 'Nenhum comentário salvo.'
                                          : 'Nenhum comentário encontrado.',
                                      style: TextStyle(
                                        color: CoresApp.textoSecundario,
                                        fontSize: 11,
                                      ),
                                    ),
                                  );
                                }

                                return ListView.separated(
                                  padding:
                                      const EdgeInsets.fromLTRB(16, 4, 16, 16),
                                  itemCount: comentarios.length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(height: 10),
                                  itemBuilder: (context, index) {
                                    final doc = comentarios[index];
                                    final dados = doc.data();
                                    final texto =
                                        dados['comentario']?.toString() ?? '';
                                    final status =
                                        dados['status']?.toString() ??
                                            'Pendente';
                                    final usuario =
                                        dados['usuario']?.toString() ?? '';
                                    final imagem =
                                        dados['imagemBase64']?.toString();
                                    final imagensSalvas =
                                        (dados['imagensBase64'] as List?)
                                                ?.map((e) => e.toString())
                                                .where((e) => e.isNotEmpty)
                                                .toList() ??
                                            <String>[];
                                    final blocosSalvos =
                                        (dados['blocosComentario'] as List?)
                                                ?.whereType<Map>()
                                                .map((e) => e.map((k, v) =>
                                                    MapEntry(k.toString(),
                                                        v.toString())))
                                                .toList() ??
                                            <Map<String, String>>[];
                                    final tipoSalvo =
                                        dados['tipoComentario']?.toString();
                                    final timestamp =
                                        dados['dataHora'] as Timestamp?;
                                    final dataHora = timestamp?.toDate();
                                    final enviado = status == 'Enviado';
                                    final erro = status == 'Erro';

                                    void carregar({required bool editar}) {
                                      _loadCommentHistorySelection(parentContext, _CommentHistorySelection(
                                        id: doc.id,
                                        dados: dados,
                                        texto: texto,
                                        imagem: imagem,
                                        imagens: imagensSalvas,
                                        blocos: blocosSalvos,
                                        tipo: tipoSalvo,
                                        editar: editar,
                                      ), doc.reference, onLoad);
                                      Navigator.of(historicoContext).pop();
                                    }

                                    final linhas = texto
                                        .split('\n')
                                        .where((l) => l.trim().isNotEmpty)
                                        .toList();
                                    final titulo = linhas.isNotEmpty
                                        ? linhas.first
                                        : 'Comentário com imagem';

                                    return Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: CoresApp.fundoSecundario,
                                        borderRadius: BorderRadius.circular(10),
                                        border:
                                            Border.all(color: CoresApp.borda),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              if (imagem != null &&
                                                  imagem.isNotEmpty)
                                                Container(
                                                  width: 95,
                                                  height: 62,
                                                  margin: const EdgeInsets.only(
                                                    right: 10,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color:
                                                        CoresTelas.fundoModal,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            7),
                                                    border: Border.all(
                                                      color: CoresApp.borda,
                                                    ),
                                                  ),
                                                  child: ClipRRect(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            6),
                                                    child: Image.memory(
                                                      base64Decode(imagem),
                                                      fit: BoxFit.contain,
                                                      errorBuilder:
                                                          (_, __, ___) =>
                                                              const SizedBox
                                                                  .shrink(),
                                                    ),
                                                  ),
                                                ),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      titulo,
                                                      maxLines: 2,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        color: CoresApp
                                                            .textoPrincipal,
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                    ),
                                                    if (dataHora != null) ...[
                                                      const SizedBox(height: 5),
                                                      Text(
                                                        formatCommentDateTime(
                                                          dataHora,
                                                        ),
                                                        style: TextStyle(
                                                          color: CoresApp
                                                              .textoSecundario,
                                                          fontSize: 9,
                                                        ),
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                              ),
                                              PopupMenuButton<String>(
                                                tooltip: 'Opções',
                                                color: CoresTelas.fundoModal,
                                                icon: Icon(
                                                  Icons.more_vert_rounded,
                                                  color:
                                                      CoresApp.textoSecundario,
                                                  size: 18,
                                                ),
                                                onSelected: (opcao) async {
                                                  if (opcao == 'editar') {
                                                    carregar(editar: true);
                                                    return;
                                                  }
                                                  if (opcao == 'reutilizar') {
                                                    carregar(editar: false);
                                                    return;
                                                  }
                                                  if (opcao == 'excluir') {
                                                    await onDelete(
                                                      historicoContext,
                                                      setHistoricoState,
                                                      doc.id,
                                                    );
                                                  }
                                                },
                                                itemBuilder: (context) =>
                                                    const [
                                                  PopupMenuItem<String>(
                                                    value: 'editar',
                                                    child: Row(
                                                      children: [
                                                        Icon(
                                                          Icons.edit_outlined,
                                                          size: 17,
                                                        ),
                                                        SizedBox(width: 8),
                                                        Text('Editar'),
                                                      ],
                                                    ),
                                                  ),
                                                  PopupMenuItem<String>(
                                                    value: 'reutilizar',
                                                    child: Row(
                                                      children: [
                                                        Icon(
                                                          Icons
                                                              .content_copy_outlined,
                                                          size: 17,
                                                        ),
                                                        SizedBox(width: 8),
                                                        Text('Reutilizar'),
                                                      ],
                                                    ),
                                                  ),
                                                  PopupMenuItem<String>(
                                                    value: 'excluir',
                                                    child: Row(
                                                      children: [
                                                        Icon(
                                                          Icons
                                                              .delete_outline_rounded,
                                                          size: 17,
                                                        ),
                                                        SizedBox(width: 8),
                                                        Text('Excluir'),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 5,
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 7,
                                                  vertical: 3,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: enviado
                                                      ? CoresApp.sucesso
                                                          .withValues(
                                                              alpha: 0.10)
                                                      : erro
                                                          ? CoresApp.erro
                                                              .withValues(
                                                                  alpha: 0.10)
                                                          : CoresApp.destaque
                                                              .withValues(
                                                                  alpha: 0.08),
                                                  borderRadius:
                                                      BorderRadius.circular(5),
                                                ),
                                                child: Text(
                                                  status,
                                                  style: TextStyle(
                                                    color: enviado
                                                        ? CoresApp.sucesso
                                                        : erro
                                                            ? CoresApp.erro
                                                            : CoresApp.destaque,
                                                    fontSize: 8,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                              if (tipoSalvo != null &&
                                                  tipoSalvo.isNotEmpty)
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 7,
                                                    vertical: 3,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    border: Border.all(
                                                      color: CoresApp.borda,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            5),
                                                  ),
                                                  child: Text(
                                                    tipoSalvo,
                                                    style: TextStyle(
                                                      color: CoresApp
                                                          .textoSecundario,
                                                      fontSize: 8,
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                          if (texto.trim().isNotEmpty) ...[
                                            const SizedBox(height: 8),
                                            Text(
                                              texto,
                                              maxLines: 5,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: CoresApp.textoSecundario,
                                                fontSize: 10,
                                                height: 1.3,
                                              ),
                                            ),
                                          ],
                                          if (usuario.isNotEmpty) ...[
                                            const SizedBox(height: 6),
                                            Text(
                                              usuario,
                                              style: TextStyle(
                                                color: CoresApp.textoSecundario,
                                                fontSize: 8,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: MouseRegion(
                        cursor: SystemMouseCursors.resizeDownRight,
                        child: GestureDetector(
                          onPanUpdate: (details) {
                            setHistoricoState(() {
                              final novaLargura =
                                  larguraFinal + details.delta.dx;
                              final novaAltura = alturaFinal + details.delta.dy;
                              larguraHistoricoCustom =
                                  novaLargura.clamp(320.0, tamanhoTela.width);
                              alturaHistoricoCustom =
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
  );
}
