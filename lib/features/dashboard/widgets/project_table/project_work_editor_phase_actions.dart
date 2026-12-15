part of '../tabela_projetos_widget.dart';

/// Original editor panel; draft ownership remains with the editor session.
extension _WorkPhaseActions on _ProjectWorkEditorSession {
  Widget _buildWorkPhaseActions(
      {required void Function(void Function()) setDialogState,
      required BuildContext context,
      required BuildContext dialogContext}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Trabalhos Internos do Serviço',
                style: TextStyle(
                  color: CoresApp.textoPrincipal,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Marque as fases desejadas ou escolha enviar todas no botão ao lado.',
                style: TextStyle(
                  color: CoresApp.textoSecundario,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(width: 12),

        // ======================================
// ATUALIZAR FASES E-DESK
// ======================================

        ChecklistDatesButton(
          enabled:
              !savingLinks && !atualizandoFasesEdesk && tempSubTasks.isNotEmpty,
          sourceToken: () => jsonEncode([
            idController.text,
            excelController.text,
            serviceTypeController.text,
            for (final task in tempSubTasks)
              [
                task.startDate.toIso8601String(),
                task.planStart?.toIso8601String(),
                task.planEnd?.toIso8601String()
              ]
          ]),
          stages: () => [for (final task in tempSubTasks) task.stage],
          load: () => loadProjectChecklistHours(
              projectId: project.id,
              reference: excelController.text.trim(),
              previousReference: linkEdit.previousExcel ?? '',
              serviceType: serviceTypeController.text.trim()),
          apply: (periods) => setDialogState(() {
            for (final item in periods.entries) {
              final task = tempSubTasks[item.key];
              task.startDate = item.value[0];
              task.planStart = item.value[0];
              task.planEnd = item.value[1];
            }
          }),
        ),
        const SizedBox(width: 8),
        EdeskPhaseSendButton(
          total: tempSubTasks.length,
          selectedCount: fasesSelecionadasEdesk.length,
          busy: atualizandoFasesEdesk,
          onSend: (enviarTodas) async {
            // ============================================
            // VALIDAÇÕES
            // ============================================

            final id = idController.text.trim();
            final cliente = clientController.text.trim();

            if (id.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text(
                    'Informe o ID da solicitação antes de atualizar o E-Desk.',
                  ),
                  backgroundColor: CoresApp.erro,
                ),
              );
              return;
            }

            if (cliente.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text(
                    'Informe o cliente antes de atualizar o E-Desk.',
                  ),
                  backgroundColor: CoresApp.erro,
                ),
              );
              return;
            }

            if (tempSubTasks.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text(
                    'Este projeto não possui etapas para enviar ao E-Desk.',
                  ),
                  backgroundColor: CoresApp.erro,
                ),
              );
              return;
            }

            // ============================================
            // Define o conjunto exato enviado nesta operação.
            List<int> indices;
            try {
              indices = edeskPhaseIndices(
                  tempSubTasks.length, fasesSelecionadasEdesk,
                  all: enviarTodas);
            } on StateError catch (error) {
              ScaffoldMessenger.of(dialogContext)
                  .showSnackBar(SnackBar(content: Text(error.message)));
              return;
            }
            final List<Map<String, String>> fases = [];
            for (final index in indices) {
              final sub = tempSubTasks[index];
              if (sub.stage.trim().isEmpty) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(SnackBar(
                    content: Text(
                        'A fase ${index + 1} não possui um nome válido.')));
                return;
              }
              fases.add({
                'nome': sub.stage.trim(),
                'dataInicial': _formatDate(sub.startDate),
                'dataFinal':
                    sub.planEnd == null ? '' : _formatDate(sub.planEnd!)
              });
            }
            // ============================================
            // LOG
            // ============================================

            debugPrint('');
            debugPrint(
              '========== ATUALIZAÇÃO FASES E-DESK ==========',
            );
            debugPrint(
              '[E-DESK] Solicitação: $id',
            );
            debugPrint(
              '[E-DESK] Cliente: $cliente',
            );
            debugPrint(
              '[E-DESK] Quantidade de fases: ${fases.length}',
            );

            for (final fase in fases) {
              debugPrint(
                '[E-DESK] '
                '${fase['nome']} | '
                'Inicial=${fase['dataInicial']} | '
                'Final=${fase['dataFinal']}',
              );
            }

            debugPrint(
              '================================================',
            );

            // ============================================
            // MOSTRA O SPINNER IMEDIATAMENTE
            // ============================================

            setDialogState(() {
              atualizandoFasesEdesk = true;
            });

            try {
              final resultado = await EdeskService().atualizarFasesViaPython(
                id: id,
                cliente: cliente,
                fases: fases,

                // ==================================================
                // QUANDO O PYTHON REALMENTE TERMINAR
                // ==================================================

                onConcluido: (sucesso, mensagem) {
                  if (!mounted || !dialogContext.mounted || !context.mounted) {
                    return;
                  }

                  setDialogState(() {
                    atualizandoFasesEdesk = false;
                  });

                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    SnackBar(
                      content: Text(
                        mensagem,
                      ),
                      backgroundColor:
                          sucesso ? CoresApp.sucesso : CoresApp.erro,
                      duration: const Duration(
                        seconds: 5,
                      ),
                    ),
                  );
                },
              );

              if (!mounted || !dialogContext.mounted || !context.mounted)
                return;
              setDialogState(() => atualizandoFasesEdesk = false);
              if (resultado.statusCode == 499) return;
              if (resultado.confirmed) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(SnackBar(
                  content: Text(resultado.message),
                  backgroundColor: CoresApp.sucesso,
                ));
              }
              debugPrint(
                '[E-DESK] Resultado inicial: '
                'confirmed=${resultado.confirmed} | '
                'status=${resultado.statusCode} | '
                'message=${resultado.message}',
              );

              // ==================================================
              // ERRO AO INICIAR O PROCESSO
              //
              // Se o Python nem chegou a iniciar, o callback acima
              // não será chamado.
              // ==================================================

              if (!resultado.confirmed) {
                if (!mounted || !dialogContext.mounted || !context.mounted) {
                  return;
                }

                setDialogState(() {
                  atualizandoFasesEdesk = false;
                });

                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  SnackBar(
                    content: Text(
                      resultado.message,
                    ),
                    backgroundColor: CoresApp.erro,
                    duration: const Duration(
                      seconds: 5,
                    ),
                  ),
                );
              }
            } catch (e) {
              debugPrint(
                '[E-DESK] Erro ao atualizar fases: $e',
              );

              if (!mounted || !dialogContext.mounted || !context.mounted) {
                return;
              }

              setDialogState(() {
                atualizandoFasesEdesk = false;
              });

              ScaffoldMessenger.of(dialogContext).showSnackBar(
                SnackBar(
                  content: Text(
                    'Erro ao atualizar fases no E-Desk: $e',
                  ),
                  backgroundColor: CoresApp.erro,
                  duration: const Duration(
                    seconds: 5,
                  ),
                ),
              );
            }
          },
        ),
        const SizedBox(width: 8),

        // ======================================
        // NOVA ETAPA
        // ======================================

        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: CoresApp.destaque.withValues(alpha: 0.15),
            foregroundColor: CoresApp.destaque,
            elevation: 0,
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 8,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: BorderSide(
                color: CoresApp.destaque.withValues(alpha: 0.5),
              ),
            ),
          ),
          icon: const Icon(
            Icons.playlist_add_rounded,
            size: 18,
          ),
          label: const Text(
            'Nova etapa',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
          onPressed: () {
            int maiorId = 0;

            for (final etapa in tempSubTasks) {
              final id = int.tryParse(
                    etapa.subId.toString(),
                  ) ??
                  0;

              if (id > maiorId) {
                maiorId = id;
              }
            }

            final agora = DateTime.now();

            final novaEtapa = TaskModel(
              subId: '${maiorId + 1}',
              stage: 'Nova Etapa',
              status: 'INI_PRO',
              startDate: agora,
              planStart: agora,
              planEnd: agora,
              estimatedHours: '00:00',
              hourType: _tiposHsOpcoes.first,

              // E-DESK
              edeskUrl: null,
              edeskIdTrabalho: null,
            );

            final ctrl = TextEditingController(
              text: '00:00',
            );

            ctrl.addListener(() {
              estimatedHoursController.text = _calculateTotalEstimatedHours(
                subHoursControllers,
              );
            });

            setDialogState(() {
              tempSubTasks.add(
                novaEtapa,
              );

              subHoursControllers.add(
                ctrl,
              );

              estimatedHoursController.text = _calculateTotalEstimatedHours(
                subHoursControllers,
              );
            });
          },
        ),
      ],
    );
  }
}
