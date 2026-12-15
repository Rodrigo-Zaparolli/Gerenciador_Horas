part of '../comentario_modal.dart';

/// Editor operations for a single comment session.
extension _CommentSessionEditor on _CommentSession {
  bool validarPercentual(BuildContext context) {
    try {
      workPercentages.values;
      return true;
    } on FormatException catch (error) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
      return false;
    }
  }

  void aplicarFormatacaoNaSelecao() {
    final atributos = <quill.Attribute<dynamic>>[
      quill.Attribute.clone(quill.Attribute.font, fonteComentario),
      quill.Attribute.clone(
        quill.Attribute.size,
        tamanhoFonteComentario.toString(),
      ),
      quill.Attribute.clone(
        quill.Attribute.bold,
        negritoComentario ? true : null,
      ),
      quill.Attribute.clone(
        quill.Attribute.italic,
        italicoComentario ? true : null,
      ),
      quill.Attribute.clone(
        quill.Attribute.underline,
        sublinhadoComentario ? true : null,
      ),
      quill.Attribute.clone(
        quill.Attribute.strikeThrough,
        tachadoComentario ? true : null,
      ),
      quill.Attribute.clone(
        quill.Attribute.color,
        '#${(corFonteComentario.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}',
      ),
    ];

    for (final atributo in atributos) {
      editorController.formatSelection(atributo);
    }
  }

  void focarEditorRicoAtivo() {
    editorFocusNode.requestFocus();
  }

  void aplicarAlinhamentoComentario(TextAlign alinhamento) {
    alinhamentoComentario = alinhamento;
    final atributo = switch (alinhamento) {
      TextAlign.center => quill.Attribute.centerAlignment,
      TextAlign.right => quill.Attribute.rightAlignment,
      TextAlign.justify => quill.Attribute.justifyAlignment,
      _ => quill.Attribute.leftAlignment,
    };
    editorController.formatSelection(atributo);
  }

  Color corDoBloco(Map<String, String> bloco) => const Color(0xFF000000);

  void carregarDocumentoComentario({
    List<Map<String, String>>? blocos,
    String texto = '',
    List<String> imagens = const [],
    List<dynamic>? deltaSalvo,
  }) {
    final operacoes = deltaSalvo ??
        commentDeltaFromBlocks(
          blocos != null && blocos.isNotEmpty
              ? blocos
              : [
                  if (texto.isNotEmpty)
                    {
                      'tipo': 'texto',
                      'valor': texto,
                    },
                  ...imagens.map(
                    (imagem) => {
                      'tipo': 'imagem',
                      'valor': imagem,
                    },
                  ),
                ],
        );
    editorController.document = quill.Document.fromJson(operacoes);
    contadorCaracteresComentario.value =
        editorController.document.toPlainText().replaceAll('\uFFFC', '').length;
  }

  void sincronizarEstadoEditor() {
    final blocos = commentBlocksFromDocument(editorController.document);
    blocosComentario
      ..clear()
      ..addAll(blocos);
    imagensBase64
      ..clear()
      ..addAll(
        blocos
            .where((bloco) => bloco['tipo'] == 'imagem')
            .map((bloco) => bloco['valor'] ?? '')
            .where((imagem) => imagem.isNotEmpty),
      );
    imagemBase64 = imagensBase64.isNotEmpty ? imagensBase64.last : null;
    CommentEditorImages.retainPresent(
        editorController, imagensExcelBase64, intervalosExcelAdicionados);
    imagemExcelBase64 =
        imagensExcelBase64.isEmpty ? null : imagensExcelBase64.last;
    if (!listEquals(imagensEditorAnteriores, imagensBase64)) {
      imagensEditorAnteriores = List<String>.from(imagensBase64);
      if (!atualizacaoImagensPendente) {
        atualizacaoImagensPendente = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          atualizacaoImagensPendente = false;
          atualizarImagensComentario?.call();
        });
      }
    }

    final textoPlano =
        editorController.document.toPlainText().replaceAll('\uFFFC', '');
    if (contadorCaracteresComentario.value != textoPlano.length) {
      contadorCaracteresComentario.value = textoPlano.length;
    }
  }

  _ComentarioRichTextController controllerParaBlocoTexto(
    Map<String, String> bloco,
  ) {
    return controllersBlocosTexto.putIfAbsent(bloco, () {
      final controller = _ComentarioRichTextController();
      final texto = bloco['valor'] ?? '';
      controller.text = texto;
      if (texto.isNotEmpty) {
        controller.selection =
            TextSelection(baseOffset: 0, extentOffset: texto.length);
        controller.aplicarFormatacaoNaSelecao(
          fonte: bloco['fonte'] ?? 'Roboto',
          tamanho: double.tryParse(bloco['tamanho'] ?? '') ?? 11,
          negrito: bloco['negrito'] == 'true',
          italico: bloco['italico'] == 'true',
          sublinhado: bloco['sublinhado'] == 'true',
          tachado: bloco['tachado'] == 'true',
          cor: corDoBloco(bloco),
        );
        controller.selection = TextSelection.collapsed(offset: texto.length);
      }
      return controller;
    });
  }

  FocusNode focoParaBlocoTexto(Map<String, String> bloco) {
    return focosBlocosTexto.putIfAbsent(bloco, () => FocusNode());
  }

  TextStyle estiloDoBloco(Map<String, String> bloco) {
    return TextStyle(
      color: corDoBloco(bloco),
      fontSize: double.tryParse(bloco['tamanho'] ?? '') ?? 11,
      fontFamily: bloco['fonte'] ?? 'Roboto',
      fontWeight:
          bloco['negrito'] == 'true' ? FontWeight.bold : FontWeight.normal,
      fontStyle:
          bloco['italico'] == 'true' ? FontStyle.italic : FontStyle.normal,
      decoration: TextDecoration.combine([
        if (bloco['sublinhado'] == 'true') TextDecoration.underline,
        if (bloco['tachado'] == 'true') TextDecoration.lineThrough,
      ]),
    );
  }

  List<Map<String, String>> blocosParaPersistir() {
    return commentBlocksFromDocument(editorController.document);
  }

  void adicionarImagemAoEditor(String base64Imagem) =>
      insertCommentImage(editorController, base64Imagem);

  Future<void> colarConteudoRicoDoClipboard(
    StateSetter setDialogState,
  ) async {
    try {
      final resultados = await Future.wait<dynamic>([
        Pasteboard.text.catchError((_) => null),
        Pasteboard.image.catchError((_) => null),
      ]);

      final textoClipboard =
          normalizeCommentPastedText((resultados[0] as String?) ?? '');
      final Uint8List? imagemClipboard = resultados[1] as Uint8List?;
      if (textoClipboard.isEmpty && imagemClipboard == null) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'Não foi possível ler a área de transferência. Permita o acesso no navegador ou use o botão de anexar imagem.'),
          ));
        }
        return;
      }

      applyRichCommentPaste(
        editorController: editorController,
        textoClipboard: textoClipboard,
        imagemClipboard: imagemClipboard,
        setDialogState: setDialogState,
        sincronizarEstadoEditor: sincronizarEstadoEditor,
        focusEditor: editorFocusNode.requestFocus,
      );
    } catch (e) {
      debugPrint('[ComentarioClipboard] Erro ao colar conteúdo rico: $e');
    }
  }

  Future<void> inserirContatoCliente(
      BuildContext dialogContext, StateSetter setDialogState) async {
    final user = FirebaseAuth.instance.currentUser;
    if (!PilotFeatureAccess.allows(uid: user?.uid, email: user?.email)) {
      return;
    }
    final selection = editorController.selection;
    final contact =
        await ClientContactsDialog.pick(dialogContext, project.client);
    if (contact == null ||
        !dialogContext.mounted ||
        FirebaseAuth.instance.currentUser?.uid != user?.uid) {
      return;
    }
    setDialogState(() {
      insertClientContact(editorController, selection, contact);
      sincronizarEstadoEditor();
    });
    editorFocusNode.requestFocus();
  }

  Future<void> inserirIndicador(
    String corNome,
    StateSetter setDialogState,
  ) async {
    const larguraInicial = 90.0;
    const alturaInicial = 18.0;
    final base64Indicador = await gerarIndicadorBase64(
      commentIndicatorColor(corNome),
      larguraInicial,
      alturaInicial,
    );

    setDialogState(() {
      insertCommentIndicatorImage(editorController, base64Indicador);
      sincronizarEstadoEditor();
    });

    editorFocusNode.requestFocus();
  }

  Future<void> redimensionarIndicador(
    int index,
    double fator,
    StateSetter setDialogState,
  ) async {
    if (index < 0 || index >= blocosComentario.length) {
      return;
    }
    final bloco = blocosComentario[index];
    if (bloco['indicador'] != 'true') {
      return;
    }

    final larguraAtual =
        double.tryParse(bloco['larguraIndicador'] ?? '') ?? 90.0;
    final alturaAtual = double.tryParse(bloco['alturaIndicador'] ?? '') ?? 18.0;

    final novaLargura = (larguraAtual * fator).clamp(40.0, 240.0);
    final novaAltura = (alturaAtual * fator).clamp(8.0, 48.0);
    final corNome = bloco['corIndicador'] ?? 'verde';
    final base64Antigo = bloco['valor'] ?? '';
    final novoBase64 = await gerarIndicadorBase64(
      commentIndicatorColor(corNome),
      novaLargura,
      novaAltura,
    );

    setDialogState(() {
      bloco['valor'] = novoBase64;
      bloco['larguraIndicador'] = novaLargura.toString();
      bloco['alturaIndicador'] = novaAltura.toString();

      final indiceImagem = imagensBase64.indexOf(base64Antigo);
      if (indiceImagem >= 0) {
        imagensBase64[indiceImagem] = novoBase64;
      }
      if (imagemBase64 == base64Antigo) {
        imagemBase64 = novoBase64;
      }
    });
  }

  void redimensionarImagemEditor(
    int index,
    double fator,
    StateSetter setDialogState,
  ) =>
      resizeCommentImagePreview(blocosComentario, index, fator, setDialogState);

  void removerImagemDoComentario(String imagem) {
    CommentEditorImages.remove(editorController, imagem);
    sincronizarEstadoEditor();
  }

  void limparFormulario(
    StateSetter setDialogState,
  ) {
    comentarioController.clear();
    workPercentages.reset();
    additionalBlocks.clear();
    comentarioFocusNode.unfocus();
    carregarDocumentoComentario();

    setDialogState(() {
      comentarioSelecionadoId = null;
      idRascunhoParaSalvar = null;

      imagensBase64.clear();
      blocosComentario.clear();
      controllersBlocosTexto.clear();
      focosBlocosTexto.clear();
      imagensExcelBase64.clear();
      intervalosExcelAdicionados.clear();
      imagemBase64 = null;
      imagemExcelBase64 = null;
      campoExcelSelecionado = null;
      tipoComentario = 'Interno';
    });
  }

  Future<void> selecionarImagem(
    BuildContext dialogContext,
    StateSetter setDialogState,
  ) async {
    try {
      final XFile? arquivo = await imagePicker.pickImage(
        source: ImageSource.gallery,
      );

      if (arquivo == null) {
        return;
      }

      final bytes = await arquivo.readAsBytes();

      setDialogState(() {
        final novaImagem = base64Encode(bytes);
        adicionarImagemAoEditor(novaImagem);
      });
    } catch (e) {
      if (!dialogContext.mounted) {
        return;
      }

      ScaffoldMessenger.of(dialogContext).showSnackBar(
        SnackBar(
          content: Text('Erro ao selecionar imagem: $e'),
          backgroundColor: CoresApp.erro,
        ),
      );
    }
  }
}
