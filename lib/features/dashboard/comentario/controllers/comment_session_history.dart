part of '../comentario_modal.dart';

/// History operations for a single comment session.
extension _CommentSessionHistory on _CommentSession {
  Future<void> abrirHistoricoComentarios(
    BuildContext parentContext,
    StateSetter setDialogStatePrincipal,
  ) =>
      _showCommentHistory(
        parentContext,
        project: project,
        comentariosRef: comentariosRef,
        onDelete: excluirComentario,
        onLoad: (selection) {
          final dados = selection.dados;
          final texto = selection.texto;
          final imagem = selection.imagem;
          final imagensSalvas = selection.imagens;
          final blocosSalvos = selection.blocos;
          final tipoSalvo = selection.tipo;
          comentarioController.clear();
          comentarioFocusNode.unfocus();

          setDialogStatePrincipal(() {
            comentarioSelecionadoId = selection.editar ? selection.id : null;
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
              ..addAll(blocosSalvos.map((e) => Map<String, String>.from(e)));
            imagensBase64
              ..clear()
              ..addAll(imagensSalvas);
            if (imagensBase64.isEmpty && imagem != null && imagem.isNotEmpty) {
              imagensBase64.add(imagem);
            }
            imagemBase64 =
                imagensBase64.isNotEmpty ? imagensBase64.last : imagem;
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
                [
                  'Interno',
                  'Externo',
                  'Padrão',
                  'Padrão (Interno)',
                ].contains(tipoSalvo)) {
              tipoComentario = tipoSalvo;
            } else {
              tipoComentario = 'Interno';
            }
          });
        },
      );
}
