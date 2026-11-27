import 'package:flutter/material.dart';
import '../../../../core/theme/app_appearance.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/cores_app.dart';
import '../excel_field_edit_dialog.dart';
import '../services/comment_settings_service.dart';

/// Edits private copies; only a successful save applies them to the parent.
Future<void> showCommentSettingsDialog(
  BuildContext parentContext, {
  required List<String> etiquetasComentario,
  required Map<String, List<Map<String, String>>> camposExcelPorEtiqueta,
  required List<Map<String, String>> modelosDescricao,
  required String etiquetaSelecionada,
  required SaveCommentSettings salvarConfiguracoesComentariosEdesk,
  required void Function(List<String>, Map<String, List<Map<String, String>>>,
          List<Map<String, String>>)
      onSaved,
}) async {
  // Trabalhamos com cópias para que "Cancelar" não altere
  // as configurações atualmente utilizadas pelo modal principal.
  final etiquetasTemp = List<String>.from(etiquetasComentario);

  final camposTemp = <String, List<Map<String, String>>>{
    for (final entry in camposExcelPorEtiqueta.entries)
      entry.key: entry.value
          .map(
            (campo) => <String, String>{
              'nome': campo['nome'] ?? '',
              'intervalo': campo['intervalo'] ?? '',
            },
          )
          .toList(),
  };

  final modelosTemp = modelosDescricao
      .map(
        (modelo) => <String, String>{
          'nome': modelo['nome'] ?? '',
          'conteudo': modelo['conteudo'] ?? '',
        },
      )
      .toList();

  // Garante uma lista de campos para todas as etiquetas.
  for (final etiqueta in etiquetasTemp) {
    camposTemp.putIfAbsent(
      etiqueta,
      () => <Map<String, String>>[],
    );
  }

  int abaSelecionada = 0;

  String etiquetaConfiguracaoSelecionada =
      etiquetasTemp.contains(etiquetaSelecionada)
          ? etiquetaSelecionada
          : (etiquetasTemp.isNotEmpty ? etiquetasTemp.first : '');

  bool salvandoConfiguracoes = false;

  Offset offsetConfiguracoes = Offset.zero;

  void adicionarModeloDescricao(StateSetter setConfigState) {
    var numero = modelosTemp.length + 1;
    var nome = 'Novo modelo $numero';
    while (modelosTemp.any(
      (modelo) => (modelo['nome'] ?? '').toLowerCase() == nome.toLowerCase(),
    )) {
      numero++;
      nome = 'Novo modelo $numero';
    }

    setConfigState(() {
      modelosTemp.add({
        'nome': nome,
        'conteudo': '',
      });
    });
  }

  // ---------------------------------------------------------------
  // ADICIONAR ETIQUETA
  // ---------------------------------------------------------------

  Future<void> adicionarEtiqueta(
    BuildContext modalContext,
    StateSetter setConfigState,
  ) async {
    final controller = TextEditingController();

    final nome = await showDialog<String>(
      context: modalContext,
      builder: (contextNome) {
        AppAppearance.watch(contextNome);

        return AlertDialog(
          backgroundColor: CoresTelas.fundoModal,
          title: Text(
            'Nova etiqueta',
            style: TextStyle(
              color: CoresApp.textoPrincipal,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: TextField(
            controller: controller,
            autofocus: true,
            style: TextStyle(
              color: CoresApp.textoPrincipal,
            ),
            decoration: InputDecoration(
              hintText: 'Nome da etiqueta',
              hintStyle: TextStyle(
                color: CoresApp.textoSecundario,
              ),
              filled: true,
              fillColor: CoresTelas.fundoModal,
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
            onSubmitted: (value) {
              Navigator.of(contextNome).pop(value.trim());
            },
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(contextNome).pop();
              },
              child: Text(
                'Cancelar',
                style: TextStyle(
                  color: CoresApp.textoSecundario,
                ),
              ),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: CoresApp.destaque,
                foregroundColor: AppPalette.foregroundOn(CoresApp.destaque),
              ),
              onPressed: () {
                Navigator.of(contextNome).pop(
                  controller.text.trim(),
                );
              },
              icon: const Icon(
                Icons.add_rounded,
                size: 17,
              ),
              label: const Text('Adicionar'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (nome == null || nome.trim().isEmpty) return;

    final nomeLimpo = nome.trim();

    final jaExiste = etiquetasTemp.any(
      (item) => item.toLowerCase() == nomeLimpo.toLowerCase(),
    );

    if (jaExiste) {
      if (!modalContext.mounted) return;

      ScaffoldMessenger.of(modalContext).showSnackBar(
        SnackBar(
          content: const Text(
            'Já existe uma etiqueta com esse nome.',
          ),
          backgroundColor: CoresApp.erro,
        ),
      );

      return;
    }

    setConfigState(() {
      etiquetasTemp.add(nomeLimpo);

      camposTemp[nomeLimpo] = <Map<String, String>>[];

      etiquetaConfiguracaoSelecionada = nomeLimpo;
    });
  }

  // ---------------------------------------------------------------
  // RENOMEAR ETIQUETA
  // ---------------------------------------------------------------

  Future<void> editarEtiqueta(
    BuildContext modalContext,
    StateSetter setConfigState,
    String etiquetaAtual,
  ) async {
    final controller = TextEditingController(
      text: etiquetaAtual,
    );

    final novoNome = await showDialog<String>(
      context: modalContext,
      builder: (contextNome) {
        AppAppearance.watch(contextNome);

        return AlertDialog(
          backgroundColor: CoresTelas.fundoModal,
          title: Text(
            'Editar etiqueta',
            style: TextStyle(
              color: CoresApp.textoPrincipal,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: TextField(
            controller: controller,
            autofocus: true,
            style: TextStyle(
              color: CoresApp.textoPrincipal,
            ),
            decoration: InputDecoration(
              labelText: 'Nome da etiqueta',
              labelStyle: TextStyle(
                color: CoresApp.textoSecundario,
              ),
              filled: true,
              fillColor: CoresTelas.fundoModal,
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
            onSubmitted: (value) {
              Navigator.of(contextNome).pop(value.trim());
            },
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(contextNome).pop();
              },
              child: Text(
                'Cancelar',
                style: TextStyle(
                  color: CoresApp.textoSecundario,
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: CoresApp.destaque,
                foregroundColor: AppPalette.foregroundOn(CoresApp.destaque),
              ),
              onPressed: () {
                Navigator.of(contextNome).pop(
                  controller.text.trim(),
                );
              },
              child: const Text('Salvar'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (novoNome == null || novoNome.trim().isEmpty) return;

    final nomeLimpo = novoNome.trim();

    if (nomeLimpo == etiquetaAtual) return;

    final jaExiste = etiquetasTemp.any(
      (item) =>
          item != etiquetaAtual &&
          item.toLowerCase() == nomeLimpo.toLowerCase(),
    );

    if (jaExiste) {
      if (!modalContext.mounted) return;

      ScaffoldMessenger.of(modalContext).showSnackBar(
        SnackBar(
          content: const Text(
            'Já existe uma etiqueta com esse nome.',
          ),
          backgroundColor: CoresApp.erro,
        ),
      );

      return;
    }

    setConfigState(() {
      final indice = etiquetasTemp.indexOf(etiquetaAtual);

      if (indice >= 0) {
        etiquetasTemp[indice] = nomeLimpo;
      }

      final camposAntigos =
          camposTemp.remove(etiquetaAtual) ?? <Map<String, String>>[];

      camposTemp[nomeLimpo] = camposAntigos;

      if (etiquetaConfiguracaoSelecionada == etiquetaAtual) {
        etiquetaConfiguracaoSelecionada = nomeLimpo;
      }
    });
  }

  // ---------------------------------------------------------------
  // EXCLUIR ETIQUETA
  // ---------------------------------------------------------------

  Future<void> excluirEtiqueta(
    BuildContext modalContext,
    StateSetter setConfigState,
    String etiqueta,
  ) async {
    final confirmar = await showDialog<bool>(
      context: modalContext,
      builder: (confirmContext) {
        AppAppearance.watch(confirmContext);

        return AlertDialog(
          backgroundColor: CoresTelas.fundoModal,
          title: Text(
            'Excluir etiqueta',
            style: TextStyle(
              color: CoresApp.textoPrincipal,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            'Deseja excluir a etiqueta "$etiqueta" e todos os campos do Excel configurados para ela?',
            style: TextStyle(
              color: CoresApp.textoPrincipal,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(confirmContext).pop(false);
              },
              child: Text(
                'Cancelar',
                style: TextStyle(
                  color: CoresApp.textoSecundario,
                ),
              ),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: CoresApp.erro,
                foregroundColor: AppPalette.foregroundOn(CoresApp.erro),
              ),
              onPressed: () {
                Navigator.of(confirmContext).pop(true);
              },
              icon: const Icon(
                Icons.delete_outline_rounded,
                size: 17,
              ),
              label: const Text('Excluir'),
            ),
          ],
        );
      },
    );

    if (confirmar != true) return;

    setConfigState(() {
      etiquetasTemp.remove(etiqueta);
      camposTemp.remove(etiqueta);

      if (etiquetaConfiguracaoSelecionada == etiqueta) {
        etiquetaConfiguracaoSelecionada =
            etiquetasTemp.isNotEmpty ? etiquetasTemp.first : '';
      }
    });
  }

  // ---------------------------------------------------------------
  // ADICIONAR CAMPO DO EXCEL
  // ---------------------------------------------------------------

  void adicionarCampoExcel(
    StateSetter setConfigState,
  ) {
    if (etiquetaConfiguracaoSelecionada.isEmpty) return;

    setConfigState(() {
      camposTemp.putIfAbsent(
        etiquetaConfiguracaoSelecionada,
        () => <Map<String, String>>[],
      );

      camposTemp[etiquetaConfiguracaoSelecionada]!.add({
        'nome': '',
        'intervalo': '',
      });
    });
  }

  // ---------------------------------------------------------------
  // SALVAR CONFIGURAÇÕES
  // ---------------------------------------------------------------

  Future<void> salvarConfiguracoes(
    BuildContext modalContext,
    StateSetter setConfigState,
  ) async {
    if (etiquetasTemp.isEmpty) {
      ScaffoldMessenger.of(modalContext).showSnackBar(
        SnackBar(
          content: const Text(
            'Cadastre pelo menos uma etiqueta.',
          ),
          backgroundColor: CoresApp.erro,
        ),
      );
      return;
    }

    final nomesModelos = <String>{};
    for (final modelo in modelosTemp) {
      final nome = (modelo['nome'] ?? '').trim();
      final conteudo = (modelo['conteudo'] ?? '').trim();
      if (nome.isEmpty || conteudo.isEmpty) {
        ScaffoldMessenger.of(modalContext).showSnackBar(
          SnackBar(
            content: Text(
              'Preencha o nome e o conteúdo de todos os modelos antes de salvar.',
            ),
            backgroundColor: CoresApp.erro,
          ),
        );
        return;
      }
      if (!nomesModelos.add(nome.toLowerCase())) {
        ScaffoldMessenger.of(modalContext).showSnackBar(
          SnackBar(
            content: Text('Já existe um modelo chamado "$nome".'),
            backgroundColor: CoresApp.erro,
          ),
        );
        return;
      }
    }

    // Validação dos campos.
    for (final etiqueta in etiquetasTemp) {
      final campos = camposTemp[etiqueta] ?? const [];

      for (final campo in campos) {
        final nome = campo['nome']?.trim() ?? '';
        final intervalo = campo['intervalo']?.trim() ?? '';

        if (nome.isEmpty || intervalo.isEmpty) {
          ScaffoldMessenger.of(modalContext).showSnackBar(
            SnackBar(
              content: Text(
                'Preencha o nome e o intervalo de todos os campos da etiqueta "$etiqueta".',
              ),
              backgroundColor: CoresApp.erro,
            ),
          );

          return;
        }
      }
    }

    setConfigState(() {
      salvandoConfiguracoes = true;
    });

    try {
      await salvarConfiguracoesComentariosEdesk(
        etiquetas: etiquetasTemp,
        campos: camposTemp,
        modelos: modelosTemp,
      );

      onSaved(etiquetasTemp, camposTemp, modelosTemp);

      if (!modalContext.mounted) return;

      Navigator.of(modalContext).pop();

      ScaffoldMessenger.of(parentContext).showSnackBar(
        SnackBar(
          content: const Text(
            'Configurações dos comentários E-Desk salvas.',
          ),
          backgroundColor: CoresApp.sucesso,
        ),
      );
    } catch (e) {
      if (!modalContext.mounted) return;

      setConfigState(() {
        salvandoConfiguracoes = false;
      });

      ScaffoldMessenger.of(modalContext).showSnackBar(
        SnackBar(
          content: Text(
            'Erro ao salvar configurações: $e',
          ),
          backgroundColor: CoresApp.erro,
        ),
      );
    }
  }

  // ===============================================================
  // ABRE O MODAL
  // ===============================================================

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

          final camposEtiqueta = camposTemp[etiquetaConfiguracaoSelecionada] ??
              <Map<String, String>>[];

          // =========================================================
          // CONTEÚDO — ETIQUETAS
          // =========================================================

          Widget construirAbaEtiquetas() {
            return Column(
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

          // =========================================================
          // CONTEÚDO — CAMPOS DO EXCEL
          // =========================================================

          Widget construirAbaCamposExcel() {
            return Column(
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
                      if (value == null) return;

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
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 7),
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
                                    textCapitalization:
                                        TextCapitalization.characters,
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
                                    final edited =
                                        await showExcelFieldEditDialog(
                                      context,
                                      Map<String, String>.from(campo),
                                    );
                                    if (edited == null || !context.mounted) {
                                      return;
                                    }
                                    setConfigState(() {
                                      final current =
                                          camposEtiqueta.indexOf(campo);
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
                                          'nome':
                                              '${campo['nome'] ?? ''} cópia',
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

          Widget construirAbaModelosDescricao() {
            return Column(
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
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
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
                                              borderRadius:
                                                  BorderRadius.circular(7),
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
                                  color:
                                      CoresApp.sucesso.withValues(alpha: 0.12),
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
                                  crossAxisAlignment: CrossAxisAlignment.start,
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
