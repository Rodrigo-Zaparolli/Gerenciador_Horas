part of '../dashboard_screen.dart';

/// Existing dashboard behavior; state and lifecycle remain owned by the screen.
extension _DashboardDailyHours on _DashboardScreenState {
  double _getHoursForDate(DateTime targetDate) {
    double totalHours = 0.0;

    for (final log in _timeLogs.where((l) => l.isRegistered)) {
      if (log.date.year == targetDate.year &&
          log.date.month == targetDate.month &&
          log.date.day == targetDate.day) {
        totalHours += WorkDuration.minutes(log) / 60;
      }
    }

    return totalHours;
  }

  Future<void> _abrirHorasDoDia(DateTime data) async {
    final logsDoDia = _timeLogs.where((log) {
      if (!log.isRegistered) {
        return false;
      }

      return log.date.year == data.year &&
          log.date.month == data.month &&
          log.date.day == data.day;
    }).toList();

    logsDoDia.sort((a, b) {
      int minutos(TimeLog log) {
        final partes = log.startTime.split(':');

        if (partes.length != 2) {
          return 0;
        }

        final hora = int.tryParse(partes[0]) ?? 0;
        final minuto = int.tryParse(partes[1]) ?? 0;

        return hora * 60 + minuto;
      }

      return minutos(a).compareTo(minutos(b));
    });

    int totalMinutos = 0;

    for (final log in logsDoDia) {
      totalMinutos += WorkDuration.minutes(log);
    }

    final totalHoras = _formatHours(totalMinutos / 60.0);

    final dataFormatada = '${data.day.toString().padLeft(2, '0')}/'
        '${data.month.toString().padLeft(2, '0')}/'
        '${data.year}';

    await showDialog(
      context: context,
      builder: (dialogContext) {
        AppAppearance.watch(dialogContext);

        return AlertDialog(
          backgroundColor: CoresDashboard.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: CoresApp.borda,
            ),
          ),
          titlePadding: const EdgeInsets.fromLTRB(
            20,
            18,
            20,
            10,
          ),
          contentPadding: const EdgeInsets.fromLTRB(
            20,
            4,
            20,
            12,
          ),
          title: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppPalette.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.access_time_rounded,
                  color: AppPalette.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Horas cadastradas',
                      style: TextStyle(
                        color: CoresApp.textoPrincipal,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      dataFormatada,
                      style: TextStyle(
                        color: CoresApp.textoSecundario,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppPalette.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppPalette.primary.withValues(alpha: 0.25),
                  ),
                ),
                child: Text(
                  totalHoras,
                  style: TextStyle(
                    color: AppPalette.primary,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 650,
            height: 430,
            child: logsDoDia.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: AppPalette.text.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Icon(
                            Icons.access_time_outlined,
                            color: AppPalette.secondary,
                            size: 28,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Nenhum apontamento cadastrado',
                          style: TextStyle(
                            color: CoresApp.textoPrincipal,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Não existem horas registradas para este dia.',
                          style: TextStyle(
                            color: CoresApp.textoSecundario,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  )
                : Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: CoresApp.borda.withValues(alpha: 0.7),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.list_alt_rounded,
                              color: CoresApp.destaque,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${logsDoDia.length} apontamento(s)',
                              style: TextStyle(
                                color: CoresApp.textoPrincipal,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              'Total: $totalHoras',
                              style: TextStyle(
                                color: AppPalette.primary,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Expanded(
                        child: ListView.separated(
                          itemCount: logsDoDia.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final log = logsDoDia[index];

                            final projeto = (log.projectName ?? '').trim();
                            final tarefa = (log.taskName ?? '').trim();
                            final descricao = (log.description ?? '').trim();
                            final tipo = (log.typeHs ?? '').trim();

                            return Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: CoresDashboard.fundoSecundario,
                                borderRadius: BorderRadius.circular(11),
                                border: Border.all(
                                  color: CoresApp.borda.withValues(alpha: 0.7),
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 34,
                                    height: 34,
                                    decoration: BoxDecoration(
                                      color: AppPalette.primary
                                          .withValues(alpha: 0.10),
                                      borderRadius: BorderRadius.circular(9),
                                    ),
                                    child: Icon(
                                      Icons.schedule_rounded,
                                      color: AppPalette.primary,
                                      size: 18,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          tarefa.isNotEmpty
                                              ? tarefa
                                              : 'Tarefa não informada',
                                          style: TextStyle(
                                            color: CoresApp.textoPrincipal,
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          projeto.isNotEmpty
                                              ? projeto
                                              : 'Projeto não informado',
                                          style: TextStyle(
                                            color: CoresApp.textoSecundario,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        if (descricao.isNotEmpty) ...[
                                          const SizedBox(height: 5),
                                          Text(
                                            descricao,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: CoresApp.textoSecundario,
                                              fontSize: 11,
                                            ),
                                          ),
                                        ],
                                        const SizedBox(height: 7),
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.access_time_rounded,
                                              color: AppPalette.primary,
                                              size: 14,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              '${log.startTime} até ${log.endTime}',
                                              style: TextStyle(
                                                color: AppPalette.secondary,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 7,
                                                vertical: 3,
                                              ),
                                              decoration: BoxDecoration(
                                                color: const Color(
                                                  0xFF0099FF,
                                                ).withValues(alpha: 0.10),
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                log.durationFormatted,
                                                style: TextStyle(
                                                  color: AppPalette.primary,
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                            if (tipo.isNotEmpty) ...[
                                              const SizedBox(width: 7),
                                              Text(
                                                tipo,
                                                style: TextStyle(
                                                  color:
                                                      CoresApp.textoSecundario,
                                                  fontSize: 10,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  PopupMenuButton<String>(
                                    tooltip: 'Opções',
                                    color: CoresDashboard.card,
                                    icon: Icon(
                                      Icons.more_vert_rounded,
                                      color: CoresApp.textoSecundario,
                                      size: 19,
                                    ),
                                    onSelected: (value) async {
                                      Navigator.of(dialogContext).pop();

                                      if (value == 'editar') {
                                        await _editLogDialog(log);
                                        await _abrirHorasDoDia(data);
                                      } else if (value == 'excluir') {
                                        await _confirmDeleteLog(log);
                                        await _abrirHorasDoDia(data);
                                      }
                                    },
                                    itemBuilder: (context) => [
                                      PopupMenuItem<String>(
                                        value: 'editar',
                                        child: Row(
                                          children: [
                                            Icon(
                                              Icons.edit_outlined,
                                              color: CoresApp.destaque,
                                              size: 18,
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              'Editar',
                                              style: TextStyle(
                                                color: CoresApp.textoPrincipal,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      PopupMenuItem<String>(
                                        value: 'excluir',
                                        child: Row(
                                          children: [
                                            Icon(
                                              Icons.delete_outline,
                                              color: CoresApp.erro,
                                              size: 18,
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              'Excluir',
                                              style: TextStyle(
                                                color: CoresApp.textoPrincipal,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: CoresApp.primaria,
                foregroundColor: AppPalette.foregroundOn(CoresApp.primaria),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
              child: const Text(
                'Fechar',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  List<DailyHoursPoint> _buildDailyHoursPoints() {
    final now = DateTime.now();
    final points = <DailyHoursPoint>[];

    for (int i = 6; i >= 0; i--) {
      final date = DateTime(
        now.year,
        now.month,
        now.day,
      ).subtract(
        Duration(days: i),
      );

      final isWeekend =
          date.weekday == DateTime.saturday || date.weekday == DateTime.sunday;

      points.add(
        DailyHoursPoint(
          label: '${date.day.toString().padLeft(2, '0')}/'
              '${date.month.toString().padLeft(2, '0')}',
          date: date,
          hours: _getHoursForDate(date),
          isWeekend: isWeekend,
          isHighlighted: i == 0,
        ),
      );
    }

    return points;
  }
}
