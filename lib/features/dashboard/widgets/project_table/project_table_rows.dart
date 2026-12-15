part of '../tabela_projetos_widget.dart';

/// Preserves the existing table behavior and callbacks.
extension _ProjectTableRows on _TabelaProjetosWidgetState {
  List<DataRow> _generateRows(
    List<ProjectModel> projects,
  ) {
    final List<DataRow> rows = [];

    final now = DateTime.now();

    final todayFormatted = '${now.day.toString().padLeft(2, '0')}/'
        '${now.month.toString().padLeft(2, '0')}/'
        '${now.year.toString().substring(2)}';

    final listaAlertasNormalizada = widget.idsEmAlerta
        .map(
          (id) => id.toString().trim(),
        )
        .toList();

    var projectStripeIndex = 0;
    for (final project in projects) {
      // Count projects only: expanding their works never shifts other stripes.
      final stripeIndex = projectStripeIndex++;
      final hours = ProjectHoursSummary.calculate(project, widget.timeLogs);
      final isExpanded = widget.expandedProjectIds.contains(project.id);
      final isRowSelected = widget.selectedTargetId == project.id;

      final bool emAlerta =
          listaAlertasNormalizada.contains(project.id.toString().trim()) ||
              _projectHasDeadlineAlert(project);
      final bool dataVencida = _projectIsOverdue(project);

      final hasSubtasks = project.subTasks?.isNotEmpty ?? false;
      final startFormatted = _formatDate(project.startDate);

      final endFormatted = hasSubtasks && project.subTasks!.isNotEmpty
          ? project.subTasks!
                      .where(
                        (task) => task.planEnd != null,
                      )
                      .map(
                        (task) => task.planEnd!,
                      )
                      .fold<DateTime?>(
                    null,
                    (latest, date) {
                      if (latest == null || date.isAfter(latest)) {
                        return date;
                      }

                      return latest;
                    },
                  ) !=
                  null
              ? _formatDate(
                  project.subTasks!
                      .where(
                        (task) => task.planEnd != null,
                      )
                      .map(
                        (task) => task.planEnd!,
                      )
                      .reduce(
                        (a, b) => a.isAfter(b) ? a : b,
                      ),
                )
              : startFormatted
          : startFormatted;

      rows.add(
        DataRow(
          selected: isRowSelected,
          onSelectChanged: (_) {
            widget.onSelectTarget(project.id);
            if (hasSubtasks) widget.onToggleExpand(project.id);
          },
          color: WidgetStateProperty.resolveWith<Color?>(
            (states) {
              if (isRowSelected) {
                return CoresDashboard.tabelaLinhaSelecionada;
              }
              if (states.contains(WidgetState.hovered)) {
                return CoresDashboard.tabelaHover1;
              }

              if (isExpanded) {
                return CoresDashboard.tabelaLinhaExpandida;
              }

              if (AppPalette.isArcticRuby) {
                return stripeIndex.isEven
                    ? ArcticRubyColors.surface
                    : ArcticRubyColors.alternateProjectRow;
              }
              return null;
            },
          ),
          cells: [
            DataCell(
              KeyedSubtree(
                key: isRowSelected ? widget.selectedWorkKey : null,
                child: _buildProjectIdBadge(
                  project,
                  hasSubtasks,
                  isExpanded,
                  emAlerta,
                ),
              ),
            ),
            DataCell(
              _buildCellText(
                project.id2.trim().isEmpty || project.id2.trim() == '0'
                    ? '—'
                    : project.id2,
                color: CoresApp.textoSecundario,
              ),
            ),
            DataCell(
              _buildCellText(
                project.client,
                color: emAlerta
                    ? CoresApp.destaqueAmarelo
                    : CoresApp.textoPrincipal,
                fontWeight: FontWeight.w700,
              ),
            ),
            DataCell(
              _buildCellText(
                project.serviceType,
                color:
                    emAlerta ? AppPalette.secondary : CoresApp.textoSecundario,
              ),
            ),
            DataCell(
              _buildProjectActionControls(
                project: project,
                onDelete: () => widget.onDeleteProject(project),
                onAddSubTask: () => widget.onAddSubTask(project),
              ),
            ),
            DataCell(
              _buildStatusBadge(
                status: project.status,
                onChanged: (newStatus) async {
                  if (newStatus != null) {
                    try {
                      await widget.onProjectStatusChanged(
                        project,
                        newStatus,
                      );
                    } catch (e) {
                      if (!mounted || !context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Erro ao atualizar status: $e',
                          ),
                          backgroundColor: CoresApp.erro,
                        ),
                      );
                    }
                  }
                },
              ),
            ),
            DataCell(
              _buildDeadlineDateText(
                '$startFormatted - $endFormatted',
                overdue: dataVencida,
                normalColor: emAlerta
                    ? CoresApp.destaqueAmarelo
                    : CoresApp.textoSecundario,
                fontWeight: emAlerta ? FontWeight.bold : FontWeight.normal,
              ),
            ),
            DataCell(
              _buildCellText(
                project.estimatedHours,
                color: emAlerta
                    ? CoresApp.destaqueAmarelo
                    : CoresApp.textoSecundario,
              ),
            ),
            DataCell(_remainingHours(
                (WorkDuration.parse(project.estimatedHours) ?? 0) -
                    hours.totalMinutes)),
            DataCell(
              _buildCellText(
                project.leader,
                color:
                    emAlerta ? AppPalette.secondary : CoresApp.textoSecundario,
              ),
            ),
            DataCell(
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildCellText(
                    project.hourType,
                    color: emAlerta
                        ? AppPalette.secondary
                        : CoresApp.textoSecundario,
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.all(5),
                    constraints: const BoxConstraints(
                      minWidth: 30,
                      minHeight: 30,
                    ),
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      color: CoresApp.erro,
                      size: TamanhosApp.iconeAcao,
                    ),
                    tooltip: 'Excluir Trabalho',
                    onPressed: () => widget.onDeleteProject(project),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

      if (isExpanded && project.subTasks != null) {
        for (final sub in project.subTasks!) {
          final subTargetId = '${project.id}_${sub.subId}';
          final isSubTargetActive = widget.activeTimerTargetId == subTargetId;
          final isSubRowSelected = widget.selectedTargetId == subTargetId;

          final subStartFormatted = _formatDate(sub.startDate);
          final subEndFormatted = sub.planEnd != null
              ? _formatDate(sub.planEnd!)
              : subStartFormatted;
          final bool subDataVencida = _taskIsOverdue(sub);

          rows.add(
            DataRow(
              selected: isSubRowSelected || isSubTargetActive,
              onSelectChanged: (_) {
                widget.onSelectTarget(subTargetId);
                _toggleWorkHistory(project.id, subTargetId);
              },
              color: WidgetStateProperty.resolveWith<Color?>(
                (states) {
                  if (isSubTargetActive) {
                    return CoresDashboard.tabelaLinhaExecucao;
                  }

                  if (isSubRowSelected) {
                    return CoresDashboard.tabelaLinhaSelecionada;
                  }

                  return CoresDashboard.tabelaLinhaEtapa;
                },
              ),
              cells: [
                DataCell(
                  SizedBox(
                      key: isSubRowSelected ? widget.selectedWorkKey : null,
                      width: 24),
                ),
                DataCell(
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: CoresApp.textoPrincipal.withValues(alpha: 0.035),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      sub.subId,
                      style: TextStyle(
                        color: CoresApp.textoSecundario,
                        fontSize: TamanhosApp.tabelaFonteSecundaria,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                DataCell(
                  Padding(
                    padding: const EdgeInsets.only(
                      left: 12,
                    ),
                    child: _buildCellText(
                      project.client,
                      color: CoresApp.textoSecundario.withValues(alpha: 0.65),
                    ),
                  ),
                ),
                DataCell(
                  _buildCellText(
                    project.serviceType,
                    color: CoresApp.textoSecundario.withValues(alpha: 0.65),
                  ),
                ),
                DataCell(
                  SizedBox(
                    width: 210,
                    child: Row(
                      children: [
                        Expanded(
                          child: Tooltip(
                            message:
                                '${sub.stage} · Clique para abrir ou fechar os apontamentos',
                            child: _buildCellText(
                              sub.stage,
                              color: _getStageColor(sub.status),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _buildSubTaskActionControls(
                          project: project,
                          task: sub,
                          targetId: subTargetId,
                          title: 'Etapa ${sub.subId} - ${sub.stage}',
                        ),
                      ],
                    ),
                  ),
                ),
                DataCell(
                  _buildStatusBadge(
                    status: sub.status,
                    onChanged: (newStatus) async {
                      if (newStatus != null) {
                        sub.status = newStatus;

                        try {
                          await widget.firebaseService.salvarProjeto(project);

                          widget.onSubTaskStatusChanged(
                            sub,
                            newStatus,
                          );
                        } catch (e) {
                          if (!mounted || !context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Erro ao atualizar status da etapa: $e',
                              ),
                              backgroundColor: CoresApp.erro,
                            ),
                          );
                        }
                      }
                    },
                  ),
                ),
                DataCell(
                  _buildDeadlineDateText(
                    '$subStartFormatted - $subEndFormatted',
                    overdue: subDataVencida,
                    normalColor: CoresApp.textoSecundario,
                  ),
                ),
                DataCell(
                  _buildCellText(
                    sub.estimatedHours,
                    color: CoresApp.textoSecundario,
                  ),
                ),
                DataCell(_remainingHours(
                    (WorkDuration.parse(sub.estimatedHours) ?? 0) -
                        hours.minutesForTask(sub.subId))),
                DataCell(
                  _buildCellText(
                    project.leader,
                    color: CoresApp.textoSecundario,
                  ),
                ),
                DataCell(
                  _buildCellText(
                    sub.hourType,
                    color: CoresApp.textoSecundario,
                  ),
                ),
              ],
            ),
          );

          if (isSubTargetActive) {
            final startTimeFormatted = widget.activeStartTime != null
                ? '${widget.activeStartTime!.hour.toString().padLeft(2, '0')}:'
                    '${widget.activeStartTime!.minute.toString().padLeft(2, '0')}'
                : '';

            rows.add(
              _buildActiveRecordRow(
                project: project,
                task: sub,
                id: project.id,
                id2: sub.subId,
                client: project.client,
                serviceType: project.serviceType,
                todayFormatted: todayFormatted,
                startTimeFormatted: startTimeFormatted,
                durationFormatted: widget.formatDuration(
                  widget.secondsElapsed,
                ),
                targetId: subTargetId,
                title: 'Etapa ${sub.subId} - ${sub.stage}',
              ),
            );
          }

          final completedLogsSub = _localTimeLogs
              .where(
                (l) => l.targetId == subTargetId,
              )
              .toList();

          for (final log in completedLogsSub) {
            if (log.isRegistered) continue;

            rows.add(
              _buildSavedRecordRow(
                project: project,
                id: project.id,
                id2: sub.subId,
                client: project.client,
                serviceType: project.serviceType,
                log: log,
                estimatedHours: sub.estimatedHours,
                hourType: sub.hourType,
                targetId: subTargetId,
              ),
            );
          }
          if (_expandedWorkIds.contains(subTargetId)) {
            if (_loadingWorkIds.contains(subTargetId)) {
              rows.add(_workHistoryMessage('Carregando apontamentos…'));
            } else if (_workHistoryErrors.containsKey(subTargetId)) {
              rows.add(_workHistoryMessage(_workHistoryErrors[subTargetId]!));
            } else {
              final history = _workHistory[subTargetId] ?? const <TimeLog>[];
              if (history.isEmpty) {
                rows.add(_workHistoryMessage(
                    'Nenhum apontamento cadastrado neste trabalho.'));
              }
              for (final log in history) {
                rows.add(_workHistoryRow(log));
              }
            }
          }
        }
      }
    }

    // Record rows have no independent budget; keep their balance cell empty.
    for (final row in rows) {
      if (row.cells.length == 10)
        row.cells.insert(8, const DataCell(SizedBox.shrink()));
    }
    return rows;
  }

  Widget _remainingHours(int minutes) => Tooltip(
      message: minutes < 0 ? 'Horas excedidas' : 'Horas disponíveis',
      child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
              color: (minutes < 0 ? AppPalette.danger : AppPalette.success)
                  .withValues(alpha: .12),
              borderRadius: BorderRadius.circular(7)),
          child: Text(WorkDuration.format(minutes),
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color:
                      minutes < 0 ? AppPalette.danger : AppPalette.success))));
}
