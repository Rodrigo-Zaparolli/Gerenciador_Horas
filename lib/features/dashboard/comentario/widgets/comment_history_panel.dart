part of '../comentario_modal.dart';

/// Wide-screen history presentation. The parent retains search state,
/// editor restoration and persistence; this widget only renders and delegates.
class _CommentHistoryPanel extends StatelessWidget {
  const _CommentHistoryPanel(
      {required this.comentariosRef,
      required this.buscaHistorico,
      required this.onSearchChanged,
      required this.onLoad,
      required this.onDelete});
  final CollectionReference<Map<String, dynamic>> Function() comentariosRef;
  final String buscaHistorico;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<_CommentHistorySelection> onLoad;
  final Future<void> Function(String) onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 320,
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: CoresApp.borda),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              children: [
                Icon(Icons.forum_outlined, size: 18, color: CoresApp.destaque),
                const SizedBox(width: 8),
                Text(
                  'Histórico do projeto',
                  style: TextStyle(
                    color: CoresApp.textoPrincipal,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: CoresApp.destaque.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: comentariosRef().snapshots(),
                    builder: (context, snapshot) {
                      AppAppearance.watch(context);
                      return Text('${snapshot.data?.docs.length ?? 0}',
                          style: TextStyle(
                              color: CoresApp.destaque,
                              fontSize: 10,
                              fontWeight: FontWeight.bold));
                    },
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
            child: TextField(
              onChanged: (value) {
                onSearchChanged(value.trim().toLowerCase());
              },
              style: TextStyle(
                color: CoresApp.textoPrincipal,
                fontSize: 11,
              ),
              decoration: InputDecoration(
                isDense: true,
                hintText: 'Buscar nos comentários...',
                hintStyle: TextStyle(
                  color: CoresApp.textoSecundario,
                  fontSize: 10,
                ),
                prefixIcon: Icon(Icons.search_rounded,
                    size: 18, color: CoresApp.textoSecundario),
                filled: true,
                fillColor: AppPalette.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(9),
                  borderSide: BorderSide(color: CoresApp.borda),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(9),
                  borderSide: BorderSide(color: CoresApp.borda),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(9),
                  borderSide: BorderSide(color: CoresApp.destaque),
                ),
              ),
            ),
          ),
          Divider(height: 1, color: CoresApp.borda),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: comentariosRef()
                  .orderBy('dataHora', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                AppAppearance.watch(context);
                if (snapshot.connectionState == ConnectionState.waiting) {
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
                        fontSize: 11,
                      ),
                    ),
                  );
                }

                final docs = (snapshot.data?.docs ?? []).where((doc) {
                  if (buscaHistorico.isEmpty) return true;
                  final dados = doc.data();
                  final texto =
                      dados['comentario']?.toString().toLowerCase() ?? '';
                  final usuario =
                      dados['usuario']?.toString().toLowerCase() ?? '';
                  final tipo =
                      dados['tipoComentario']?.toString().toLowerCase() ?? '';
                  return texto.contains(buscaHistorico) ||
                      usuario.contains(buscaHistorico) ||
                      tipo.contains(buscaHistorico);
                }).toList();

                if (docs.isEmpty) {
                  return Center(
                    child: Text(
                      buscaHistorico.isEmpty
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
                  padding: const EdgeInsets.all(12),
                  itemCount: docs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final dados = doc.data();
                    final texto = dados['comentario']?.toString() ?? '';
                    final usuario = dados['usuario']?.toString() ?? 'Usuário';
                    final status = dados['status']?.toString() ?? 'Pendente';
                    final timestamp = dados['dataHora'] as Timestamp?;
                    final dataHora = timestamp?.toDate();
                    final imagem = dados['imagemBase64']?.toString();
                    final imagensSalvas = (dados['imagensBase64'] as List?)
                            ?.map((e) => e.toString())
                            .where((e) => e.isNotEmpty)
                            .toList() ??
                        <String>[];
                    final blocosSalvos = (dados['blocosComentario'] as List?)
                            ?.whereType<Map>()
                            .map((e) => e.map(
                                (k, v) => MapEntry(k.toString(), v.toString())))
                            .toList() ??
                        <Map<String, String>>[];
                    final tipoSalvo = dados['tipoComentario']?.toString();
                    final iniciais = usuario
                        .split(RegExp(r'\s+'))
                        .where((e) => e.isNotEmpty)
                        .take(2)
                        .map((e) => e[0].toUpperCase())
                        .join();

                    void carregarComentario({required bool editar}) {
                      _loadCommentHistorySelection(context, _CommentHistorySelection(
                        id: doc.id,
                        dados: dados,
                        texto: texto,
                        imagem: imagem,
                        imagens: imagensSalvas,
                        blocos: blocosSalvos,
                        tipo: tipoSalvo,
                        editar: editar,
                      ), doc.reference, onLoad);
                    }

                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppPalette.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: CoresApp.borda),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 17,
                                backgroundColor:
                                    CoresApp.destaque.withValues(alpha: 0.18),
                                child: Text(
                                  iniciais.isEmpty ? 'U' : iniciais,
                                  style: TextStyle(
                                    color: CoresApp.textoPrincipal,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Text(
                                  usuario,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: CoresApp.textoPrincipal,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              if (dataHora != null)
                                Text(
                                  formatCommentDateTime(dataHora),
                                  style: TextStyle(
                                    color: CoresApp.textoSecundario,
                                    fontSize: 8,
                                  ),
                                ),
                              PopupMenuButton<String>(
                                tooltip: 'Opções',
                                color: CoresTelas.fundoModal,
                                icon: Icon(Icons.more_vert_rounded,
                                    size: 17, color: CoresApp.textoSecundario),
                                onSelected: (opcao) async {
                                  if (opcao == 'editar') {
                                    carregarComentario(editar: true);
                                  } else if (opcao == 'reutilizar') {
                                    carregarComentario(editar: false);
                                  } else if (opcao == 'excluir') {
                                    await onDelete(doc.id);
                                  }
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(
                                      value: 'editar', child: Text('Editar')),
                                  PopupMenuItem(
                                      value: 'reutilizar',
                                      child: Text('Reutilizar')),
                                  PopupMenuItem(
                                      value: 'excluir', child: Text('Excluir')),
                                ],
                              ),
                            ],
                          ),
                          if (texto.trim().isNotEmpty) ...[
                            const SizedBox(height: 9),
                            Text(
                              texto,
                              maxLines: 5,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: CoresApp.textoPrincipal,
                                fontSize: 10,
                                height: 1.35,
                              ),
                            ),
                          ],
                          if (imagem != null && imagem.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                width: double.infinity,
                                constraints:
                                    const BoxConstraints(maxHeight: 150),
                                color: AppPalette.field,
                                child: Image.memory(
                                  base64Decode(imagem),
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) =>
                                      const SizedBox.shrink(),
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 9),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 7, vertical: 3),
                                decoration: BoxDecoration(
                                  color:
                                      CoresApp.destaque.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Text(
                                  status,
                                  style: TextStyle(
                                    color: CoresApp.destaque,
                                    fontSize: 8,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              if (tipoSalvo != null &&
                                  tipoSalvo.isNotEmpty) ...[
                                const SizedBox(width: 6),
                                Text(
                                  tipoSalvo,
                                  style: TextStyle(
                                    color: CoresApp.textoSecundario,
                                    fontSize: 8,
                                  ),
                                ),
                              ],
                            ],
                          ),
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
    );
  }
}
