part of 'comment_settings_dialog.dart';

/// Original labels tab on the private settings draft.
extension _CommentSettingsLabels on _CommentSettingsSession {
  Widget _buildCommentSettingsLabels(
          {required BuildContext configContext,
          required void Function(void Function()) setConfigState}) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Etiquetas do chamado',
            style: TextStyle(
              color: CoresApp.textoPrincipal,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Estas etiquetas serão exibidas no dropdown do modal de comentários E-Desk.',
            style: TextStyle(
              color: CoresApp.textoSecundario,
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.separated(
              itemCount: etiquetasTemp.length,
              separatorBuilder: (_, __) => const SizedBox(height: 6),
              itemBuilder: (context, index) {
                final etiqueta = etiquetasTemp[index];

                return Container(
                  height: 46,
                  padding: const EdgeInsets.only(left: 12),
                  decoration: BoxDecoration(
                    color: CoresTelas.fundoModal,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: CoresApp.borda,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.drag_indicator_rounded,
                        size: 17,
                        color: CoresApp.textoSecundario,
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.sell_outlined,
                        size: 17,
                        color: CoresApp.destaque,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          etiqueta,
                          style: TextStyle(
                            color: CoresApp.textoPrincipal,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Editar etiqueta',
                        onPressed: () {
                          editarEtiqueta(
                            configContext,
                            setConfigState,
                            etiqueta,
                          );
                        },
                        icon: Icon(
                          Icons.edit_outlined,
                          size: 17,
                          color: CoresApp.textoSecundario,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Excluir etiqueta',
                        onPressed: () {
                          excluirEtiqueta(
                            configContext,
                            setConfigState,
                            etiqueta,
                          );
                        },
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                          color: CoresApp.erro,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 42,
            child: OutlinedButton.icon(
              onPressed: () {
                adicionarEtiqueta(
                  configContext,
                  setConfigState,
                );
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: AppPalette.primary,
                side: BorderSide(
                  color: CoresApp.destaque,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              icon: const Icon(
                Icons.add_circle_outline_rounded,
                size: 17,
              ),
              label: const Text(
                'Adicionar etiqueta',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      );
}
