part of '../completed_projects_screen.dart';

// Monta as linhas dos projetos e de suas etapas com os callbacks originais.
extension _CompletedProjectRows on _CompletedProjectsScreenState {
  DataRow _buildProjectRow(
    Map<String, dynamic> project,
  ) {
    final id = _stringValue(
      project,
      'id',
    );

    final id2 = _stringValue(
      project,
      'id2',
      '0',
    );

    final client = _stringValue(
      project,
      'client',
    );

    final serviceType = _stringValue(
      project,
      'serviceType',
    );

    final observation = _stringValue(
      project,
      'observacao',
    );

    final estimatedHours = _stringValue(
      project,
      'estimatedHours',
      '00:00',
    );

    final leader = _stringValue(
      project,
      'leader',
    );

    final hourType = _stringValue(
      project,
      'hourType',
      'Hs Cobradas',
    );

    final startDate = _parseDate(
      project['startDate'],
    );

    final finalizedAt = _parseDate(
      project['finalizedAt'],
    );

    final subTasks = _getSubTasks(project);

    final bool isExpanded = _expandedProjectIds.contains(id);

    final endDates = subTasks
        .map(
          (task) => _parseDate(
            task['planEnd'],
          ),
        )
        .whereType<DateTime>()
        .toList();

    DateTime? endDate;

    if (endDates.isNotEmpty) {
      endDates.sort();
      endDate = endDates.last;
    }

    endDate ??= finalizedAt;

    final String period = '${_formatDate(startDate)} - ${_formatDate(endDate)}';

    return DataRow(
      color: WidgetStateProperty.all(
        CoresDashboard.tabelaLinhaRegistrada,
      ),
      cells: [
        DataCell(
          _buildProjectIdBadge(
            id: id,
            hasSubtasks: subTasks.isNotEmpty,
            isExpanded: isExpanded,
            onTap: () {
              _updateCompletedState(() {
                if (isExpanded) {
                  _expandedProjectIds.remove(id);
                } else {
                  _expandedProjectIds.add(id);
                }
              });
            },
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
            color: CoresApp.textoPrincipal,
            fontWeight: FontWeight.w700,
          ),
        ),
        DataCell(
          _buildCellText(
            serviceType,
            color: CoresApp.textoSecundario,
          ),
        ),
        DataCell(
          _buildCellText(
            observation.isEmpty ? '-' : observation,
            color: CoresApp.textoSecundario,
          ),
        ),
        DataCell(
          _buildCompletedStatusBadge(),
        ),
        DataCell(
          _buildCellText(
            period,
            color: CoresApp.textoSecundario,
          ),
        ),
        DataCell(
          _buildCellText(
            estimatedHours,
            color: CoresApp.destaque,
            fontWeight: FontWeight.w700,
          ),
        ),
        DataCell(
          _buildCellText(
            leader,
            color: CoresApp.textoSecundario,
          ),
        ),
        DataCell(
          _buildCellText(
            hourType,
            color: CoresApp.textoSecundario,
          ),
        ),
        DataCell(
          _buildActionControls(project),
        ),
      ],
    );
  }

  DataRow _buildSubTaskRow({
    required Map<String, dynamic> project,
    required Map<String, dynamic> task,
  }) {
    final subId = _stringValue(
      task,
      'subId',
    );

    final stage = _stringValue(
      task,
      'stage',
    );

    final status = _stringValue(
      task,
      'status',
      'TRAB_FIM',
    );

    final estimatedHours = _stringValue(
      task,
      'estimatedHours',
      '00:00',
    );

    final hourType = _stringValue(
      task,
      'hourType',
      _stringValue(
        project,
        'hourType',
        'Hs Cobradas',
      ),
    );

    final startDate = _parseDate(
      task['startDate'],
    );

    final planEnd = _parseDate(
      task['planEnd'],
    );

    return DataRow(
      color: WidgetStateProperty.all(
        CoresDashboard.tabelaLinhaEtapa,
      ),
      cells: [
        const DataCell(
          SizedBox(width: 24),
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
              subId,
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
              _stringValue(
                project,
                'client',
              ),
              color: CoresApp.textoSecundario.withValues(alpha: 0.65),
            ),
          ),
        ),
        DataCell(
          _buildCellText(
            _stringValue(
              project,
              'serviceType',
            ),
            color: CoresApp.textoSecundario.withValues(alpha: 0.65),
          ),
        ),
        DataCell(
          _buildCellText(
            stage,
            color: CoresApp.textoPrincipal,
            fontWeight: FontWeight.w600,
          ),
        ),
        DataCell(
          _buildTaskStatusBadge(status),
        ),
        DataCell(
          _buildCellText(
            '${_formatDate(startDate)} - ${_formatDate(planEnd)}',
            color: CoresApp.textoSecundario,
          ),
        ),
        DataCell(
          _buildCellText(
            estimatedHours,
            color: CoresApp.textoSecundario,
          ),
        ),
        DataCell(
          _buildCellText(
            hourType,
            color: CoresApp.textoSecundario,
          ),
        ),
        DataCell(
          Icon(
            Icons.check_circle_rounded,
            color: CoresApp.sucesso,
            size: 18,
          ),
        ),
        const DataCell(
          SizedBox.shrink(),
        ),
      ],
    );
  }

  List<DataRow> _generateRows(
    List<Map<String, dynamic>> projects,
  ) {
    final List<DataRow> rows = [];

    for (final project in projects) {
      final id = _stringValue(
        project,
        'id',
      );

      rows.add(
        _buildProjectRow(project),
      );

      if (_expandedProjectIds.contains(id)) {
        final subTasks = _getSubTasks(project);

        for (final task in subTasks) {
          rows.add(
            _buildSubTaskRow(
              project: project,
              task: task,
            ),
          );
        }
      }
    }

    return rows;
  }
}
