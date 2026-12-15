part of 'comment_settings_dialog.dart';

/// Original tags actions on the private settings draft.
extension _CommentSettingsTags on _CommentSettingsSession {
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

    if (nome == null || nome.trim().isEmpty) {
      return;
    }

    final nomeLimpo = nome.trim();

    final jaExiste = etiquetasTemp.any(
      (item) => item.toLowerCase() == nomeLimpo.toLowerCase(),
    );

    if (jaExiste) {
      if (!modalContext.mounted) {
        return;
      }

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

    if (novoNome == null || novoNome.trim().isEmpty) {
      return;
    }

    final nomeLimpo = novoNome.trim();

    if (nomeLimpo == etiquetaAtual) {
      return;
    }

    final jaExiste = etiquetasTemp.any(
      (item) =>
          item != etiquetaAtual &&
          item.toLowerCase() == nomeLimpo.toLowerCase(),
    );

    if (jaExiste) {
      if (!modalContext.mounted) {
        return;
      }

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

    if (confirmar != true) {
      return;
    }

    setConfigState(() {
      etiquetasTemp.remove(etiqueta);
      camposTemp.remove(etiqueta);

      if (etiquetaConfiguracaoSelecionada == etiqueta) {
        etiquetaConfiguracaoSelecionada =
            etiquetasTemp.isNotEmpty ? etiquetasTemp.first : '';
      }
    });
  }

  void adicionarCampoExcel(
    StateSetter setConfigState,
  ) {
    if (etiquetaConfiguracaoSelecionada.isEmpty) {
      return;
    }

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
}
