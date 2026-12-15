part of '../tabela_projetos_widget.dart';

/// Preserves the existing table behavior and callbacks.
extension _ProjectTableCells on _TabelaProjetosWidgetState {
  Future<void> _openProjectEdesk(ProjectModel project) async {
    if (_openingEdeskProject != null) return;
    _updateTableState(() => _openingEdeskProject = project.id);
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(const SnackBar(content: Text('Localizando a solicitação no E-Desk…')));
    try {
      await (widget.onOpenEdeskRequest ?? EdeskRequestOpener().open)(project.id);
      if (!mounted) return;
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(const SnackBar(content: Text('Solicitação aberta no E-Desk.')));
    } catch (error) {
      if (!mounted) return;
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(SnackBar(content: Text(
          error is StateError ? error.message.toString() : 'Não foi possível abrir o E-Desk. Confira a integração local.')));
    } finally {
      if (mounted) _updateTableState(() => _openingEdeskProject = null);
    }
  }

  Color _getStageColor(String status) {
    switch (status) {
      case 'INI_PRO':
        return CoresDashboard.statusInicial;

      case 'TRAB':
        return CoresDashboard.statusTrabalhando;

      case 'EA':
        return CoresDashboard.statusAndamento;

      case 'TRAB_FIM':
        return CoresDashboard.statusFinalizado;

      default:
        return CoresApp.textoSecundario;
    }
  }

  bool _projectHasDeadlineAlert(ProjectModel project) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    if (project.subTasks != null && project.subTasks!.isNotEmpty) {
      return project.subTasks!.any((task) {
        if (task.status == 'TRAB_FIM') return false;

        final planEnd = task.planEnd ?? task.startDate;
        final normalizedEnd =
            DateTime(planEnd.year, planEnd.month, planEnd.day);
        final differenceDays = normalizedEnd.difference(today).inDays;

        return differenceDays <= 5;
      });
    }

    if (project.status == 'TRAB_FIM') return false;

    final planEnd = project.startDate;
    final normalizedEnd = DateTime(planEnd.year, planEnd.month, planEnd.day);
    final differenceDays = normalizedEnd.difference(today).inDays;

    return differenceDays <= 5;
  }

  bool _projectIsOverdue(ProjectModel project) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    if (project.subTasks != null && project.subTasks!.isNotEmpty) {
      return project.subTasks!.any((task) {
        if (task.status == 'TRAB_FIM') return false;

        final planEnd = task.planEnd ?? task.startDate;
        final normalizedEnd =
            DateTime(planEnd.year, planEnd.month, planEnd.day);

        return normalizedEnd.isBefore(today);
      });
    }

    if (project.status == 'TRAB_FIM') return false;

    final planEnd = project.startDate;
    final normalizedEnd = DateTime(planEnd.year, planEnd.month, planEnd.day);

    return normalizedEnd.isBefore(today);
  }

  bool _taskIsOverdue(TaskModel task) {
    if (task.status == 'TRAB_FIM') return false;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final planEnd = task.planEnd ?? task.startDate;
    final normalizedEnd = DateTime(planEnd.year, planEnd.month, planEnd.day);

    return normalizedEnd.isBefore(today);
  }

  Widget _buildDeadlineDateText(
    String text, {
    required bool overdue,
    Color? normalColor,
    FontWeight? fontWeight,
  }) {
    if (!overdue) {
      return _buildCellText(
        text,
        color: normalColor ?? CoresApp.textoSecundario,
        fontWeight: fontWeight ?? FontWeight.normal,
      );
    }

    // Keep overdue dates highlighted without scheduling continuous frames.
    const backgroundOpacity = 0.24;
    const borderOpacity = 0.70;
    final textColor = CoresApp.erro;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 7,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: CoresApp.erro.withValues(alpha: backgroundOpacity),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
          color: CoresApp.erro.withValues(alpha: borderOpacity),
          width: 1.2,
        ),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: textColor,
          fontSize: TamanhosApp.tabelaFonte,
          fontWeight: FontWeight.bold,
          decoration: TextDecoration.none,
        ),
      ),
    );
  }

  int _parseHoursToMinutes(String rawValue) {
    final cleanVal = rawValue.replaceAll(RegExp(r'[^0-9:]'), '');

    int hours = 0;
    int minutes = 0;

    if (cleanVal.contains(':')) {
      final parts = cleanVal.split(':');

      if (parts.length >= 2) {
        hours = int.tryParse(parts[0]) ?? 0;
        minutes = int.tryParse(parts[1]) ?? 0;
      }
    } else {
      if (cleanVal.length >= 3) {
        final splitIndex = cleanVal.length - 2;

        hours = int.tryParse(cleanVal.substring(0, splitIndex)) ?? 0;

        minutes = int.tryParse(cleanVal.substring(splitIndex)) ?? 0;
      } else {
        hours = int.tryParse(cleanVal) ?? 0;
      }
    }

    return (hours * 60) + minutes;
  }

  String _formatMinutesToHHMM(int totalMinutes) {
    final h = totalMinutes ~/ 60;
    final m = totalMinutes % 60;

    return '${h.toString().padLeft(2, '0')}:'
        '${m.toString().padLeft(2, '0')}';
  }

  String _calculateTotalEstimatedHours(
    List<TextEditingController> controllers,
  ) {
    int totalMinutes = 0;

    for (final controller in controllers) {
      totalMinutes += _parseHoursToMinutes(controller.text);
    }

    return _formatMinutesToHHMM(totalMinutes);
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year.toString().padLeft(4, '0')}';
  }

  Widget _buildTableHeader(String text) {
    return Text(
      text,
      style: TextStyle(
        color: CoresApp.textoSecundario,
        fontSize: TamanhosApp.tabelaFonteCabecalho,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.2,
      ),
    );
  }

  Widget _buildCellText(
    String text, {
    Color? color,
    FontWeight fontWeight = FontWeight.normal,
    double? fontSize,
    TextDecoration? decoration,
    Color? decorationColor,
  }) {
    return Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: color ?? CoresApp.textoSecundario,
        fontSize: fontSize ?? TamanhosApp.tabelaFonte,
        fontWeight: fontWeight,
        decoration: decoration,
        decorationColor: decorationColor,
        decorationThickness: 2.0,
      ),
    );
  }

  Widget _buildProjectIdBadge(
    ProjectModel project,
    bool hasSubtasks,
    bool isExpanded,
    bool emAlerta,
  ) {
    final hasUsefulInfo = (project.observacao ?? '').trim().isNotEmpty;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Abrir no E-Desk',
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 22, minHeight: 28),
          visualDensity: VisualDensity.compact,
          onPressed: _openingEdeskProject != null ? null : () => _openProjectEdesk(project),
          icon: SizedBox(
            width: 18,
            height: 18,
            child: CustomPaint(
              painter: _ProjectEdeskIconPainter(
                  emAlerta ? CoresApp.destaqueAmarelo : CoresApp.destaque),
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 9,
            vertical: 5,
          ),
          decoration: BoxDecoration(
            color: CoresApp.destaque.withValues(alpha: 0.09),
            borderRadius: BorderRadius.circular(
              TamanhosApp.raioBadge,
            ),
            border: Border.all(
              color: CoresApp.destaque.withValues(alpha: 0.35),
              width: emAlerta ? 1.5 : TamanhosApp.espessuraBorda,
            ),
          ),
          child: Text(
            project.id,
            style: TextStyle(
              color:
                  emAlerta ? CoresApp.destaqueAmarelo : CoresApp.textoPrincipal,
              fontSize: TamanhosApp.tabelaFonte,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 4),
        IconButton(
          tooltip: hasUsefulInfo
              ? 'Informações úteis cadastradas'
              : 'Adicionar informações úteis',
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(
            minWidth: 28,
            minHeight: 28,
          ),
          icon: Icon(
            Icons.more_horiz_rounded,
            color: hasUsefulInfo
                ? AppPalette.readableText(CoresApp.destaqueAmarelo)
                : CoresApp.textoSecundario,
            size: 20,
          ),
          onPressed: () => _openProjectInfoDialog(project),
        ),
      ],
    );
  }

  Widget _buildStatusBadge({
    required String status,
    required ValueChanged<String?> onChanged,
  }) {
    final color = _getStageColor(status);

    final currentValue = widget.statusList.contains(status)
        ? status
        : widget.statusList.isNotEmpty
            ? widget.statusList.first
            : null;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 7,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(
          TamanhosApp.raioBadge,
        ),
        border: Border.all(
          color: color.withValues(alpha: 0.55),
          width: TamanhosApp.espessuraBorda,
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: currentValue,
          isDense: true,
          dropdownColor: CoresApp.superficie,
          icon: Icon(
            Icons.keyboard_arrow_down_rounded,
            color: color,
            size: TamanhosApp.iconeStatus,
          ),
          style: TextStyle(
            color: color,
            fontSize: TamanhosApp.tabelaFonteStatus,
            fontWeight: FontWeight.bold,
          ),
          onChanged: onChanged,
          items: widget.statusList.map((String value) {
            return DropdownMenuItem<String>(
              value: value,
              child: Text(
                value,
                style: TextStyle(
                  color: CoresApp.textoPrincipal,
                  fontSize: TamanhosApp.tabelaFonteStatus,
                  fontWeight: FontWeight.w600,
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  InputDecoration _dialogInputDecoration({
    required String label,
    IconData? icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(
        color: CoresApp.textoSecundario,
        fontSize: TamanhosApp.tabelaFonteSecundaria,
      ),
      prefixIcon: icon != null
          ? Icon(
              icon,
              color: CoresApp.destaque,
              size: TamanhosApp.iconeTabela,
            )
          : null,
      suffixIcon: suffix,
      filled: true,
      fillColor: CoresTelas.campoFormulario,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 12,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(
          TamanhosApp.raioBotao,
        ),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(
          TamanhosApp.raioBotao,
        ),
        borderSide: BorderSide(
          color: CoresApp.bordaSuave,
          width: TamanhosApp.espessuraBorda,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(
          TamanhosApp.raioBotao,
        ),
        borderSide: BorderSide(
          color: CoresApp.destaque,
          width: TamanhosApp.espessuraBorda,
        ),
      ),
    );
  }
}
