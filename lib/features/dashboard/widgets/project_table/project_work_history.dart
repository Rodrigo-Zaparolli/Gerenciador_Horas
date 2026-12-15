part of '../tabela_projetos_widget.dart';

/// Expanding a work only reads its saved hours; no timer, project or log is
/// modified. Pending logs retain their original controls outside this history.
extension _ProjectWorkHistory on _TabelaProjetosWidgetState {
  Future<void> _toggleWorkHistory(String projectId, String targetId) async {
    if (_expandedWorkIds.contains(targetId)) {
      _updateTableState(() => _expandedWorkIds.remove(targetId));
      return;
    }
    _updateTableState(() => _expandedWorkIds.add(targetId));
    if (_loadingWorkIds.contains(targetId)) return;
    _updateTableState(() {
      _loadingWorkIds.add(targetId);
      _workHistoryErrors.remove(targetId);
    });
    try {
      final result = widget.onLoadWorkHistory != null
          ? await widget.onLoadWorkHistory!(projectId, targetId)
          : _localTimeLogs
              .where((l) => l.targetId == targetId && l.isRegistered)
              .toList();
      if (!mounted) return;
      final sorted =
          result.where((l) => l.targetId == targetId && l.isRegistered).toList()
            ..sort((a, b) {
              final date = b.date.compareTo(a.date);
              return date != 0 ? date : b.startTime.compareTo(a.startTime);
            });
      _updateTableState(() => _workHistory[targetId] = sorted);
    } catch (_) {
      if (mounted) {
        _updateTableState(() => _workHistoryErrors[targetId] =
            'Não foi possível carregar. Clique no trabalho para fechar e tente novamente.');
      }
    } finally {
      if (mounted) _updateTableState(() => _loadingWorkIds.remove(targetId));
    }
  }

  DataRow _workHistoryMessage(String message) => DataRow(cells: [
        const DataCell(SizedBox.shrink()),
        const DataCell(SizedBox.shrink()),
        DataCell(Tooltip(
            message: message,
            child: _buildCellText(message, color: CoresApp.textoSecundario))),
        for (var i = 0; i < 7; i++) const DataCell(SizedBox.shrink()),
      ]);

  DataRow _workHistoryRow(TimeLog log) => DataRow(
          key: ValueKey('work-history-${log.targetId}-${log.id}'),
          color: WidgetStateProperty.all(CoresDashboard.tabelaLinhaRegistrada),
          cells: [
            DataCell(
                Icon(Icons.history, size: 16, color: CoresApp.textoSecundario)),
            const DataCell(SizedBox.shrink()),
            DataCell(Tooltip(
                message: log.description?.trim().isNotEmpty == true
                    ? log.description!
                    : 'Sem comentário',
                child: _buildCellText(
                    log.description?.trim().isNotEmpty == true
                        ? log.description!
                        : 'Sem comentário',
                    color: CoresApp.textoPrincipal))),
            DataCell(_buildCellText('Apontamento cadastrado',
                color: CoresApp.textoSecundario)),
            DataCell(_buildCellText('${log.startTime} – ${log.endTime}',
                color: CoresApp.destaque)),
            DataCell(_buildCellText('Salvo', color: CoresApp.sucesso)),
            DataCell(_buildCellText(log.dateFormatted,
                color: CoresApp.textoSecundario)),
            DataCell(_buildCellText(log.durationFormatted,
                color: CoresApp.destaque, fontWeight: FontWeight.w700)),
            const DataCell(SizedBox.shrink()),
            DataCell(_buildCellText(log.typeHs ?? '—',
                color: CoresApp.textoSecundario)),
          ]);
}
