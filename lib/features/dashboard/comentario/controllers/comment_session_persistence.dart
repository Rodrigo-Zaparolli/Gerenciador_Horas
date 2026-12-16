part of '../comentario_modal.dart';

/// Persistence operations for a single comment session.
extension _CommentSessionPersistence on _CommentSession {
  CollectionReference<Map<String, dynamic>> comentariosRef() {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Usuário não autenticado.');
    }

    return FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('projects')
        .doc(project.id.trim())
        .collection('comentarios_edesk');
  }

  Future<void> excluirComentario(
    BuildContext dialogContext,
    StateSetter setDialogState,
    String comentarioId,
  ) async {
    if (excluindo) {
      return;
    }
    final confirmar = await showDialog<bool>(
      context: dialogContext,
      builder: (confirmContext) {
        AppAppearance.watch(confirmContext);

        return AlertDialog(
          backgroundColor: CoresTelas.fundoModal,
          title: Row(
            children: [
              Icon(
                Icons.delete_outline_rounded,
                color: CoresApp.erro,
              ),
              const SizedBox(width: 8),
              Text(
                'Excluir comentário',
                style: TextStyle(
                  color: CoresApp.textoPrincipal,
                ),
              ),
            ],
          ),
          content: Text(
            'Deseja realmente excluir este comentário?',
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
              icon: const Icon(
                Icons.delete_outline_rounded,
                size: 17,
              ),
              label: const Text('Excluir'),
              onPressed: () {
                Navigator.of(confirmContext).pop(true);
              },
            ),
          ],
        );
      },
    );

    if (confirmar != true || excluindo || !dialogContext.mounted) {
      return;
    }

    setDialogState(() {
      excluindo = true;
    });

    try {
      final ref = comentariosRef();
      final doc = ref.doc(comentarioId);
      await FirebaseFirestore.instance
          .runTransaction<void>((transaction) async {
        final current = await transaction.get(doc);
        _removeCommentParts(
            transaction, doc, _commentPartCount(current.data()));
        transaction.delete(doc);
      });
      if (!dialogContext.mounted) {
        excluindo = false;
        return;
      }

      if (comentarioSelecionadoId == comentarioId) {
        comentarioController.clear();
        percentualController.clear();
        comentarioFocusNode.unfocus();
        carregarDocumentoComentario();

        setDialogState(() {
          comentarioSelecionadoId = null;
          idRascunhoParaSalvar = null;
          imagemBase64 = imagemExcelBase64;
          tipoComentario = 'Interno';
        });
      }

      setDialogState(() {
        excluindo = false;
      });

      if (!dialogContext.mounted) {
        return;
      }

      ScaffoldMessenger.of(dialogContext).showSnackBar(
        SnackBar(
          content: const Text(
            'Comentário excluído com sucesso.',
          ),
          backgroundColor: CoresApp.sucesso,
        ),
      );
    } catch (e) {
      if (!dialogContext.mounted) {
        excluindo = false;
        return;
      }
      setDialogState(() {
        excluindo = false;
      });

      if (!dialogContext.mounted) {
        return;
      }

      ScaffoldMessenger.of(dialogContext).showSnackBar(
        SnackBar(
          content: Text(
            'Erro ao excluir comentário: $e',
          ),
          backgroundColor: CoresApp.erro,
        ),
      );
    }
  }

  String identidadeConteudoAtual() => jsonEncode({
        'delta': editorController.document.toDelta().toJson(),
        'percentual': percentualController.text,
        'percentuaisTrabalhos': workPercentages.draft,
        'comentariosSeparados':
            additionalBlocks.map((b) => b.toJson()).toList(),
        'tipo': tipoComentario,
      });

  bool podeSalvarEnviado() =>
      comentarioEnviadoParaSalvar != null && commentSaveGate.hasPendingSave;

  Map<String, dynamic> capturarComentario() => {
        'comentario': commentOrderedText(blocosParaPersistir()),
        'imagemBase64': imagemBase64,
        'imagensBase64': imagensBase64.isNotEmpty
            ? List<String>.from(imagensBase64)
            : (imagemBase64 != null ? <String>[imagemBase64!] : <String>[]),
        'blocosComentario': blocosParaPersistir(),
        'tipoComentario': tipoComentario,
        'modeloDescricao': modeloDescricaoSelecionado,
        'etapaComentario':
            commentStageNameFromText(editorController.document.toPlainText()),
        'percentualRealizado':
            parseCommentPercentage(percentualController.text),
        'percentuaisTrabalhos': workPercentages.draft,
        'comentariosSeparados':
            additionalBlocks.map((b) => b.toJson()).toList(),
        'tipoComentarioEdesk': edeskCommentTypeCode(tipoComentario),
        'projetoId': project.id.trim(),
      };

  Future<void> persistirPublicacao() async {
    final firebaseUser = FirebaseAuth.instance.currentUser;

    if (firebaseUser == null) {
      throw Exception('Usuário não autenticado no Firebase.');
    }

    final ref = comentariosRef();

    if (comentarioEnviadoParaSalvar!['usuarioId'] != firebaseUser.uid) {
      throw StateError(
          'A conta foi alterada. Abra novamente o coment\u00e1rio.');
    }
    final dados = Map<String, dynamic>.from(comentarioEnviadoParaSalvar!);

    if (idComentarioEnviadoParaSalvar == null) {
      // Reserve the ID before writing: an uncertain Firebase response can
      // then be retried without creating a second history entry.
      idComentarioEnviadoParaSalvar = ref.doc().id;
      comentarioEnviadoParaSalvar!['dataHora'] = FieldValue.serverTimestamp();
    }
    dados.addAll(comentarioEnviadoParaSalvar!);
    dados['atualizadoEm'] = FieldValue.serverTimestamp();
    final doc = ref.doc(idComentarioEnviadoParaSalvar);
    final content = _CommentHistoryContent(dados);
    await commentSaveGate.persistPending(() =>
        FirebaseFirestore.instance.runTransaction<void>((transaction) async {
          final previous = await transaction.get(doc);
          content.write(transaction, doc, previous.data());
        }).timeout(const Duration(seconds: 20)));
  }

  Future<void> salvarPublicacao(
    BuildContext dialogContext,
    StateSetter setDialogState,
  ) async {
    if (!podeSalvarEnviado()) {
      return;
    }
    if (dialogContext.mounted) {
      setDialogState(() {
        salvando = true;
      });
    }

    try {
      await persistirPublicacao();

      if (!dialogContext.mounted) {
        return;
      }
      comentarioFocusNode.unfocus();

      setDialogState(() {
        salvando = false;
        comentarioSelecionadoId = idComentarioEnviadoParaSalvar;
        idRascunhoParaSalvar = null;
      });

      ScaffoldMessenger.of(dialogContext).showSnackBar(
        SnackBar(
          content: const Text('Comentário publicado no E-Desk e salvo no app.'),
          backgroundColor: CoresApp.sucesso,
        ),
      );
    } catch (e) {
      if (!dialogContext.mounted) {
        return;
      }

      setDialogState(() {
        salvando = false;
      });

      ScaffoldMessenger.of(dialogContext).showSnackBar(
        SnackBar(
          content: Text(
              'Publicado no E-Desk, mas não foi possível confirmar o salvamento no app. '
              'Use Salvar para tentar novamente, sem reenviar. '
              '${recoveryError(e, operation: 'salvar o comentário')}'),
          backgroundColor: CoresApp.erro,
        ),
      );
    }
  }

  Future<void> salvarComentario(
    BuildContext dialogContext,
    StateSetter setDialogState,
  ) async {
    if (salvando || testandoEdesk || enviandoEdesk) {
      return;
    }
    final identidade = identidadeConteudoAtual();
    if (!podeSalvarEnviado() && commentSaveGate.alreadySent(identidade)) {
      ScaffoldMessenger.of(dialogContext).showSnackBar(const SnackBar(
          content: Text('Comentário publicado no E-Desk e salvo no app.')));
      return;
    }
    await commentSaveGate.saveManually(
      content: identidade,
      savePublication: () => salvarPublicacao(dialogContext, setDialogState),
      saveDraft: () async {
        if (!validarPercentual(dialogContext)) {
          return;
        }
        final dados = capturarComentario();
        if ((dados['comentario'] as String).trim().isEmpty &&
            (dados['imagensBase64'] as List).isEmpty) {
          ScaffoldMessenger.of(dialogContext).showSnackBar(const SnackBar(
              content: Text('Digite um comentário ou adicione uma imagem.')));
          return;
        }
        setDialogState(() => salvando = true);
        try {
          final user = FirebaseAuth.instance.currentUser;
          if (user == null) {
            throw StateError('Entre novamente na sua conta.');
          }
          final ref = comentariosRef();
          final selecionado = comentarioSelecionadoId == null
              ? null
              : ref.doc(comentarioSelecionadoId);
          idRascunhoParaSalvar ??= ref.doc().id;
          final novo = ref.doc(idRascunhoParaSalvar);
          final content = _CommentHistoryContent(dados);
          final salvoId = await FirebaseFirestore.instance
              .runTransaction<String>((transaction) async {
            final anterior =
                selecionado == null ? null : await transaction.get(selecionado);
            final dadosAnteriores = anterior?.data() ?? <String, dynamic>{};
            final atualizarRascunho = anterior?.exists == true &&
                dadosAnteriores['status'] != 'Enviado';
            final destino = atualizarRascunho ? selecionado! : novo;
            final dadosDestino = atualizarRascunho
                ? dadosAnteriores
                : (await transaction.get(novo)).data();
            content.write(transaction, destino, dadosDestino, metadata: {
              'status': 'Rascunho',
              'modoExecucao': 'Rascunho',
              'usuarioId': user.uid,
              'usuario': user.displayName ?? user.email ?? 'Usuário',
              'dataHora': atualizarRascunho
                  ? (dadosAnteriores['dataHora'] ??
                      FieldValue.serverTimestamp())
                  : FieldValue.serverTimestamp(),
              'atualizadoEm': FieldValue.serverTimestamp(),
            });
            return destino.id;
          }).timeout(const Duration(seconds: 20));
          if (!dialogContext.mounted) {
            return;
          }
          setDialogState(() {
            comentarioSelecionadoId = salvoId;
            idRascunhoParaSalvar = null;
          });
          ScaffoldMessenger.of(dialogContext).showSnackBar(const SnackBar(
              content: Text(
                  'Rascunho salvo no app. Para publicar no E-Desk, use Enviar comentário.')));
        } catch (error) {
          if (dialogContext.mounted) {
            ScaffoldMessenger.of(dialogContext).showSnackBar(SnackBar(
                content: Text(error is FormatException
                    ? error.message
                    : recoveryError(error, operation: 'salvar o rascunho')),
                backgroundColor: CoresApp.erro));
          }
        } finally {
          if (dialogContext.mounted) {
            setDialogState(() => salvando = false);
          }
        }
      },
    );
  }
}

const _commentPartSize = 350000;
const _maxCommentParts = 24;

int _commentPartCount(Map<String, dynamic>? data) {
  final count = data?['contentParts'];
  if (count == null) return 0;
  if (count is! int || count < 0 || count > _maxCommentParts) {
    throw StateError('Conteudo do comentario invalido.');
  }
  return count;
}

void _removeCommentParts(
  Transaction transaction,
  DocumentReference<Map<String, dynamic>> doc,
  int count, {
  int keep = 0,
}) {
  for (var i = keep; i < count; i++) {
    transaction.delete(doc.collection('content').doc('$i'));
  }
}

class _CommentHistoryContent {
  _CommentHistoryContent(this.data) {
    final content = {for (final field in _contentFields) field: data[field]};
    final bytes = utf8.encode(jsonEncode(content));
    if (bytes.length <= 750000) return;
    final encoded = base64Encode(bytes);
    if (encoded.length > _commentPartSize * _maxCommentParts) {
      throw const FormatException(
          'As imagens do comentário excedem o limite. Reduza o tamanho e tente novamente.');
    }
    for (var offset = 0; offset < encoded.length; offset += _commentPartSize) {
      parts.add(encoded.substring(
          offset, (offset + _commentPartSize).clamp(0, encoded.length)));
    }
  }

  static const _contentFields = [
    'comentario',
    'imagemBase64',
    'imagensBase64',
    'blocosComentario',
    'comentariosSeparados',
  ];
  final Map<String, dynamic> data;
  final List<String> parts = [];

  void write(
    Transaction transaction,
    DocumentReference<Map<String, dynamic>> doc,
    Map<String, dynamic>? previous, {
    Map<String, dynamic> metadata = const {},
  }) {
    final fields = {...data, ...metadata};
    final previousCount = _commentPartCount(previous);
    if (parts.isNotEmpty) {
      for (final field in _contentFields) {
        if (previous?.containsKey(field) == true) {
          fields[field] = FieldValue.delete();
        } else {
          fields.remove(field);
        }
      }
      final text = data['comentario'] as String? ?? '';
      fields['comentario'] = String.fromCharCodes(text.runes.take(2000));
      fields['contentParts'] = parts.length;
      for (var i = 0; i < parts.length; i++) {
        transaction
            .set(doc.collection('content').doc('$i'), {'data': parts[i]});
      }
    } else if (previousCount > 0) {
      fields['contentParts'] = FieldValue.delete();
    }
    _removeCommentParts(transaction, doc, previousCount, keep: parts.length);
    transaction.set(doc, fields, SetOptions(merge: true));
  }
}
