part of '../comentario_modal.dart';

/// Original editor toolbar subtree, with explicit captured inputs.
extension _CommentWorkspaceEditorToolbar on _CommentSession {
  Widget _buildCommentEditorToolbar(
          {required void Function(void Function()) setDialogState,
          required BuildContext dialogContext}) =>
      Container(
        height: 42,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: CoresApp.fundoSecundario,
          border: Border(bottom: BorderSide(color: CoresApp.borda)),
        ),
        child: CommentEditorToolbar(
          formatting: Row(
            children: [
              SizedBox(
                width: 135,
                child: CommentFontPicker(
                  value: fonteComentario,
                  controller: editorController,
                  editorFocus: editorFocusNode,
                  onChanged: (font) =>
                      setDialogState(() => fonteComentario = font),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 62,
                child: DropdownButton<double>(
                  value: tamanhoFonteComentario,
                  isExpanded: true,
                  isDense: true,
                  underline: const SizedBox.shrink(),
                  dropdownColor: CoresTelas.fundoModal,
                  style:
                      TextStyle(color: CoresApp.textoPrincipal, fontSize: 11),
                  items: const [
                    9.0,
                    10.0,
                    11.0,
                    12.0,
                    14.0,
                    16.0,
                    18.0,
                    20.0,
                    24.0
                  ]
                      .map((t) => DropdownMenuItem(
                          value: t, child: Text('${t.toInt()}')))
                      .toList(),
                  onChanged: (v) {
                    if (v == null) {
                      return;
                    }
                    setDialogState(() => tamanhoFonteComentario = v);
                    aplicarFormatacaoNaSelecao();
                    focarEditorRicoAtivo();
                  },
                ),
              ),
              const VerticalDivider(width: 12, indent: 8, endIndent: 8),
              PopupMenuButton<Color>(
                tooltip: 'Cor da fonte',
                initialValue: corFonteComentario,
                onSelected: (cor) {
                  setDialogState(() => corFonteComentario = cor);
                  aplicarFormatacaoNaSelecao();
                  focarEditorRicoAtivo();
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                      value: Color(0xFF000000),
                      child:
                          _CorFonteItem(cor: Color(0xFF000000), nome: 'Preto')),
                ],
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.format_color_text,
                          size: 17, color: CoresApp.textoSecundario),
                      Container(
                          width: 17, height: 3, color: corFonteComentario),
                    ],
                  ),
                ),
              ),
              const VerticalDivider(width: 12, indent: 8, endIndent: 8),
              IconButton(
                tooltip: 'Negrito',
                icon: Icon(Icons.format_bold,
                    size: 17,
                    color: negritoComentario
                        ? CoresApp.destaque
                        : CoresApp.textoSecundario),
                onPressed: () {
                  setDialogState(() => negritoComentario = !negritoComentario);
                  aplicarFormatacaoNaSelecao();
                  focarEditorRicoAtivo();
                },
              ),
              IconButton(
                tooltip: 'Itálico',
                icon: Icon(Icons.format_italic,
                    size: 17,
                    color: italicoComentario
                        ? CoresApp.destaque
                        : CoresApp.textoSecundario),
                onPressed: () {
                  setDialogState(() => italicoComentario = !italicoComentario);
                  aplicarFormatacaoNaSelecao();
                  focarEditorRicoAtivo();
                },
              ),
              IconButton(
                tooltip: 'Sublinhado',
                icon: Icon(Icons.format_underlined,
                    size: 17,
                    color: sublinhadoComentario
                        ? CoresApp.destaque
                        : CoresApp.textoSecundario),
                onPressed: () {
                  setDialogState(
                      () => sublinhadoComentario = !sublinhadoComentario);
                  aplicarFormatacaoNaSelecao();
                  focarEditorRicoAtivo();
                },
              ),
              IconButton(
                tooltip: 'Tachado',
                icon: Icon(Icons.format_strikethrough,
                    size: 17,
                    color: tachadoComentario
                        ? CoresApp.destaque
                        : CoresApp.textoSecundario),
                onPressed: () {
                  setDialogState(() => tachadoComentario = !tachadoComentario);
                  aplicarFormatacaoNaSelecao();
                  focarEditorRicoAtivo();
                },
              ),
              const VerticalDivider(width: 12, indent: 8, endIndent: 8),
              IconButton(
                tooltip: 'Lista com marcadores',
                icon: Icon(Icons.format_list_bulleted,
                    size: 17, color: CoresApp.textoSecundario),
                onPressed: () {
                  editorController.formatSelection(
                    quill.Attribute.ul,
                  );
                  focarEditorRicoAtivo();
                },
              ),
              IconButton(
                tooltip: 'Lista numerada',
                icon: Icon(Icons.format_list_numbered,
                    size: 17, color: CoresApp.textoSecundario),
                onPressed: () {
                  editorController.formatSelection(
                    quill.Attribute.ol,
                  );
                  focarEditorRicoAtivo();
                },
              ),
              const VerticalDivider(width: 12, indent: 8, endIndent: 8),
              IconButton(
                  tooltip: 'Alinhar à esquerda',
                  icon: Icon(Icons.format_align_left,
                      size: 17,
                      color: alinhamentoComentario == TextAlign.left
                          ? CoresApp.destaque
                          : CoresApp.textoSecundario),
                  onPressed: () {
                    setDialogState(
                      () => alinhamentoComentario = TextAlign.left,
                    );
                    aplicarAlinhamentoComentario(
                      TextAlign.left,
                    );
                    focarEditorRicoAtivo();
                  }),
              IconButton(
                  tooltip: 'Centralizar',
                  icon: Icon(Icons.format_align_center,
                      size: 17,
                      color: alinhamentoComentario == TextAlign.center
                          ? CoresApp.destaque
                          : CoresApp.textoSecundario),
                  onPressed: () {
                    setDialogState(
                      () => alinhamentoComentario = TextAlign.center,
                    );
                    aplicarAlinhamentoComentario(
                      TextAlign.center,
                    );
                    focarEditorRicoAtivo();
                  }),
              IconButton(
                  tooltip: 'Alinhar à direita',
                  icon: Icon(Icons.format_align_right,
                      size: 17,
                      color: alinhamentoComentario == TextAlign.right
                          ? CoresApp.destaque
                          : CoresApp.textoSecundario),
                  onPressed: () {
                    setDialogState(
                      () => alinhamentoComentario = TextAlign.right,
                    );
                    aplicarAlinhamentoComentario(
                      TextAlign.right,
                    );
                    focarEditorRicoAtivo();
                  }),
              IconButton(
                  tooltip: 'Justificar',
                  icon: Icon(Icons.format_align_justify,
                      size: 17,
                      color: alinhamentoComentario == TextAlign.justify
                          ? CoresApp.destaque
                          : CoresApp.textoSecundario),
                  onPressed: () {
                    setDialogState(
                      () => alinhamentoComentario = TextAlign.justify,
                    );
                    aplicarAlinhamentoComentario(
                      TextAlign.justify,
                    );
                    focarEditorRicoAtivo();
                  }),
              const VerticalDivider(width: 12, indent: 8, endIndent: 8),
              IconButton(
                tooltip: 'Inserir imagem',
                icon: Icon(Icons.image_outlined,
                    size: 17, color: CoresApp.textoSecundario),
                onPressed: () =>
                    selecionarImagem(dialogContext, setDialogState),
              ),
            ],
          ),
          indicators: [
            if (PilotFeatureAccess.allows(
                uid: FirebaseAuth.instance.currentUser?.uid,
                email: FirebaseAuth.instance.currentUser?.email))
              IconButton(
                  tooltip: 'Inserir contato do cliente',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.contact_phone_outlined, size: 17),
                  onPressed: () =>
                      inserirContatoCliente(dialogContext, setDialogState)),
            for (final indicador in const [
              (
                nome: 'amarelo',
                dica: 'Inserir indicador amarelo',
              ),
              (
                nome: 'vermelho',
                dica: 'Inserir indicador vermelho',
              ),
              (
                nome: 'verde',
                dica: 'Inserir indicador verde',
              ),
            ])
              IconButton(
                tooltip: indicador.dica,
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  Icons.circle,
                  size: 13,
                  color: commentIndicatorColor(
                    indicador.nome,
                  ),
                ),
                onPressed: (salvando || testandoEdesk || enviandoEdesk)
                    ? null
                    : () async {
                        await inserirIndicador(
                          indicador.nome,
                          setDialogState,
                        );
                      },
              ),
          ],
        ),
      );
}
