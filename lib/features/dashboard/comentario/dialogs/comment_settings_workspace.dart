part of 'comment_settings_dialog.dart';

/// Layout and tab selection of the original settings dialog.
extension _CommentSettingsWorkspace on _CommentSettingsSession {
  Future<void> _openSettingsWorkspace() async {
    await showDialog<void>(
      context: parentContext,
      barrierDismissible: false,
      builder: (configContext) {
        AppAppearance.watch(configContext);

        return StatefulBuilder(
          builder: (context, setConfigState) {
            AppAppearance.watch(context);
            final tamanhoTela = MediaQuery.of(configContext).size;

            final largura =
                (tamanhoTela.width - 32).clamp(320.0, 760.0).toDouble();

            final altura =
                (tamanhoTela.height - 32).clamp(480.0, 720.0).toDouble();

            final camposEtiqueta =
                camposTemp[etiquetaConfiguracaoSelecionada] ??
                    <Map<String, String>>[];

            // =========================================================
            // CONTEÚDO — ETIQUETAS
            // =========================================================

            Widget construirAbaEtiquetas() {
              return _buildCommentSettingsLabels(
                  configContext: configContext, setConfigState: setConfigState);
            }

            // =========================================================
            // CONTEÚDO — CAMPOS DO EXCEL
            // =========================================================

            Widget construirAbaCamposExcel() {
              return _buildCommentSettingsFields(
                  setConfigState: setConfigState,
                  camposEtiqueta: camposEtiqueta);
            }

            Widget construirAbaModelosDescricao() {
              return _buildCommentSettingsTemplates(
                  setConfigState: setConfigState);
            }

            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.all(16),
              child: Transform.translate(
                offset: offsetConfiguracoes,
                child: Center(
                  child: Container(
                    width: largura,
                    height: altura,
                    decoration: BoxDecoration(
                      color: CoresTelas.fundoModal,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: CoresApp.borda,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.40),
                          blurRadius: 30,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        // =================================================
                        // CABEÇALHO
                        // =================================================

                        GestureDetector(
                          onPanUpdate: (details) {
                            setConfigState(() {
                              offsetConfiguracoes += details.delta;
                            });
                          },
                          child: Container(
                            height: 74,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                            ),
                            decoration: BoxDecoration(
                              border: Border(
                                bottom: BorderSide(
                                  color: CoresApp.borda,
                                ),
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: CoresApp.sucesso
                                        .withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                  child: Icon(
                                    Icons.settings_outlined,
                                    color: CoresApp.sucesso,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Configurações - Comentários E-Desk',
                                        style: TextStyle(
                                          color: CoresApp.textoPrincipal,
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        'Gerencie etiquetas, campos do Excel e modelos de descritivo.',
                                        style: TextStyle(
                                          color: CoresApp.textoSecundario,
                                          fontSize: 9,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Fechar',
                                  onPressed: salvandoConfiguracoes
                                      ? null
                                      : () {
                                          Navigator.of(configContext).pop();
                                        },
                                  icon: Icon(
                                    Icons.close_rounded,
                                    color: CoresApp.textoSecundario,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // =================================================
                        // ABAS
                        // =================================================

                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
                          child: Wrap(spacing: 8, runSpacing: 6, children: [
                            OutlinedButton.icon(
                              onPressed: salvandoConfiguracoes ? null : () => _exportSettings(configContext, setConfigState),
                              icon: const Icon(Icons.download_outlined, size: 18),
                              label: const Text('Exportar')),
                            OutlinedButton.icon(
                              onPressed: salvandoConfiguracoes ? null : () => _importSettings(configContext, setConfigState),
                              icon: const Icon(Icons.upload_outlined, size: 18),
                              label: const Text('Importar')),
                            const Padding(padding: EdgeInsets.symmetric(vertical: 10),
                              child: Text('Contatos dos clientes não são transferidos.', style: TextStyle(fontSize: 11))),
                          ]),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            18,
                            14,
                            18,
                            0,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: SizedBox(
                                  height: 42,
                                  child: OutlinedButton.icon(
                                    onPressed: () {
                                      setConfigState(() {
                                        abaSelecionada = 0;
                                      });
                                    },
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: abaSelecionada == 0
                                          ? CoresApp.destaque
                                          : CoresApp.textoPrincipal,
                                      side: BorderSide(
                                        color: abaSelecionada == 0
                                            ? CoresApp.destaque
                                            : CoresApp.borda,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.sell_outlined,
                                      size: 16,
                                    ),
                                    label: const Text(
                                      'Etiquetas',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: SizedBox(
                                  height: 42,
                                  child: OutlinedButton.icon(
                                    onPressed: () {
                                      setConfigState(() {
                                        abaSelecionada = 1;
                                      });
                                    },
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: abaSelecionada == 1
                                          ? CoresApp.destaque
                                          : CoresApp.textoPrincipal,
                                      side: BorderSide(
                                        color: abaSelecionada == 1
                                            ? CoresApp.destaque
                                            : CoresApp.borda,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.table_view_outlined,
                                      size: 16,
                                    ),
                                    label: const Text(
                                      'Excel',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: SizedBox(
                                  height: 42,
                                  child: OutlinedButton.icon(
                                    onPressed: () {
                                      setConfigState(() {
                                        abaSelecionada = 2;
                                      });
                                    },
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: abaSelecionada == 2
                                          ? CoresApp.destaque
                                          : CoresApp.textoPrincipal,
                                      side: BorderSide(
                                        color: abaSelecionada == 2
                                            ? CoresApp.destaque
                                            : CoresApp.borda,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.description_outlined,
                                      size: 16,
                                    ),
                                    label: const Text(
                                      'Modelos',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // =================================================
                        // CONTEÚDO
                        // =================================================

                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: switch (abaSelecionada) {
                              0 => construirAbaEtiquetas(),
                              1 => construirAbaCamposExcel(),
                              _ => construirAbaModelosDescricao(),
                            },
                          ),
                        ),

                        // =================================================
                        // RODAPÉ
                        // =================================================

                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            border: Border(
                              top: BorderSide(
                                color: CoresApp.borda,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              OutlinedButton(
                                onPressed: salvandoConfiguracoes
                                    ? null
                                    : () {
                                        Navigator.of(configContext).pop();
                                      },
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppPalette.primary,
                                  side: BorderSide(
                                    color: CoresApp.borda,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 13,
                                  ),
                                ),
                                child: const Text('Cancelar'),
                              ),
                              const Spacer(),
                              ElevatedButton.icon(
                                onPressed: salvandoConfiguracoes
                                    ? null
                                    : () {
                                        salvarConfiguracoes(
                                          configContext,
                                          setConfigState,
                                        );
                                      },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: CoresApp.sucesso,
                                  foregroundColor:
                                      AppPalette.foregroundOn(CoresApp.sucesso),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 13,
                                  ),
                                ),
                                icon: salvandoConfiguracoes
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.check_circle_outline_rounded,
                                        size: 18,
                                      ),
                                label: Text(
                                  salvandoConfiguracoes
                                      ? 'Salvando...'
                                      : 'Salvar configurações',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
