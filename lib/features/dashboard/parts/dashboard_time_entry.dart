part of '../dashboard_screen.dart';

/// Existing dashboard behavior; state and lifecycle remain owned by the screen.
extension _DashboardTimeEntry on _DashboardScreenState {
  Future<void> _showManualTimeDialog(
    String itemTitle,
  ) async {
    final hoursController = TextEditingController();
    final minutesController = TextEditingController();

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
          title: Text(
            'Adicionar Horas Manualmente\n($itemTitle)',
            style: TextStyle(
              fontSize: 16,
              color: CoresApp.textoPrincipal,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: hoursController,
                      keyboardType: TextInputType.number,
                      style: TextStyle(
                        color: CoresApp.textoPrincipal,
                      ),
                      decoration: _inputDecoration('Horas'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: minutesController,
                      keyboardType: TextInputType.number,
                      style: TextStyle(
                        color: CoresApp.textoPrincipal,
                      ),
                      decoration: _inputDecoration('Minutos'),
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(
                'Cancelar',
                style: TextStyle(
                  color: CoresApp.textoSecundario,
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: CoresApp.primaria,
                foregroundColor: AppPalette.foregroundOn(CoresApp.primaria),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () async {
                final h = int.tryParse(hoursController.text.trim()) ?? 0;
                final m = int.tryParse(minutesController.text.trim()) ?? 0;

                if (h <= 0 && m <= 0) {
                  return;
                }

                final now = DateTime.now();

                final durationFormatted = '${h.toString().padLeft(2, '0')}:'
                    '${m.toString().padLeft(2, '0')}';

                final startFormatted = '${now.hour.toString().padLeft(2, '0')}:'
                    '${now.minute.toString().padLeft(2, '0')}';

                final endDateTime = now.add(
                  Duration(
                    hours: h,
                    minutes: m,
                  ),
                );

                final endFormatted =
                    '${endDateTime.hour.toString().padLeft(2, '0')}:'
                    '${endDateTime.minute.toString().padLeft(2, '0')}';

                final targetId = _selectedTargetId ??
                    (_projects.isNotEmpty ? _projects.first.id : 'Geral');

                final log = _createTimeLog(
                  targetId: targetId,
                  date: now,
                  startTime: startFormatted,
                  endTime: endFormatted,
                  durationFormatted: durationFormatted,
                  isRegistered: true,
                );

                try {
                  final projectId = targetId.split('_').first;

                  final logId = await widget.timeLogStore.addFirebaseLog(
                    projectId,
                    log,
                  );

                  log.id = logId;
                  widget.timeLogStore.add(log);

                  if (!mounted || !dialogContext.mounted || !context.mounted) {
                    return;
                  }

                  Navigator.of(dialogContext).pop();

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Apontado manualmente ${h}h ${m}m e salvo no Firebase!',
                      ),
                      backgroundColor: CoresApp.sucesso,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  );
                } catch (e) {
                  if (!mounted || !dialogContext.mounted || !context.mounted) {
                    return;
                  }

                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Erro ao salvar apontamento manual: $e',
                      ),
                      backgroundColor: CoresApp.erro,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  );
                }
              },
              child: const Text(
                'Salvar',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );

    hoursController.dispose();
    minutesController.dispose();
  }

  Future<void> _editLogDialog(TimeLog log) async {
    final owner = FirebaseAuth.instance.currentUser?.uid;
    if (owner == null) return;
    bool allowed() =>
        mounted && FirebaseAuth.instance.currentUser?.uid == owner;
    final date = DateUtils.dateOnly(log.date);
    final start = WorkDuration.parse(log.startTime) ?? 0;
    final end = WorkDuration.parse(log.endTime) ?? start;
    final saved = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => StopTimerReviewDialog(
              editing: true,
              initialDescription: log.description ?? '',
              started: date.add(Duration(minutes: start)),
              stopped: date.add(Duration(minutes: end)),
              workedSeconds:
                  (WorkDuration.parse(log.durationFormatted) ?? 0) * 60,
              target: log.targetId,
              logId: log.id,
              label: _findProjectByTargetId(log.targetId)?.client ??
                  log.projectName ??
                  log.targetId,
              authorized: allowed,
              loadWindow: (day) => widget.timeLogStore.loadRegisteredDay(day,
                  registeredOnly: false, includePreviousDay: true),
              save: (entry) async {
                if (!allowed()) throw StateError('A conta mudou.');
                final updated = TimeLog(
                  id: log.id,
                  targetId: log.targetId,
                  date: entry.day,
                  startTime: entry.startText,
                  endTime: entry.endText,
                  durationFormatted: entry.durationText,
                  durationMinutes: entry.minutes,
                  hours: entry.minutes / 60,
                  description: entry.description.trim().isEmpty
                      ? null
                      : entry.description.trim(),
                  isRegistered: log.isRegistered,
                  projectName: log.projectName,
                  projectId: log.projectId,
                  taskName: log.taskName,
                  typeHs: log.typeHs,
                );
                await widget.timeLogStore.updateFirebaseLog(updated);
                if (allowed()) widget.timeLogStore.update(updated);
              },
            ));
    if (saved == true && mounted && allowed()) {
      _updateDashboardState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Apontamento atualizado.')));
    }
  }

  Future<void> _confirmDeleteLog(TimeLog log) async {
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
          title: Text(
            'Excluir Apontamento',
            style: TextStyle(
              color: CoresApp.textoPrincipal,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            'Deseja realmente remover esta linha de apontamento?',
            style: TextStyle(
              color: CoresApp.textoSecundario,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(
                'Cancelar',
                style: TextStyle(
                  color: CoresApp.textoSecundario,
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: CoresApp.erro,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () async {
                try {
                  await widget.timeLogStore.deleteFirebaseLog(log);

                  if (!mounted || !dialogContext.mounted || !context.mounted) {
                    return;
                  }

                  Navigator.of(dialogContext).pop();

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text(
                        'Apontamento excluído do Firebase!',
                      ),
                      backgroundColor: CoresApp.sucesso,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  );
                } catch (e) {
                  if (!mounted || !dialogContext.mounted || !context.mounted) {
                    return;
                  }

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Erro ao excluir apontamento: $e',
                      ),
                      backgroundColor: CoresApp.erro,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  );
                }
              },
              child: Text(
                'Excluir',
                style: TextStyle(
                  color: CoresApp.textoPrincipal,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
