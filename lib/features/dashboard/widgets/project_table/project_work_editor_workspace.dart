part of '../tabela_projetos_widget.dart';

extension _ProjectWorkEditorWorkspace on _ProjectWorkEditorSession {
  void _showEditor() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        AppAppearance.watch(dialogContext);

        return StatefulBuilder(
          builder: (context, setDialogState) {
            AppAppearance.watch(context);
            // =============================================================
            // CARREGA AS CONFIGURAÇÕES DO FIREBASE AO ABRIR O MODAL
            // =============================================================
            //
            // As etiquetas padrão existem apenas como fallback para usuários
            // que ainda não possuem configuração salva.
            //
            // Se já existe configuração no Firebase, ela passa a ser a
            // fonte definitiva.
            // =============================================================

            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 30,
                vertical: 25,
              ),
              child: Container(
                width: 950,
                constraints: const BoxConstraints(
                  maxHeight: 820,
                ),
                decoration: BoxDecoration(
                  color: CoresTelas.fundoModal,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: CoresApp.borda,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: CoresApp.overlay,
                      blurRadius: 30,
                      spreadRadius: 2,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // ==================================================
                    // CABEÇALHO
                    // ==================================================

                    Container(
                      padding: const EdgeInsets.fromLTRB(
                        22,
                        18,
                        14,
                        18,
                      ),
                      decoration: BoxDecoration(
                        color: CoresTelas.fundoModalSecundario,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(18),
                        ),
                        border: Border(
                          bottom: BorderSide(
                            color: CoresApp.bordaSuave,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(9),
                            decoration: BoxDecoration(
                              color: CoresApp.destaque.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Icon(
                              Icons.edit_note_rounded,
                              color: CoresApp.destaque,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Atualize os dados e as etapas do projeto',
                                  style: TextStyle(
                                    color: CoresApp.textoSecundario,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Fechar',
                            icon: Icon(
                              Icons.close_rounded,
                              color: CoresApp.textoSecundario,
                            ),
                            onPressed: savingLinks
                                ? null
                                : () {
                                    Navigator.of(context).pop();
                                  },
                          ),
                        ],
                      ),
                    ),

                    // ==================================================
                    // CONTEÚDO
                    // ==================================================

                    Expanded(
                      child: Scrollbar(
                        controller: linksScrollController,
                        thumbVisibility: true,
                        child: SingleChildScrollView(
                          controller: linksScrollController,
                          padding: const EdgeInsets.all(22),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // ========================================
                              // ID / STATUS
                              // ========================================

                              Row(
                                children: [
                                  Expanded(
                                    flex: 3,
                                    child: TextField(
                                      controller: idController,
                                      style: TextStyle(
                                        color: CoresApp.textoPrincipal,
                                        fontSize: 13,
                                      ),
                                      decoration: _dialogInputDecoration(
                                        label: 'ID',
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    flex: 2,
                                    child: InputDecorator(
                                      decoration: _dialogInputDecoration(
                                        label: 'Status',
                                      ),
                                      child: DropdownButtonHideUnderline(
                                        child: DropdownButton<String>(
                                          value: selectedStatus.isNotEmpty
                                              ? selectedStatus
                                              : null,
                                          dropdownColor: CoresApp.superficie,
                                          isDense: true,
                                          isExpanded: true,
                                          style: TextStyle(
                                            color: CoresApp.textoPrincipal,
                                            fontSize: 13,
                                          ),
                                          icon: Icon(
                                            Icons.keyboard_arrow_down_rounded,
                                            color: CoresApp.textoSecundario,
                                          ),
                                          items: widget.statusList.map((st) {
                                            return DropdownMenuItem<String>(
                                              value: st,
                                              child: Text(st),
                                            );
                                          }).toList(),
                                          onChanged: (value) {
                                            if (value != null) {
                                              setDialogState(
                                                () => selectedStatus = value,
                                              );
                                            }
                                          },
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 12),

                              // ========================================
                              // CLIENTE / SERVIÇO
                              // ========================================

                              Row(
                                children: [
                                  Expanded(
                                    flex: 3,
                                    child: TextField(
                                      controller: clientController,
                                      style: TextStyle(
                                        color: CoresApp.textoPrincipal,
                                        fontSize: 13,
                                      ),
                                      decoration: _dialogInputDecoration(
                                        label: 'Cliente',
                                        icon: Icons.business_rounded,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    flex: 1,
                                    child: TextField(
                                      controller: serviceTypeController,
                                      style: TextStyle(
                                        color: CoresApp.textoPrincipal,
                                        fontSize: 13,
                                      ),
                                      decoration: _dialogInputDecoration(
                                        label: 'Tipo de Serviço',
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 12),

// ========================================
// OBSERVAÇÃO
// ========================================

                              Align(
                                alignment: Alignment.centerLeft,
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 500,
                                  ),
                                  child: SizedBox(
                                    width: double.infinity,
                                    child: TextField(
                                      controller: observacaoController,
                                      style: TextStyle(
                                        color: CoresApp.textoPrincipal,
                                        fontSize: 13,
                                      ),
                                      decoration: _dialogInputDecoration(
                                        label: 'Informações Úteis / Descritivo',
                                        icon: Icons.description_rounded,
                                      ),
                                      maxLines: 2,
                                    ),
                                  ),
                                ),
                              ),

                              const SizedBox(height: 12),

                              // ========================================
                              // PASTA / ARQUIVO
                              // ========================================

                              _buildWorkReferences(
                                  dialogContext: dialogContext,
                                  setDialogState: setDialogState,
                                  context: context),

                              const SizedBox(height: 12),
                              TextField(
                                controller: edeskLinkController,
                                keyboardType: TextInputType.url,
                                decoration: _dialogInputDecoration(
                                  label: 'Link do E-Desk',
                                  icon: Icons.open_in_new_rounded,
                                ).copyWith(
                                  hintText: 'Cole aqui o endereço da solicitação no E-Desk',
                                  helperText: 'Referência opcional. O botão Abrir no E-Desk localiza pelo ID, usando a sessão atual.',
                                ),
                              ),
                              const SizedBox(height: 20),

// ========================================
// TÍTULO ETAPAS + AÇÕES
// ========================================

                              _buildWorkPhaseActions(
                                  setDialogState: setDialogState,
                                  context: context,
                                  dialogContext: dialogContext),
                              const SizedBox(height: 10),

                              // ========================================
                              // LISTA DE ETAPAS
                              // ========================================

                              _buildWorkStages(setDialogState: setDialogState),

                              const SizedBox(height: 15),

                              // ========================================
                              // HORAS GERAIS
                              // ========================================

                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: estimatedHoursController,
                                      readOnly: true,
                                      style: TextStyle(
                                        color: CoresApp.textoPrincipal,
                                        fontSize: 12,
                                      ),
                                      decoration: _dialogInputDecoration(
                                        label: 'Hs Estimadas (Calc.)',
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: TextField(
                                      controller: hourTypeController,
                                      style: TextStyle(
                                        color: CoresApp.textoPrincipal,
                                        fontSize: 12,
                                      ),
                                      decoration: _dialogInputDecoration(
                                        label: 'Tipo de Horas Geral',
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: TextField(
                                      controller: leaderController,
                                      style: TextStyle(
                                        color: CoresApp.textoPrincipal,
                                        fontSize: 12,
                                      ),
                                      decoration: _dialogInputDecoration(
                                        label: 'Líder Prj',
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // ==================================================
                    // RODAPÉ
                    // ==================================================

                    _buildWorkFooter(
                        dialogContext: dialogContext,
                        setDialogState: setDialogState,
                        context: context),
                  ],
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      linksScrollController.dispose();
      idController.dispose();
      clientController.dispose();
      folderController.dispose();
      excelController.dispose();
      edeskLinkController.dispose();
      leaderController.dispose();
      serviceTypeController.dispose();
      hourTypeController.dispose();
      observacaoController.dispose();
      estimatedHoursController.dispose();

      for (final controller in subHoursControllers) {
        controller.dispose();
      }
    });
  }
}
