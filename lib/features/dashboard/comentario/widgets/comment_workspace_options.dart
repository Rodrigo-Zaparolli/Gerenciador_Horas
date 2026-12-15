part of '../comentario_modal.dart';

/// Original options subtree, with explicit captured inputs.
extension _CommentWorkspaceOptions on _CommentSession {
  Widget _buildCommentOptions(
          {required double paddingConteudo,
          required void Function(void Function()) setDialogState,
          required BuildContext dialogContext,
          required Widget Function() seletorTipoComentario}) =>
      Padding(
          padding: EdgeInsets.fromLTRB(paddingConteudo, 8, paddingConteudo, 4),
          child: LayoutBuilder(
            builder: (context, constraints) {
              AppAppearance.watch(context);
              final bool compacto = constraints.maxWidth < 750;

              final seletorEtiqueta = Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ETIQUETA DO CHAMADO',
                    style: TextStyle(
                      color: CoresApp.textoSecundario,
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      SizedBox(
                        width: compacto ? 150 : constraints.maxWidth / 4 - 56,
                        height: 36,
                        child: DropdownButtonFormField<String>(
                          initialValue: etiquetaSelecionada,
                          isExpanded: true,
                          isDense: true,
                          dropdownColor: CoresTelas.fundoModal,
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: CoresTelas.fundoModal,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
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
                          style: TextStyle(
                            color: CoresApp.textoPrincipal,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                          items: etiquetasComentario.map((etiqueta) {
                            return DropdownMenuItem<String>(
                              value: etiqueta,
                              child: Text(etiqueta),
                            );
                          }).toList(),
                          onChanged:
                              (salvando || testandoEdesk || enviandoEdesk)
                                  ? null
                                  : (value) async {
                                      if (value == null) {
                                        return;
                                      }

                                      setDialogState(() {
                                        etiquetaSelecionada = value;
                                        campoExcelSelecionado = null;
                                        imagemExcelBase64 = null;
                                      });

                                      try {
                                        await salvarEtiquetaProjeto(
                                          value,
                                        );
                                      } catch (e) {
                                        debugPrint(
                                          'Erro ao salvar etiqueta E-Desk do projeto: $e',
                                        );
                                      }
                                    },
                        ),
                      ),
                      const SizedBox(
                        width: 4,
                      ),
                      SizedBox(
                        width: 36,
                        height: 36,
                        child: IconButton(
                          tooltip: 'Cadastrar e gerenciar etiquetas e modelos',
                          padding: EdgeInsets.zero,
                          visualDensity: VisualDensity.compact,
                          onPressed: (salvando ||
                                  testandoEdesk ||
                                  enviandoEdesk ||
                                  carregandoConfiguracoesEdesk)
                              ? null
                              : () => abrirConfiguracoesComentariosEdesk(
                                    dialogContext,
                                    setDialogState,
                                  ),
                          icon: Icon(
                            Icons.settings_outlined,
                            size: 18,
                            color: CoresApp.textoSecundario,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              );

              final nomesModelos = modelosDescricao
                  .map((modelo) => modelo['nome'] ?? '')
                  .where((nome) => nome.isNotEmpty)
                  .toSet()
                  .toList();

              final modeloSelecionadoValido = nomesModelos.contains(
                modeloDescricaoSelecionado,
              )
                  ? modeloDescricaoSelecionado
                  : null;

              final seletorModeloDescricao = Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'MODELO DE DESCRIÇÃO',
                    style: TextStyle(
                      color: CoresApp.textoSecundario,
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  SizedBox(
                    width: compacto
                        ? constraints.maxWidth.clamp(0.0, 300.0)
                        : double.infinity,
                    height: 36,
                    child: DropdownButtonFormField<String>(
                      initialValue: modeloSelecionadoValido,
                      isExpanded: true,
                      isDense: true,
                      hint: Text(
                        nomesModelos.isEmpty
                            ? 'Cadastre um modelo'
                            : 'Selecione um modelo',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: CoresApp.textoSecundario,
                          fontSize: 11,
                        ),
                      ),
                      dropdownColor: CoresTelas.fundoModal,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: CoresTelas.fundoModal,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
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
                      ),
                      style: TextStyle(
                        color: CoresApp.textoPrincipal,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                      items: nomesModelos
                          .map((nome) => DropdownMenuItem<String>(
                                value: nome,
                                child: Text(
                                  nome,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ))
                          .toList(),
                      onChanged: (salvando ||
                              testandoEdesk ||
                              enviandoEdesk ||
                              nomesModelos.isEmpty)
                          ? null
                          : (nome) {
                              if (nome == null) {
                                return;
                              }
                              inserirModeloDescricao(
                                nome,
                                dialogContext,
                                setDialogState,
                              );
                            },
                    ),
                  ),
                ],
              );

              if (compacto) {
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  children: [
                    seletorTipoComentario(),
                    seletorEtiqueta,
                    seletorModeloDescricao,
                  ],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(child: seletorTipoComentario()),
                  const SizedBox(width: 20),
                  Expanded(child: seletorEtiqueta),
                  const SizedBox(width: 20),
                  Expanded(flex: 2, child: seletorModeloDescricao),
                ],
              );
            },
          ));
}
