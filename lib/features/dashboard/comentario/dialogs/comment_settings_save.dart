part of 'comment_settings_dialog.dart';

/// Original save actions on the private settings draft.
extension _CommentSettingsSave on _CommentSettingsSession {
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

      if (!modalContext.mounted) {
        return;
      }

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
      if (!modalContext.mounted) {
        return;
      }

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
}
