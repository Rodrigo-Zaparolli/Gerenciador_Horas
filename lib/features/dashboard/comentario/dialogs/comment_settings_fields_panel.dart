part of 'comment_settings_dialog.dart';

/// Original fields tab on the private settings draft.
extension _CommentSettingsFields on _CommentSettingsSession {
  Widget _buildCommentSettingsFields(
          {required void Function(void Function()) setConfigState,
          required List<Map<String, String>> camposEtiqueta}) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: CoresApp.destaque.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: CoresApp.destaque.withValues(alpha: 0.55),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 18,
                  color: CoresApp.destaque,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Configure quais células ou áreas do Excel serão copiadas como imagem para cada etiqueta. Esses campos serão usados ao clicar em "Usar imagem do Excel".',
                    style: TextStyle(
                      color: CoresApp.textoSecundario,
                      fontSize: 10,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Selecione a etiqueta para configurar',
            style: TextStyle(
              color: CoresApp.textoPrincipal,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 42,
            child: DropdownButtonFormField<String>(
              initialValue: etiquetaConfiguracaoSelecionada.isEmpty
                  ? null
                  : etiquetaConfiguracaoSelecionada,
              isExpanded: true,
              dropdownColor: CoresTelas.fundoModal,
              decoration: InputDecoration(
                prefixIcon: Icon(
                  Icons.sell_outlined,
                  size: 17,
                  color: CoresApp.destaque,
                ),
                filled: true,
                fillColor: CoresTelas.fundoModal,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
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
              ),
              items: etiquetasTemp.map((etiqueta) {
                return DropdownMenuItem<String>(
                  value: etiqueta,
                  child: Text(etiqueta),
                );
              }).toList(),
              onChanged: (value) {
                if (value == null) {
                  return;
                }

                setConfigState(() {
                  etiquetaConfiguracaoSelecionada = value;
                });
              },
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Campos do Excel para esta etiqueta',
            style: TextStyle(
              color: CoresApp.textoPrincipal,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: camposEtiqueta.isEmpty
                ? Center(
                    child: Text(
                      'Nenhum campo configurado para esta etiqueta.',
                      style: TextStyle(
                        color: CoresApp.textoSecundario,
                        fontSize: 11,
                      ),
                    ),
                  )
                : ListView.separated(
                    itemCount: camposEtiqueta.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 7),
                    itemBuilder: (context, index) {
                      final campo = camposEtiqueta[index];

                      return Row(
                        key: ObjectKey(campo),
                        children: [
                          Icon(
                            Icons.drag_indicator_rounded,
                            color: CoresApp.textoSecundario,
                            size: 18,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            flex: 5,
                            child: TextFormField(
                              key: ObjectKey(campo),
                              initialValue: campo['nome'] ?? '',
                              style: TextStyle(
                                color: CoresApp.textoPrincipal,
                                fontSize: 11,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Ex.: Capa do projeto',
                                hintStyle: TextStyle(
                                  color: CoresApp.textoSecundario,
                                ),
                                isDense: true,
                                filled: true,
                                fillColor: CoresTelas.fundoModal,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(7),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(7),
                                  borderSide: BorderSide(
                                    color: CoresApp.borda,
                                  ),
                                ),
                              ),
                              onChanged: (value) {
                                campo['nome'] = value;
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 3,
                            child: TextFormField(
                              key: ValueKey(
                                'intervalo-${identityHashCode(campo)}',
                              ),
                              initialValue: campo['intervalo'] ?? '',
                              textCapitalization: TextCapitalization.characters,
                              style: TextStyle(
                                color: CoresApp.textoPrincipal,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                              decoration: InputDecoration(
                                hintText: 'A1:D20',
                                hintStyle: TextStyle(
                                  color: CoresApp.textoSecundario,
                                ),
                                isDense: true,
                                filled: true,
                                fillColor: CoresTelas.fundoModal,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(7),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(7),
                                  borderSide: BorderSide(
                                    color: CoresApp.borda,
                                  ),
                                ),
                              ),
                              onChanged: (value) {
                                campo['intervalo'] = value.toUpperCase();
                              },
                            ),
                          ),
                          const SizedBox(width: 6),
                          IconButton(
                            tooltip: 'Editar campo',
                            onPressed: () async {
                              final edited = await showExcelFieldEditDialog(
                                context,
                                Map<String, String>.from(campo),
                              );
                              if (edited == null || !context.mounted) {
                                return;
                              }
                              setConfigState(() {
                                final current = camposEtiqueta.indexOf(campo);
                                if (current >= 0) {
                                  camposEtiqueta[current] = edited;
                                }
                              });
                            },
                            icon: Icon(
                              Icons.edit_outlined,
                              size: 18,
                              color: CoresApp.destaque,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Duplicar campo',
                            onPressed: () {
                              setConfigState(() {
                                camposEtiqueta.insert(
                                  index + 1,
                                  {
                                    'nome': '${campo['nome'] ?? ''} cópia',
                                    'intervalo': campo['intervalo'] ?? '',
                                  },
                                );
                              });
                            },
                            icon: Icon(
                              Icons.copy_outlined,
                              size: 17,
                              color: CoresApp.textoSecundario,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Excluir campo',
                            onPressed: () {
                              setConfigState(() {
                                camposEtiqueta.removeAt(index);
                              });
                            },
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                              color: CoresApp.erro,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 42,
            child: OutlinedButton.icon(
              onPressed: etiquetaConfiguracaoSelecionada.isEmpty
                  ? null
                  : () {
                      adicionarCampoExcel(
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
                Icons.add_circle_rounded,
                size: 17,
              ),
              label: const Text(
                'Adicionar campo',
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
