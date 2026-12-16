part of '../comentario_modal.dart';

/// Delivery operations for a single comment session.
extension _CommentSessionDelivery on _CommentSession {
  String montarHtmlEdesk(List<dynamic> delta) => commentHtmlFromDelta(delta);

  TaskModel? obterTaskEdesk() {
    final tarefas = project.subTasks ?? [];

    for (final task in tarefas) {
      if (task.edeskWorkNumber.isNotEmpty) {
        return task;
      }
    }

    return null;
  }

  Future<void> enviarSomentePercentual(
      BuildContext context, StateSetter setState) async {
    if (salvando || testandoEdesk || enviandoEdesk) {
      return;
    }
    final owner = FirebaseAuth.instance.currentUser?.uid;
    if (owner == null) {
      return;
    }
    setState(() => enviandoEdesk = true);
    try {
      String? sentWork;
      final value = await showDialog<double>(
          context: context,
          barrierDismissible: false,
          builder: (_) => StandalonePercentageDialog(
              tasks: project.subTasks ?? [],
              initialValue: percentualController.text,
              canSend: () =>
                  editorOpen && FirebaseAuth.instance.currentUser?.uid == owner,
              onSend: (task, percentage) async {
                final service = EdeskService();
                try {
                  var url = task.edeskUrl?.trim() ?? '';
                  if (url.isEmpty) {
                    url = 'https://promob.e-desk.com.br';
                  }
                  if (!url.startsWith('http://') &&
                      !url.startsWith('https://')) {
                    url = 'https://$url';
                  }
                  sentWork = task.edeskWorkNumber;
                  return await service.executarPercentualViaPython(
                      pageUri: Uri.parse(url),
                      solicitacao: project.id,
                      idTrabalho: task.edeskWorkNumber,
                      trabalhoNome: task.stage,
                      percentualRealizado: percentage);
                } finally {
                  service.dispose();
                }
              }));
      if (value != null &&
          context.mounted &&
          FirebaseAuth.instance.currentUser?.uid == owner) {
        setState(() {
          workPercentages.rows.first.work = sentWork;
          percentualController.text = value.toString().replaceAll('.', ',');
        });
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'Porcentagem confirmada no E-Desk. Nenhum comentário foi publicado.')));
      }
    } finally {
      if (context.mounted) {
        setState(() => enviandoEdesk = false);
      }
    }
  }

  Future<void> executarEdesk({
    required BuildContext dialogContext,
    required StateSetter setDialogState,
    required bool enviar,
    bool adicionarFila = false,
  }) async {
    if (salvando ||
        testandoEdesk ||
        enviandoEdesk ||
        !editorOpen ||
        !stageAllowed()) {
      return;
    }
    if (enviar && podeSalvarEnviado()) {
      await salvarPublicacao(dialogContext, setDialogState);
      return;
    }
    if ((enviar || adicionarFila) &&
        commentSaveGate.alreadySent(identidadeConteudoAtual())) {
      ScaffoldMessenger.of(dialogContext).showSnackBar(const SnackBar(
          content: Text(
              'Este comentário já foi publicado no E-Desk e salvo no app.')));
      return;
    }
    if (!validarPercentual(dialogContext)) {
      return;
    }
    final texto = commentOrderedText(blocosParaPersistir());
    final editorDeltaPreview =
        CommentDocumentSnapshot(editorController.document.toDelta().toJson())
            .delta;
    late final String textoEdesk;
    try {
      textoEdesk = montarHtmlEdesk(editorDeltaPreview);
    } on FormatException catch (error) {
      if (dialogContext.mounted) {
        ScaffoldMessenger.of(dialogContext)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
      return;
    }

    final imagensParaEnvio = imagensBase64.isNotEmpty
        ? List<String>.from(imagensBase64)
        : (imagemBase64 != null ? <String>[imagemBase64!] : <String>[]);

    // O EdeskService continua recebendo String. Quando há mais de uma
    // imagem, enviamos a lista codificada em JSON; o Python atualizado
    // abaixo entende os dois formatos.
    final String? imagemPayload = imagensParaEnvio.isEmpty
        ? null
        : (imagensParaEnvio.length == 1
            ? imagensParaEnvio.first
            : jsonEncode(imagensParaEnvio));

    if (texto.isEmpty && imagensParaEnvio.isEmpty) {
      if (!dialogContext.mounted) {
        return;
      }

      ScaffoldMessenger.of(dialogContext).showSnackBar(
        SnackBar(
          content: const Text(
            'Digite um comentário ou adicione um print.',
          ),
          backgroundColor: CoresApp.erro,
        ),
      );

      return;
    }

    var task = obterTaskEdesk();
    final percentageTargets = workPercentages.values;
    if (percentageTargets.isNotEmpty) {
      task = (project.subTasks ?? [])
          .where(
              (t) => t.edeskWorkNumber == percentageTargets.first['idTrabalho'])
          .firstOrNull;
    }

    if (task == null) {
      if (!dialogContext.mounted) {
        return;
      }

      ScaffoldMessenger.of(dialogContext).showSnackBar(
        SnackBar(
          content: const Text(
            'Este projeto não possui uma etapa com E-Desk configurado.',
          ),
          backgroundColor: CoresApp.erro,
          duration: const Duration(seconds: 5),
        ),
      );

      return;
    }

    var edeskUrl = task.edeskUrl?.trim() ?? '';
    final idTrabalho = task.edeskWorkNumber;
    final solicitacao = project.id.trim();

    if (edeskUrl.isEmpty) {
      edeskUrl = 'https://promob.e-desk.com.br';
    }

    if (!edeskUrl.startsWith('http://') && !edeskUrl.startsWith('https://')) {
      edeskUrl = 'https://$edeskUrl';
    }

    final edeskUri = Uri.tryParse(edeskUrl);

    if (edeskUri == null || edeskUri.host.isEmpty) {
      if (!dialogContext.mounted) {
        return;
      }

      ScaffoldMessenger.of(dialogContext).showSnackBar(
        const SnackBar(content: Text('URL do E-Desk inválida.')),
      );

      return;
    }

    if (idTrabalho.isEmpty) {
      if (!dialogContext.mounted) {
        return;
      }

      ScaffoldMessenger.of(dialogContext).showSnackBar(
        const SnackBar(
          content: Text(
            'Não foi possível identificar o ID do trabalho E-Desk.',
          ),
        ),
      );

      return;
    }

    if (solicitacao.isEmpty) {
      if (!dialogContext.mounted) {
        return;
      }

      ScaffoldMessenger.of(dialogContext).showSnackBar(
        const SnackBar(
          content: Text(
            'A solicitação E-Desk não foi informada na tarefa.',
          ),
        ),
      );

      return;
    }

    if (!stageAllowed()) {
      return;
    }
    final queueStore = FirebaseCommentQueueStore();
    QueuedComment? queuePayload;
    try {
      queuePayload = QueuedComment({
        'projectId': solicitacao,
        'client': project.client,
        'workId': idTrabalho,
        'workName': task.stage,
        'type': tipoComentario,
        'text': texto,
        'html': textoEdesk,
        'delta': editorDeltaPreview,
        'images': imagensParaEnvio,
        'percentage': null,
        'percentuaisTrabalhos': percentageTargets,
        'snapshot': capturarComentario(),
      });
    } catch (error) {
      if ((adicionarFila || additionalBlocks.isNotEmpty) &&
          dialogContext.mounted) {
        ScaffoldMessenger.of(dialogContext)
            .showSnackBar(SnackBar(content: Text('$error')));
        return;
      }
    }
    if (adicionarFila || enviar && additionalBlocks.isNotEmpty) {
      setDialogState(() => salvando = true);
      var preparedSuccessfully = false;
      try {
        // Build and validate every snapshot before the first queue write.
        // Retrying preparation is idempotent: IDs derive from immutable content.
        final blockWorkIds = additionalBlocks.map((b) => b.workId).toSet();
        final assignedPercentageWorks = <String>{};
        List<Map<String, dynamic>> blockPercentages(String id) =>
            assignedPercentageWorks.add(id)
                ? percentageTargets.where((t) => t['idTrabalho'] == id).toList()
                : [];
        final prepared = <QueuedComment>[
          QueuedComment({
            ...queuePayload!.data,
            'percentuaisTrabalhos': percentageTargets
                .where((t) => !blockWorkIds.contains(t['idTrabalho']))
                .toList(),
            'snapshot': {
              ...queuePayload.snapshot,
              'comentariosSeparados': [],
              'percentuaisTrabalhos': percentageTargets
                  .where((t) => !blockWorkIds.contains(t['idTrabalho']))
                  .toList()
            }
          }),
          for (final block in additionalBlocks)
            QueuedComment({
              'projectId': solicitacao,
              'client': project.client,
              'workId': block.workId,
              'workName': block.title,
              'type': tipoComentario,
              'text': '${block.title}\n${block.text}',
              'html': montarHtmlEdesk([
                {'insert': '${block.title}\n${block.text}\n'}
              ]),
              'delta': [
                {'insert': '${block.title}\n${block.text}\n'}
              ],
              'images': <String>[],
              'percentage': null,
              'percentuaisTrabalhos': blockPercentages(block.workId),
              'snapshot': {
                'comentario': '${block.title}\n${block.text}',
                'tipoComentario': tipoComentario,
                'imagemBase64': null,
                'imagensBase64': <String>[],
                'blocosComentario': [
                  {'tipo': 'texto', 'valor': '${block.title}\n${block.text}\n'}
                ],
                'percentuaisTrabalhos': [],
              },
            }),
        ];
        var added = false;
        for (final item in prepared) {
          if (!stageAllowed() || !dialogContext.mounted) {
            throw StateError('A conta mudou.');
          }
          added = await queueStore.enqueue(item) || added;
        }
        preparedSuccessfully = true;
        if (dialogContext.mounted && stageAllowed()) {
          ScaffoldMessenger.of(dialogContext).showSnackBar(SnackBar(
              content: Text(added
                  ? 'Comentário adicionado à fila. Revise e confirme o lote para enviar.'
                  : 'Este comentário já está na fila. Abra a fila para conferir seu estado.')));
        }
      } catch (error) {
        if (dialogContext.mounted && stageAllowed()) {
          ScaffoldMessenger.of(dialogContext).showSnackBar(SnackBar(
              content: Text(
                  'Não foi possível confirmar a inclusão na fila: $error')));
        }
      } finally {
        if (dialogContext.mounted) {
          setDialogState(() => salvando = false);
        }
      }
      if (preparedSuccessfully &&
          enviar &&
          dialogContext.mounted &&
          stageAllowed()) {
        await CommentQueueDialog.show(dialogContext);
      }
      return;
    }

    if (enviar) {
      setDialogState(() {
        enviandoEdesk = true;
      });
    } else {
      setDialogState(() {
        testandoEdesk = true;
      });
    }

    final identidadeDoEnvio = identidadeConteudoAtual();
    final idDoComentarioEnviado = comentarioSelecionadoId;
    final dadosCapturados = capturarComentario();
    final dadosDoEnvio = <String, dynamic>{
      ...dadosCapturados,
      ...commentCategoryFields(dadosCapturados),
      'modoExecucao': 'Envio',
      'projetoId': project.id.trim(),
    };
    EdeskService? service;

    try {
      final firebaseUser = FirebaseAuth.instance.currentUser;

      if (firebaseUser == null) {
        throw Exception('Usuário não autenticado no Firebase.');
      }

      if (enviar) {
        final matching = queuePayload;
        if (matching != null) {
          final entry = await queueStore
              .get(matching.id)
              .timeout(const Duration(seconds: 15));
          if (entry != null && entry.state != 'cancelled') {
            throw StateError(
                'Este comentário está na fila (${entry.label}). Use a Fila de comentários para evitar duplicação.');
          }
        }
      }
      if (!stageAllowed() ||
          FirebaseAuth.instance.currentUser?.uid != firebaseUser.uid) {
        throw StateError('A conta mudou. Abra o comentário novamente.');
      }
      service = EdeskService();

      final resultado = await service.executarComentarioViaPython(
        pageUri: edeskUri,
        solicitacao: solicitacao,
        idTrabalho: idTrabalho,
        tipoComentario: tipoComentario,
        texto: textoEdesk,
        editorDeltaPreview: editorDeltaPreview,
        imagemBase64: imagemPayload,
        percentuaisTrabalhos: percentageTargets,
        enviar: enviar,
      );

      if (resultado.statusCode == 499) {
        return;
      }
      if (enviar && (resultado.confirmed || resultado.commentPublished)) {
        unawaited(UsageRecorder.instance.record('comments', 'comment_published',
            outcome: 'success',
            projectId: project.id,
            expectedUid: firebaseUser.uid));
        void registrarPublicacao() {
          idComentarioEnviadoParaSalvar = idDoComentarioEnviado;
          comentarioEnviadoParaSalvar = {
            ...dadosDoEnvio,
            ...ProjectUpdateService.confirmedCommentFields(DateTime.now()),
            'usuarioId': firebaseUser.uid,
            'usuario':
                firebaseUser.displayName ?? firebaseUser.email ?? 'Usuário',
            'tentativas': 1,
            'percentualPendente': !resultado.confirmed,
            'resultadosPercentuais': resultado.percentageResults,
          };
          commentSaveGate.receiveResult(
              content: identidadeDoEnvio, sending: enviar, confirmed: true);
        }

        if (dialogContext.mounted) {
          setDialogState(registrarPublicacao);
        } else {
          registrarPublicacao();
        }
        if (!dialogContext.mounted) {
          await persistirPublicacao();
          return;
        }
        await salvarPublicacao(dialogContext, setDialogState);
        if (!resultado.confirmed && dialogContext.mounted) {
          ScaffoldMessenger.of(dialogContext).showSnackBar(SnackBar(
            content: Text(resultado.message),
            duration: const Duration(seconds: 12),
          ));
        }
        return;
      }

      if (!dialogContext.mounted) {
        return;
      }

      ScaffoldMessenger.of(dialogContext).showSnackBar(
        SnackBar(
          content: Text(resultado.message),
          backgroundColor:
              resultado.confirmed ? CoresApp.sucesso : CoresApp.erro,
          duration: const Duration(seconds: 5),
        ),
      );
    } catch (e) {
      if (dialogContext.mounted) {
        ScaffoldMessenger.of(dialogContext).showSnackBar(
          SnackBar(
            content: Text('Erro E-Desk: $e'),
            backgroundColor: CoresApp.erro,
            duration: const Duration(seconds: 6),
          ),
        );
      }
    } finally {
      try {
        service?.dispose();
      } catch (_) {}

      if (dialogContext.mounted) {
        setDialogState(() {
          testandoEdesk = false;
          enviandoEdesk = false;
        });
      }
    }
  }
}
