part of '../completed_projects_screen.dart';

// Mantém a apresentação das células e dos indicadores de status nos temas existentes.
extension _CompletedProjectCells on _CompletedProjectsScreenState {
  Color _getStatusColor(String status) {
    switch (status) {
      case 'TRAB_FIM':
        return CoresDashboard.statusFinalizado;

      case 'TRAB':
        return CoresDashboard.statusTrabalhando;

      case 'EA':
        return CoresDashboard.statusAndamento;

      case 'INI_PRO':
        return CoresDashboard.statusInicial;

      default:
        return CoresApp.textoSecundario;
    }
  }

  BoxDecoration _cardDecoration({
    Color? borderColor,
    Color? backgroundColor,
    double radius = 14,
  }) {
    final border = Border.all(color: borderColor ?? AppVisuals.edge);
    if (backgroundColor != null)
      return BoxDecoration(
          color: backgroundColor,
          border: border,
          borderRadius: BorderRadius.circular(radius));
    return AppVisuals.panel(radius: radius).copyWith(border: border);
  }

  Widget _buildTableHeader(String text) {
    return Text(
      text.toUpperCase(),
      style: TextStyle(
        color: CoresApp.textoSecundario,
        fontSize: 13,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.4,
      ),
    );
  }

  Widget _buildCellText(
    String text, {
    Color? color,
    FontWeight fontWeight = FontWeight.normal,
    double? fontSize,
  }) {
    return Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: color ?? CoresApp.textoSecundario,
        fontSize: fontSize ?? 13,
        fontWeight: fontWeight,
      ),
    );
  }

  Widget _buildProjectIdBadge({
    required String id,
    required bool hasSubtasks,
    required bool isExpanded,
    required VoidCallback? onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(
        TamanhosApp.raioBotao,
      ),
      onTap: hasSubtasks ? onTap : null,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 21,
            child: hasSubtasks
                ? AnimatedRotation(
                    turns: isExpanded ? 0.25 : 0,
                    duration: const Duration(milliseconds: 180),
                    child: Icon(
                      Icons.chevron_right_rounded,
                      color: CoresApp.destaque,
                      size: 18,
                    ),
                  )
                : null,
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
                color: CoresApp.destaque.withValues(alpha: 0.32),
                width: TamanhosApp.espessuraBorda,
              ),
            ),
            child: Text(
              id,
              style: TextStyle(
                color: CoresApp.destaque,
                fontSize: TamanhosApp.tabelaFonte,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompletedStatusBadge() {
    final color = CoresDashboard.statusFinalizado;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(
          TamanhosApp.raioBadge,
        ),
        border: Border.all(
          color: color.withValues(alpha: 0.45),
          width: TamanhosApp.espessuraBorda,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.check_circle_rounded,
            color: color,
            size: 14,
          ),
          const SizedBox(width: 5),
          Text(
            'TRAB_FIM',
            style: TextStyle(
              color: color,
              fontSize: TamanhosApp.tabelaFonteStatus,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskStatusBadge(String status) {
    final color = _getStatusColor(status);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: color.withValues(alpha: 0.45),
          width: TamanhosApp.espessuraBorda,
        ),
      ),
      child: Text(
        status.isEmpty ? '-' : status,
        style: TextStyle(
          color: color,
          fontSize: TamanhosApp.tabelaFonteStatus,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
