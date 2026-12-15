part of 'comment_settings_dialog.dart';

/// Original templates tab on the private settings draft.
extension _CommentSettingsTemplates on _CommentSettingsSession {
  Widget _buildCommentSettingsTemplates(
          {required void Function(void Function()) setConfigState}) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Modelos de descritivo',
            style: TextStyle(
              color: CoresApp.textoPrincipal,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Cadastre, edite ou exclua os textos que poderão ser inseridos abaixo da imagem da planilha.',
            style: TextStyle(
              color: CoresApp.textoSecundario,
              fontSize: 10,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: modelosTemp.isEmpty
                ? Center(
                    child: Text(
                      'Nenhum modelo cadastrado.',
                      style: TextStyle(
                        color: CoresApp.textoSecundario,
                        fontSize: 11,
                      ),
                    ),
                  )
                : ListView.separated(
                    itemCount: modelosTemp.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final modelo = modelosTemp[index];
                      final chave = identityHashCode(modelo);
                      return Container(
                        key: ObjectKey(modelo),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: CoresTelas.fundoModal,
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(color: CoresApp.borda),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.description_outlined,
                                  size: 17,
                                  color: CoresApp.destaque,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextFormField(
                                    key: ValueKey(
                                      'modelo-nome-$chave',
                                    ),
                                    initialValue: modelo['nome'] ?? '',
                                    style: TextStyle(
                                      color: CoresApp.textoPrincipal,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    decoration: InputDecoration(
                                      labelText: 'Nome do modelo',
                                      labelStyle: TextStyle(
                                        color: CoresApp.textoSecundario,
                                        fontSize: 10,
                                      ),
                                      isDense: true,
                                      filled: true,
                                      fillColor: CoresTelas.fundoModal,
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(7),
                                      ),
                                    ),
                                    onChanged: (value) {
                                      modelo['nome'] = value;
                                    },
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Excluir modelo',
                                  onPressed: () {
                                    setConfigState(() {
                                      modelosTemp.removeAt(index);
                                    });
                                  },
                                  icon: Icon(
                                    Icons.delete_outline_rounded,
                                    color: CoresApp.erro,
                                    size: 19,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            TextFormField(
                              key: ValueKey(
                                'modelo-conteudo-$chave',
                              ),
                              initialValue: modelo['conteudo'] ?? '',
                              minLines: 4,
                              maxLines: 8,
                              keyboardType: TextInputType.multiline,
                              style: TextStyle(
                                color: CoresApp.textoPrincipal,
                                fontSize: 11,
                                height: 1.4,
                              ),
                              decoration: InputDecoration(
                                labelText: 'Conteúdo do descritivo',
                                alignLabelWithHint: true,
                                labelStyle: TextStyle(
                                  color: CoresApp.textoSecundario,
                                  fontSize: 10,
                                ),
                                hintText:
                                    'Digite o texto que será inserido no comentário...',
                                hintStyle: TextStyle(
                                  color: CoresApp.textoSecundario,
                                  fontSize: 10,
                                ),
                                filled: true,
                                fillColor: CoresTelas.fundoModal,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(7),
                                ),
                              ),
                              onChanged: (value) {
                                modelo['conteudo'] = value;
                              },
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
              onPressed: () => adicionarModeloDescricao(setConfigState),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppPalette.primary,
                side: BorderSide(color: CoresApp.destaque),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              icon: const Icon(
                Icons.add_circle_outline_rounded,
                size: 17,
              ),
              label: const Text(
                'Adicionar modelo',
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
