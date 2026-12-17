part of '../comentario_modal.dart';

/// Settings operations for a single comment session.
extension _CommentSessionSettings on _CommentSession {
  void desfazerCorrecaoReferencia(
      BuildContext dialogContext, StateSetter setDialogState) {
    final correction = lastReferenceCorrection;
    if (correction == null ||
        !dialogContext.mounted ||
        !stageAllowed() ||
        salvando ||
        testandoEdesk ||
        enviandoEdesk) return;
    applyingReferenceCorrection = true;
    var restored = false;
    try {
      restored = correction.undo(editorController);
    } finally {
      applyingReferenceCorrection = false;
    }
    if (restored) {
      setDialogState(() => lastReferenceCorrection = null);
    } else {
      ScaffoldMessenger.of(dialogContext).showSnackBar(const SnackBar(
          content: Text(
              'O texto foi editado após a correção. Use Ctrl+Z para desfazer sem substituir essas alterações.')));
    }
  }

  void corrigirNomeEDatas(
      BuildContext dialogContext, StateSetter setDialogState) {
    if (!stageAllowed() || salvando || testandoEdesk || enviandoEdesk) return;
    final previous = commentReference.latest;
    if (previous == null) return;
    applyingReferenceCorrection = true;
    CommentReferenceCorrection? correction;
    try {
      correction = correctCommentFromReference(editorController, previous);
    } finally {
      applyingReferenceCorrection = false;
    }
    if (correction == null) {
      ScaffoldMessenger.of(dialogContext).showSnackBar(const SnackBar(
          content:
              Text('Não há nome, datas ou percentual correspondentes para corrigir.')));
      return;
    }
    setDialogState(() => lastReferenceCorrection = correction);
    ScaffoldMessenger.of(dialogContext).showSnackBar(SnackBar(
        content: const Text(
            'Nome, datas e percentual atualizados no rascunho usando o último acompanhamento.'),
        duration: const Duration(seconds: 10),
        action: SnackBarAction(
            label: 'Desfazer',
            onPressed: () =>
                desfazerCorrecaoReferencia(dialogContext, setDialogState))));
  }

  void inserirModeloDescricao(
    String nomeModelo,
    BuildContext dialogContext,
    StateSetter setDialogState,
  ) {
    final modelo = modelosDescricao.where(
      (item) => item['nome'] == nomeModelo,
    );
    if (modelo.isEmpty) {
      return;
    }

    final conteudo = (modelo.first['conteudo'] ?? '').trim();
    if (conteudo.isEmpty) {
      ScaffoldMessenger.of(dialogContext).showSnackBar(
        SnackBar(
          content: Text('O modelo "$nomeModelo" ainda não tem conteúdo.'),
          backgroundColor: CoresApp.erro,
        ),
      );
      return;
    }

    lastReferenceCorrection = null;
    insertCommentTemplate(editorController, conteudo,
        excelImage:
            imagensExcelBase64.isEmpty ? null : imagensExcelBase64.last);
    if (commentStage != null && stageAllowed()) {
      applyCommentStage(editorController, commentStage!);
    }
    setDialogState(() {
      modeloDescricaoSelecionado = nomeModelo;
    });
    editorFocusNode.requestFocus();
  }

  Future<void> carregarConfiguracoesComentariosEdesk(
    BuildContext dialogContext,
    StateSetter setDialogState,
  ) async {
    if (carregandoConfiguracoesEdesk) {
      return;
    }

    setDialogState(() {
      carregandoConfiguracoesEdesk = true;
    });

    try {
      final snapshot =
          await commentSettingsService.carregarConfiguracoesComentariosEdesk();

      if (!dialogContext.mounted) {
        return;
      }

      // -------------------------------------------------------------
      // Ainda não existe configuração salva.
      // Mantemos os valores padrão definidos acima.
      // -------------------------------------------------------------

      if (!snapshot.exists) {
        configuracoesEdeskCarregadas = true;

        if (etiquetasComentario.isNotEmpty &&
            !etiquetasComentario.contains(etiquetaSelecionada)) {
          etiquetaSelecionada = etiquetasComentario.first;
        }

        return;
      }

      final dados = snapshot.data();

      if (dados == null) {
        configuracoesEdeskCarregadas = true;
        return;
      }

      // -------------------------------------------------------------
      // CARREGA ETIQUETAS
      // -------------------------------------------------------------

      final etiquetasFirebase = dados['etiquetas'];

      final novasEtiquetas = <String>[];

      if (etiquetasFirebase is List) {
        for (final item in etiquetasFirebase) {
          final nome = item.toString().trim();

          if (nome.isNotEmpty && !novasEtiquetas.contains(nome)) {
            novasEtiquetas.add(nome);
          }
        }
      }

      // -------------------------------------------------------------
      // CARREGA CAMPOS DO EXCEL
      // -------------------------------------------------------------

      final novosModelosDescricao = <Map<String, String>>[];
      final modelosFirebase = dados['modelosDescricao'];
      if (modelosFirebase is List) {
        for (final item in modelosFirebase.whereType<Map>()) {
          final nome = item['nome']?.toString().trim() ?? '';
          final conteudo = item['conteudo']?.toString() ?? '';
          if (nome.isNotEmpty) {
            novosModelosDescricao.add({
              'nome': nome,
              'conteudo': conteudo,
            });
          }
        }
      }

      final novosCampos = <String, List<Map<String, String>>>{};

      final camposFirebase = dados['camposExcel'];

      if (camposFirebase is Map) {
        for (final entry in camposFirebase.entries) {
          final etiqueta = entry.key.toString().trim();

          if (etiqueta.isEmpty) {
            continue;
          }

          final listaCampos = <Map<String, String>>[];

          final valor = entry.value;

          if (valor is List) {
            for (final campo in valor) {
              if (campo is Map) {
                final nome = campo['nome']?.toString().trim() ?? '';
                final intervalo =
                    campo['intervalo']?.toString().trim().toUpperCase() ?? '';

                if (nome.isNotEmpty || intervalo.isNotEmpty) {
                  listaCampos.add({
                    'nome': nome,
                    'intervalo': intervalo,
                  });
                }
              }
            }
          }

          novosCampos[etiqueta] = listaCampos;
        }
      }

      // -------------------------------------------------------------
      // ATUALIZA O MODAL PRINCIPAL
      // -------------------------------------------------------------

      setDialogState(() {
        // O Firebase é a fonte definitiva da configuração.
// Inclusive uma lista vazia precisa ser respeitada.
        etiquetasComentario = List<String>.from(novasEtiquetas);

        camposExcelPorEtiqueta = {
          for (final etiqueta in etiquetasComentario)
            etiqueta: List<Map<String, String>>.from(
              novosCampos[etiqueta] ?? const [],
            ),
        };
        modelosDescricao = novosModelosDescricao;
        if (!modelosDescricao.any(
          (modelo) => modelo['nome'] == modeloDescricaoSelecionado,
        )) {
          modeloDescricaoSelecionado = null;
        }

        if (!etiquetasComentario.contains(etiquetaSelecionada)) {
          etiquetaSelecionada =
              etiquetasComentario.isNotEmpty ? etiquetasComentario.first : '';
        }

        campoExcelSelecionado = null;
        configuracoesEdeskCarregadas = true;
      });
    } catch (e) {
      debugPrint(
        'Erro ao carregar configurações dos comentários E-Desk: $e',
      );

      // Se ocorrer erro no Firebase, mantemos a configuração local
      // para não impedir a abertura do modal.
      configuracoesEdeskCarregadas = true;
    } finally {
      setDialogState(() {
        carregandoConfiguracoesEdesk = false;
      });
    }
  }

  Future<void> carregarEtiquetaProjeto(
    BuildContext dialogContext,
    StateSetter setDialogState,
  ) async {
    try {
      final snapshot =
          await commentSettingsService.carregarEtiquetaProjeto(project.id);
      if (!dialogContext.mounted) {
        return;
      }

      final etiquetaSalva =
          snapshot.data()?['etiquetaComentarioEdesk']?.toString().trim() ?? '';

      if (etiquetaSalva.isNotEmpty &&
          etiquetasComentario.contains(etiquetaSalva)) {
        setDialogState(() {
          etiquetaSelecionada = etiquetaSalva;
          campoExcelSelecionado = null;
          imagemExcelBase64 = null;
        });
      }
    } catch (e) {
      debugPrint('Erro ao carregar etiqueta E-Desk do projeto: $e');
    }
  }

  Future<void> salvarEtiquetaProjeto(String etiqueta) =>
      commentSettingsService.salvarEtiquetaProjeto(project.id, etiqueta);

  List<Map<String, String>> camposExcelEtiquetaAtual() {
    return camposExcelPorEtiqueta[etiquetaSelecionada] ?? const [];
  }

  Future<void> abrirConfiguracoesComentariosEdesk(
    BuildContext parentContext,
    StateSetter setDialogStatePrincipal,
  ) =>
      showCommentSettingsDialog(
        parentContext,
        etiquetasComentario: etiquetasComentario,
        camposExcelPorEtiqueta: camposExcelPorEtiqueta,
        modelosDescricao: modelosDescricao,
        etiquetaSelecionada: etiquetaSelecionada,
        salvarConfiguracoesComentariosEdesk:
            commentSettingsService.salvarConfiguracoesComentariosEdesk,
        onSaved: (etiquetasTemp, camposTemp, modelosTemp) {
          configuracoesEdeskCarregadas = true;

          setDialogStatePrincipal(() {
            etiquetasComentario = List<String>.from(etiquetasTemp);

            camposExcelPorEtiqueta = {
              for (final entry in camposTemp.entries)
                entry.key: entry.value
                    .map(
                      (campo) => <String, String>{
                        'nome': campo['nome']?.trim() ?? '',
                        'intervalo':
                            campo['intervalo']?.trim().toUpperCase() ?? '',
                      },
                    )
                    .toList(),
            };
            modelosDescricao = modelosTemp
                .map(
                  (modelo) => <String, String>{
                    'nome': modelo['nome']!.trim(),
                    'conteudo': modelo['conteudo']!,
                  },
                )
                .toList();
            if (!modelosDescricao.any(
              (modelo) => modelo['nome'] == modeloDescricaoSelecionado,
            )) {
              modeloDescricaoSelecionado = null;
            }

            if (!etiquetasComentario.contains(etiquetaSelecionada)) {
              etiquetaSelecionada = etiquetasComentario.isNotEmpty
                  ? etiquetasComentario.first
                  : '';
            }

            campoExcelSelecionado = null;
            imagemExcelBase64 = null;
          });
        },
      );
}
