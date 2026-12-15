part of '../comentario_modal.dart';

/// Original header subtree, with explicit captured inputs.
extension _CommentWorkspaceHeader on _CommentSession {
  Widget _buildCommentHeader(
          {required void Function(void Function()) setDialogState,
          required bool telaMuitoPequena,
          required bool telaCompacta,
          required BuildContext dialogContext}) =>
      GestureDetector(
        onPanUpdate: (details) {
          setDialogState(() {
            offsetModal += details.delta;
          });
        },
        child: Container(
          height: 76,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color: CoresTelas.fundoModal,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            border: Border(
              bottom: BorderSide(color: AppVisuals.divider),
            ),
          ),
          child: Row(
            children: [
              MouseRegion(
                cursor: SystemMouseCursors.basic,
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: CoresApp.destaque.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(
                    Icons.chat_bubble_outline_rounded,
                    color: CoresApp.destaque,
                    size: 19,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      comentarioSelecionadoId == null
                          ? 'Novo comentário'
                          : 'Editar comentário',
                      style: TextStyle(
                        color: CoresApp.textoPrincipal,
                        fontSize: telaMuitoPequena ? 17 : 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Text(
                          'E-Desk · Projeto:',
                          style: TextStyle(
                            color: CoresApp.textoSecundario,
                            fontSize: 10,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            '${project.id} - ${project.client}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: CoresApp.textoPrincipal,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Histórico do projeto',
                icon: const Icon(Icons.history_rounded),
                onPressed: (salvando || testandoEdesk || enviandoEdesk)
                    ? null
                    : () {
                        if (telaCompacta) {
                          abrirHistoricoComentarios(
                              dialogContext, setDialogState);
                        } else {
                          setDialogState(
                              () => historicoVisivel = !historicoVisivel);
                        }
                      },
              ),
              IconButton(
                tooltip: 'Fechar',
                onPressed: (testandoEdesk || enviandoEdesk || salvando)
                    ? null
                    : () {
                        Navigator.of(dialogContext).pop();
                      },
                icon: Icon(
                  Icons.close_rounded,
                  color: CoresApp.textoSecundario,
                  size: 22,
                ),
              ),
            ],
          ),
        ),
      );
}
