part of '../comentario_modal.dart';

/// One session per open modal. Controller ownership and initialization order
/// match the original closures; no state is shared between modal instances.
class _CommentSession {
  _CommentSession(this.context, this.project, this.initialText);
  final BuildContext context;
  final ProjectModel project;
  final String initialText;
  late final CommentSettingsService commentSettingsService;
  late final _ComentarioRichTextController comentarioController;
  late final quill.QuillController editorController;
  late final String? stageOwner;
  late final CommentReferenceController commentReference;
  bool applyingReferenceCorrection = false;
  CommentReferenceCorrection? lastReferenceCorrection;
  late CommentStage? commentStage;
  late final FocusNode editorFocusNode;
  late final ScrollController editorScrollController;
  late final CommentEditorImages editorImages;
  late final quill_extensions.QuillEditorImageEmbedConfig imageConfig;
  late final List<quill.EmbedBuilder> embedBuilders;
  late final ValueNotifier<int> contadorCaracteresComentario;
  late final ImagePicker imagePicker;
  late final FocusNode comentarioFocusNode;
  late final TextEditingController percentualController;
  late final CommentWorkPercentages workPercentages;
  late final List<CommentAdditionalBlock> additionalBlocks;
  late Offset offsetModal;
  late double? larguraCustomizada;
  late double? alturaCustomizada;
  late bool salvando;
  late bool historicoVisivel;
  late bool excluindo;
  late String? comentarioSelecionadoId;
  late String? idRascunhoParaSalvar;
  late String? imagemBase64;
  late final List<String> imagensBase64;
  late final List<Map<String, String>> blocosComentario;
  late final Map<Map<String, String>, _ComentarioRichTextController>
      controllersBlocosTexto;
  late final Map<Map<String, String>, FocusNode> focosBlocosTexto;
  late String fonteComentario;
  late double tamanhoFonteComentario;
  late bool negritoComentario;
  late bool italicoComentario;
  late bool sublinhadoComentario;
  late bool tachadoComentario;
  late TextAlign alinhamentoComentario;
  late Color corFonteComentario;
  late String? imagemExcelBase64;
  late final List<String> imagensExcelBase64;
  late final List<String> intervalosExcelAdicionados;
  late VoidCallback? atualizarImagensComentario;
  late bool atualizacaoImagensPendente;
  late List<String> imagensEditorAnteriores;
  late String buscaHistorico;
  late bool carregandoExcel;
  late String? erroExcel;
  late String tipoComentario;
  late String etiquetaSelecionada;
  late String? campoExcelSelecionado;
  late Map<String, List<Map<String, String>>> camposExcelPorEtiqueta;
  late List<String> etiquetasComentario;
  late List<Map<String, String>> modelosDescricao;
  late String? modeloDescricaoSelecionado;
  late bool carregandoConfiguracoesEdesk;
  late bool configuracoesEdeskCarregadas;
  late bool testandoEdesk;
  late bool enviandoEdesk;
  late Map<String, dynamic>? comentarioEnviadoParaSalvar;
  late String? idComentarioEnviadoParaSalvar;
  late final CommentSaveGate commentSaveGate;
  late bool editorOpen;
  late final void Function() stopCommentPaste;

  bool stageAllowed() =>
      stageOwner != null &&
      FirebaseAuth.instance.currentUser?.uid == stageOwner;

  void open() {
    commentSettingsService = CommentSettingsService();
    comentarioController = _ComentarioRichTextController();
    editorController = quill.QuillController.basic();
    stageOwner = FirebaseAuth.instance.currentUser?.uid;
    commentReference = CommentReferenceController(
        allowed: stageAllowed,
        load: () => FirebaseFirestore.instance
            .collection('users')
            .doc(stageOwner)
            .collection('projects')
            .doc(project.id.trim())
            .collection('comentarios_edesk')
            .snapshots()
            .map((snapshot) => snapshot.docs
                .map((doc) => {...doc.data(), 'id': doc.id})
                .toList()));
    commentStage = null;
    editorFocusNode = FocusNode();
    editorScrollController = ScrollController();
    editorImages = CommentEditorImages();
    imageConfig = quill_extensions.QuillEditorImageEmbedConfig(
        imageProviderBuilder: editorImages.provider);
    embedBuilders = kIsWeb
        ? quill_extensions.FlutterQuillEmbeds.editorWebBuilders(
            imageEmbedConfig: imageConfig)
        : quill_extensions.FlutterQuillEmbeds.editorBuilders(
            imageEmbedConfig: imageConfig);
    contadorCaracteresComentario = ValueNotifier<int>(0);
    imagePicker = ImagePicker();
    comentarioFocusNode = FocusNode();
    percentualController = TextEditingController();
    workPercentages =
        CommentWorkPercentages(project.subTasks ?? [], percentualController);
    additionalBlocks = <CommentAdditionalBlock>[];
    offsetModal = Offset.zero;
    larguraCustomizada = null;
    alturaCustomizada = null;
    salvando = false;
    historicoVisivel = false;
    excluindo = false;
    comentarioSelecionadoId = null;
    idRascunhoParaSalvar = null;
    imagemBase64 = null;
    imagensBase64 = <String>[];
    blocosComentario = <Map<String, String>>[];
    controllersBlocosTexto = {};
    focosBlocosTexto = {};
    fonteComentario = 'Roboto';
    tamanhoFonteComentario = commentDefaultFontSize;
    negritoComentario = false;
    italicoComentario = false;
    sublinhadoComentario = false;
    tachadoComentario = false;
    alinhamentoComentario = TextAlign.left;
    corFonteComentario = const Color(0xFF000000);
    imagemExcelBase64 = null;
    imagensExcelBase64 = <String>[];
    intervalosExcelAdicionados = <String>[];
    atualizarImagensComentario = null;
    atualizacaoImagensPendente = false;
    imagensEditorAnteriores = <String>[];
    editorController.addListener(sincronizarEstadoEditor);
    buscaHistorico = '';
    carregandoExcel = false;
    erroExcel = null;
    tipoComentario = 'Interno';
    etiquetaSelecionada = 'Enterprise';
    campoExcelSelecionado = null;
    camposExcelPorEtiqueta = {
      'Enterprise': [
        {'nome': 'Capa do projeto', 'intervalo': 'A1:D20'},
        {'nome': 'Cronograma', 'intervalo': 'A22:H60'},
        {'nome': 'Recursos', 'intervalo': 'A62:F90'}
      ],
      'Professional': [],
      'Catalog': [],
      'Consultoria': []
    };
    etiquetasComentario = [
      'Enterprise',
      'Professional',
      'Catalog',
      'Consultoria'
    ];
    modelosDescricao = <Map<String, String>>[];
    modeloDescricaoSelecionado = null;
    carregandoConfiguracoesEdesk = false;
    configuracoesEdeskCarregadas = false;
    testandoEdesk = false;
    enviandoEdesk = false;
    comentarioEnviadoParaSalvar = null;
    idComentarioEnviadoParaSalvar = null;
    commentSaveGate = CommentSaveGate();
    editorOpen = true;
    if (initialText.trim().isNotEmpty) {
      carregarDocumentoComentario(texto: initialText.trim());
    }
    RecoverableDraft.clear(
        FirebaseAuth.instance.currentUser?.uid, 'comment.${project.id}');
    stopCommentPaste = listenForCommentPaste(
        accepts: () =>
            editorOpen &&
            editorFocusNode.hasFocus &&
            !enviandoEdesk &&
            !testandoEdesk &&
            !salvando,
        onText: (text) {
          final selection = editorController.selection;
          final start =
              selection.start.clamp(0, editorController.document.length - 1);
          final end =
              selection.end.clamp(start, editorController.document.length - 1);
          editorController.replaceText(start, end - start, text,
              TextSelection.collapsed(offset: start + text.length));
        },
        onImage: (bytes) => adicionarImagemAoEditor(base64Encode(bytes)));
    _openWorkspace();
  }

  /// Same cleanup order as the original modal completion callback.
  void _dispose() {
    editorOpen = false;
    commentReference.dispose();
    stopCommentPaste();
    editorController.removeListener(sincronizarEstadoEditor);
    workPercentages.dispose();
    percentualController.dispose();
    comentarioController.dispose();
    comentarioFocusNode.dispose();
    editorFocusNode.dispose();
    editorScrollController.dispose();
    editorController.dispose();
    contadorCaracteresComentario.dispose();
  }
}
