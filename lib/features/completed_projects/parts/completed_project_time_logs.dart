part of '../completed_projects_screen.dart';

// Exibe os apontamentos, suas durações e a situação de registro.
extension _CompletedProjectTimeLogs on _CompletedProjectsScreenState {
  Widget _buildRegisteredBadge(bool registered) {
    final color = registered ? CoresApp.sucesso : CoresApp.textoSecundario;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 7,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(
          color: color.withValues(alpha: 0.20),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            registered ? Icons.check_circle_rounded : Icons.schedule_rounded,
            color: color,
            size: 13,
          ),
          const SizedBox(width: 4),
          Text(
            registered ? 'REGISTRADO' : 'PENDENTE',
            style: TextStyle(
              color: color,
              fontSize: 7.5,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.25,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeLogCard(TimeLog log) {
    final int minutes = _getLogMinutes(log);

    final String duration = log.durationFormatted.trim().isNotEmpty
        ? log.durationFormatted.trim()
        : _minutesToTime(minutes);

    final String date = _formatDate(log.date);

    final String startTime =
        log.startTime.trim().isEmpty ? '--:--' : log.startTime.trim();

    final String endTime =
        log.endTime.trim().isEmpty ? '--:--' : log.endTime.trim();

    final String typeHs = log.typeHs?.trim().isNotEmpty == true
        ? log.typeHs!.trim()
        : 'Não informado';

    final String taskName = log.taskName?.trim().isNotEmpty == true
        ? log.taskName!.trim()
        : 'Tarefa não informada';

    final String description = log.description?.trim().isNotEmpty == true
        ? log.description!.trim()
        : '';

    return Container(
      margin: const EdgeInsets.only(
        bottom: 8,
      ),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: CoresApp.textoPrincipal.withValues(alpha: 0.025),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: CoresDashboard.tabelaBorda,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: CoresApp.destaque.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(9),
              border: Border.all(
                color: CoresApp.destaque.withValues(alpha: 0.14),
              ),
            ),
            child: Icon(
              Icons.access_time_rounded,
              color: CoresApp.destaque,
              size: 19,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        taskName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: CoresApp.textoPrincipal,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _buildRegisteredBadge(
                      log.isRegistered,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 12,
                  runSpacing: 5,
                  children: [
                    _buildTimeLogSmallInfo(
                      icon: Icons.calendar_today_rounded,
                      text: date,
                    ),
                    _buildTimeLogSmallInfo(
                      icon: Icons.play_arrow_rounded,
                      text: startTime,
                    ),
                    _buildTimeLogSmallInfo(
                      icon: Icons.stop_rounded,
                      text: endTime,
                    ),
                    _buildTimeLogSmallInfo(
                      icon: Icons.timer_rounded,
                      text: duration,
                      highlight: true,
                    ),
                    _buildTimeLogSmallInfo(
                      icon: Icons.category_outlined,
                      text: typeHs,
                    ),
                  ],
                ),
                if (description.isNotEmpty) ...[
                  const SizedBox(height: 7),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: CoresApp.textoPrincipal.withValues(alpha: 0.025),
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.notes_rounded,
                          color: CoresApp.textoSecundario,
                          size: 14,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            description,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: CoresApp.textoSecundario,
                              fontSize: 9,
                              height: 1.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeLogSmallInfo({
    required IconData icon,
    required String text,
    bool highlight = false,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          color: highlight ? CoresApp.destaque : CoresApp.textoSecundario,
          size: 12,
        ),
        const SizedBox(width: 4),
        Text(
          text,
          style: TextStyle(
            color: highlight ? CoresApp.destaque : CoresApp.textoSecundario,
            fontSize: 8.5,
            fontWeight: highlight ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
