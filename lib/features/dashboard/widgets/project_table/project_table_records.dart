part of '../tabela_projetos_widget.dart';

/// Preserves the existing table behavior and callbacks.
extension _ProjectTableRecords on _TabelaProjetosWidgetState {
  DataRow _buildActiveRecordRow({
    required ProjectModel project,
    required TaskModel task,
    required String id,
    required String id2,
    required String client,
    required String serviceType,
    required String todayFormatted,
    required String startTimeFormatted,
    required String durationFormatted,
    required String targetId,
    required String title,
  }) {
    final activeColor = CoresDashboard.tabelaLinhaExecucao;

    return DataRow(
      color: WidgetStateProperty.all(activeColor),
      cells: [
        DataCell(
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 7,
              vertical: 4,
            ),
            decoration: BoxDecoration(
              color: CoresApp.destaque.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(5),
              border: Border.all(
                color: CoresApp.destaque.withValues(alpha: 0.65),
              ),
            ),
            child: Text(
              id,
              style: TextStyle(
                color: CoresApp.destaque,
                fontSize: TamanhosApp.tabelaFonteSecundaria,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        DataCell(
          Text(
            id2,
            style: TextStyle(
              color: CoresApp.destaque,
              fontSize: TamanhosApp.tabelaFonteSecundaria,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        DataCell(
          _buildCellText(
            client,
            color: CoresApp.textoPrincipal,
          ),
        ),
        DataCell(
          _buildCellText(
            serviceType,
            color: CoresApp.textoPrincipal,
          ),
        ),
        const DataCell(
          SizedBox.shrink(),
        ),
        DataCell(
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 9,
              vertical: 4,
            ),
            decoration: BoxDecoration(
              color: CoresApp.destaque,
              borderRadius: BorderRadius.circular(5),
            ),
            child: Text(
              'EA',
              style: TextStyle(
                color: AppPalette.onPrimary,
                fontSize: 11,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
        DataCell(
          Tooltip(
            message: 'Início: $startTimeFormatted | Tempo: $durationFormatted',
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 9,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                color: CoresApp.aviso,
                borderRadius: BorderRadius.circular(5),
              ),
              child: Text(
                'EM EXECUÇÃO  $startTimeFormatted | $durationFormatted',
                style: TextStyle(
                  color: AppPalette.onPrimary,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '-',
                style: TextStyle(
                  color: CoresApp.textoFraco,
                ),
              ),
              const SizedBox(width: 6),
              if (widget.timerState == TimerState.running) ...[
                _buildActionIconButton(
                  icon: Icons.pause_circle_filled_rounded,
                  color: CoresApp.destaqueAmarelo,
                  tooltip: 'Pausar',
                  onPressed: widget.onPauseTimer,
                ),
                _buildActionIconButton(
                  icon: Icons.stop_circle_rounded,
                  color: CoresApp.erro,
                  tooltip: 'Stop',
                  onPressed: widget.onStopTimer,
                ),
              ] else if (widget.timerState == TimerState.paused) ...[
                _buildActionIconButton(
                  icon: Icons.play_circle_fill_rounded,
                  color: CoresDashboard.statusTrabalhando,
                  tooltip: 'Retomar',
                  onPressed: () => widget.onStartTimer(
                    targetId,
                  ),
                ),
                _buildActionIconButton(
                  icon: Icons.stop_circle_rounded,
                  color: CoresApp.erro,
                  tooltip: 'Stop',
                  onPressed: widget.onStopTimer,
                ),
              ],
              _buildActionIconButton(
                icon: Icons.more_time_rounded,
                color: CoresApp.destaque,
                tooltip: 'Adicionar Horas Manualmente',
                onPressed: () => widget.onManualTime(
                  title,
                ),
              ),
              if (widget.onDiscardTimer != null)
                _buildActionIconButton(
                  icon: Icons.delete_outline_rounded,
                  color: CoresApp.erro,
                  tooltip: 'Descartar Execução Atual',
                  onPressed: () => widget.onDiscardTimer?.call(),
                ),
              const SizedBox(width: 2),
              IconButton(
                icon: Icon(
                  Icons.task_alt_rounded,
                  color: CoresApp.destaque,
                  size: TamanhosApp.iconeAcao,
                ),
                tooltip: 'Marcar Etapa como Realizada',
                onPressed: () async {
                  task.status = 'TRAB';

                  try {
                    await widget.firebaseService.salvarProjeto(project);

                    widget.onMarkTaskCompleted(
                      task,
                    );

                    if (mounted && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Etapa ${task.subId} marcada como realizada e salva!',
                          ),
                          backgroundColor: CoresApp.sucesso,
                        ),
                      );
                    }
                  } catch (e) {
                    if (mounted && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Erro ao salvar no Firebase: $e',
                          ),
                          backgroundColor: CoresApp.erro,
                        ),
                      );
                    }
                  }
                },
              ),
              IconButton(
                icon: Icon(
                  Icons.playlist_add_check_rounded,
                  color: CoresDashboard.statusTrabalhando,
                  size: 21,
                ),
                tooltip: 'Adicionar e Salvar Tempo',
                onPressed: widget.onStopTimer,
              ),
            ],
          ),
        ),
        DataCell(
          Text(
            '-',
            style: TextStyle(
              color: CoresApp.textoFraco,
            ),
          ),
        ),
        DataCell(
          _buildCellText(
            '-',
            color: CoresApp.textoSecundario,
          ),
        ),
      ],
    );
  }

  DataRow _buildSavedRecordRow({
    required ProjectModel project,
    required String id,
    required String id2,
    required String client,
    required String serviceType,
    required TimeLog log,
    required String estimatedHours,
    required String hourType,
    required String targetId,
  }) {
    final dateFormatted = _formatDate(log.date);
    final bool showCadastrarHere = !log.isRegistered;

    return DataRow(
      color: WidgetStateProperty.all(
        CoresDashboard.tabelaLinhaRegistrada,
      ),
      cells: [
        DataCell(
          _buildCellText(
            id,
            color: CoresApp.textoSecundario,
          ),
        ),
        DataCell(
          _buildCellText(
            id2,
            color: CoresApp.textoSecundario,
          ),
        ),
        DataCell(
          _buildCellText(
            client,
            color: CoresApp.textoSecundario,
          ),
        ),
        DataCell(
          _buildCellText(
            serviceType,
            color: CoresApp.textoSecundario,
          ),
        ),
        DataCell(
          SizedBox(
            width: 150,
            height: 30,
            child: TextField(
              controller: _getLogCommentController(
                log,
              ),
              style: TextStyle(
                color: CoresApp.textoPrincipal,
                fontSize: TamanhosApp.tabelaFonte,
              ),
              decoration: InputDecoration(
                hintText: 'Comentário (opcional)...',
                hintStyle: TextStyle(
                  color: CoresApp.textoSecundario.withValues(alpha: 0.5),
                  fontSize: 11,
                ),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 6,
                ),
                filled: true,
                fillColor: CoresTelas.campoFormulario.withValues(alpha: 0.5),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                  borderSide: BorderSide(
                    color: CoresApp.bordaSuave,
                    width: TamanhosApp.espessuraBorda,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                  borderSide: BorderSide(
                    color: CoresApp.bordaSuave,
                    width: TamanhosApp.espessuraBorda,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                  borderSide: BorderSide(
                    color: CoresApp.destaque,
                    width: TamanhosApp.espessuraBorda,
                  ),
                ),
              ),
              onSubmitted: (value) async {
                log.description = value.trim();

                try {
                  await widget.firebaseService.salvarProjeto(project);

                  widget.onEditLog(log);

                  if (!mounted || !context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text(
                        'Comentário do registro salvo com sucesso!',
                      ),
                      backgroundColor: CoresApp.sucesso,
                      duration: const Duration(
                        seconds: 1,
                      ),
                    ),
                  );
                } catch (e) {
                  if (!mounted || !context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Erro ao salvar comentário: $e',
                      ),
                      backgroundColor: CoresApp.erro,
                    ),
                  );
                }
              },
            ),
          ),
        ),
        DataCell(
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 8,
              vertical: 3,
            ),
            decoration: BoxDecoration(
              color: CoresApp.sucesso.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(5),
              border: Border.all(
                color: CoresApp.sucesso.withValues(alpha: 0.7),
              ),
            ),
            child: Text(
              'TRAB',
              style: TextStyle(
                color: CoresDashboard.statusTrabalhando,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        DataCell(
          // CORREÇÃO APLICADA: Uso de Flexible/Overflow gerencimento na célula de data/hora + botão
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  '$dateFormatted (${log.startTime} - ${log.endTime} | ${log.durationFormatted})',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: CoresDashboard.statusTrabalhando,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (showCadastrarHere) ...[
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: CoresApp.primaria,
                    foregroundColor: AppPalette.foregroundOn(CoresApp.primaria),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    minimumSize: const Size(0, 28),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        TamanhosApp.raioBotao,
                      ),
                    ),
                  ),
                  icon: const Icon(
                    Icons.cloud_upload_outlined,
                    size: 14,
                  ),
                  label: const Text(
                    'Cadastrar',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  onPressed: () => _handleRegisterLog(
                    log,
                  ),
                ),
              ],
            ],
          ),
        ),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildCellText(
                estimatedHours,
                color: CoresApp.textoSecundario,
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.check_circle_rounded,
                color: CoresApp.sucesso,
                size: 19,
              ),
              const SizedBox(width: 5),
              IconButton(
                icon: Icon(
                  Icons.edit_rounded,
                  color: CoresApp.destaqueAmarelo,
                  size: 18,
                ),
                tooltip: 'Editar Horário',
                onPressed: () => widget.onEditLog(
                  log,
                ),
              ),
              IconButton(
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: CoresApp.erro,
                  size: 18,
                ),
                tooltip: 'Excluir Apontamento',
                onPressed: () {
                  _updateTableState(() {
                    _localTimeLogs.remove(log);
                  });

                  widget.onDeleteLog(log);
                },
              ),
            ],
          ),
        ),
        DataCell(
          _buildCellText(
            '-',
            color: CoresApp.textoSecundario,
          ),
        ),
        DataCell(
          _buildCellText(
            hourType,
            color: CoresApp.textoSecundario,
          ),
        ),
      ],
    );
  }
}
