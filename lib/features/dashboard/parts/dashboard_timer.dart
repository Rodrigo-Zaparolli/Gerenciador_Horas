part of '../dashboard_screen.dart';

/// Existing dashboard behavior; state and lifecycle remain owned by the screen.
extension _DashboardTimer on _DashboardScreenState {
  Future<void> _setTimerTargetStatus(
    String targetId,
    String status,
  ) async {
    final project = _findProjectByTargetId(targetId);

    if (project == null) {
      return;
    }

    if (targetId == project.id) {
      project.status = status;
    } else {
      final task = _findTaskByTargetId(
        targetId,
        project,
      );

      if (task == null) {
        return;
      }

      task.status = status;
    }

    await _firebaseService.saveProject(project);
  }

  /// Inicia o ticker visual do cronômetro.
  ///
  /// A contagem continua baseada em DateTime, preservando o comportamento
  /// original e evitando acumular o período em que o trabalho ficou pausado.
  void _saveTimerSession() {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;
    final target = _activeTimerTargetId;
    final started = _activeStartTime;
    writeTimerSession(
        userId,
        target == null || started == null
            ? null
            : TimerSession(
                targetId: target,
                startedAt: started,
                segmentStartedAt: _segmentStartTime,
                accumulatedSeconds: _accumulatedWorkedSeconds,
              ));
  }

  void _restoreTimerSession() {
    if (_timerRestored) return;
    _timerRestored = true;
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;
    final session = readTimerSession(userId);
    if (session == null) return;
    final project = _findProjectByTargetId(session.targetId);
    if (project == null ||
        (session.targetId.contains('_') &&
            _findTaskByTargetId(session.targetId, project) == null)) {
      writeTimerSession(userId, null);
      return;
    }
    _updateDashboardState(() {
      _activeTimerTargetId = session.targetId;
      _selectedTargetId = session.targetId;
      _activeStartTime = session.startedAt;
      _segmentStartTime = session.segmentStartedAt;
      _accumulatedWorkedSeconds = session.accumulatedSeconds;
      _secondsElapsed = session.elapsedSeconds(DateTime.now());
      _timerState = session.running ? TimerState.running : TimerState.paused;
    });
    if (session.running) _startTimerTicker();
  }

  void _startTimerTicker() {
    _saveTimerSession();
    _timer?.cancel();

    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        if (!mounted || !context.mounted) {
          timer.cancel();
          return;
        }

        if (_timerState != TimerState.running || _segmentStartTime == null) {
          return;
        }

        final now = DateTime.now();
        final currentSegmentSeconds =
            now.difference(_segmentStartTime!).inSeconds;

        _updateDashboardState(() {
          _secondsElapsed = _accumulatedWorkedSeconds + currentSegmentSeconds;
        });
      },
    );
  }

  Future<void> _startTimer(String targetId) async {
    if (_stoppingTimer) return;
    // ----------------------------------------------------------
    // NOVO TRABALHO
    // ----------------------------------------------------------

    if (_activeTimerTargetId != targetId) {
      if (_activeTimerTargetId != null) {
        await _stopTimer();
        if (!mounted || _activeTimerTargetId != null) return;
      }

      final now = DateTime.now();

      _activeTimerTargetId = targetId;
      _activeStartTime = now;
      _segmentStartTime = now;
      _accumulatedWorkedSeconds = 0;
      _secondsElapsed = 0;
      _timerState = TimerState.running;
      _showPostStopButton = false;

      _startTimerTicker();

      unawaited(
        _setTimerTargetStatus(
          targetId,
          'TRAB',
        ),
      );

      _updateDashboardState(() {});

      return;
    }

    // ----------------------------------------------------------
    // MESMO TRABALHO — RETOMAR APÓS PAUSA
    // ----------------------------------------------------------

    if (_timerState == TimerState.paused) {
      final now = DateTime.now();

      _segmentStartTime = now;
      _timerState = TimerState.running;
      _showPostStopButton = false;

      _startTimerTicker();

      unawaited(
        _setTimerTargetStatus(
          targetId,
          'TRAB',
        ),
      );

      _updateDashboardState(() {});

      return;
    }

    // ----------------------------------------------------------
    // JÁ ESTÁ RODANDO
    // ----------------------------------------------------------

    if (_timerState == TimerState.running) {
      return;
    }

    // ----------------------------------------------------------
    // CASO GERAL — INICIAR
    // ----------------------------------------------------------

    final now = DateTime.now();

    _activeTimerTargetId = targetId;
    _activeStartTime ??= now;
    _segmentStartTime = now;
    _accumulatedWorkedSeconds = 0;
    _secondsElapsed = 0;
    _timerState = TimerState.running;
    _showPostStopButton = false;

    _startTimerTicker();

    unawaited(
      _setTimerTargetStatus(
        targetId,
        'TRAB',
      ),
    );

    _updateDashboardState(() {});
  }

  void _pauseTimer() {
    if (_activeTimerTargetId == null) {
      return;
    }

    if (_timerState != TimerState.running) {
      return;
    }

    final now = DateTime.now();

    // ----------------------------------------------------------
    // FECHA O SEGMENTO ATUAL
    // ----------------------------------------------------------

    if (_segmentStartTime != null) {
      final currentSegmentSeconds =
          now.difference(_segmentStartTime!).inSeconds;

      if (currentSegmentSeconds > 0) {
        _accumulatedWorkedSeconds += currentSegmentSeconds;
      }
    }

    // O valor exibido passa a representar somente o tempo
    // realmente trabalhado.
    _secondsElapsed = _accumulatedWorkedSeconds;

    _segmentStartTime = null;

    _timer?.cancel();
    _timer = null;

    _timerState = TimerState.paused;
    _saveTimerSession();

    final targetId = _activeTimerTargetId!;

    _updateDashboardState(() {});

    // ----------------------------------------------------------
    // PERSISTIR TRAB_STOP NO FIRESTORE
    // ----------------------------------------------------------

    unawaited(
      _setTimerTargetStatus(
        targetId,
        'TRAB_STOP',
      ),
    );
  }

  Future<void> _discardTimer() async {
    if (_stoppingTimer || _activeTimerTargetId == null) return;
    final owner = FirebaseAuth.instance.currentUser?.uid;
    final target = _activeTimerTargetId;
    if (owner == null) return;
    _stoppingTimer = true;
    try {
      final discard = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
                title: const Text('Excluir apontamento em andamento?'),
                content: const Text(
                    'O tempo desta execucao sera descartado sem salvar ou concluir a etapa. Apontamentos ja salvos serao mantidos.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c, false),
                      child: const Text('Cancelar')),
                  FilledButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: const Text('Excluir')),
                ],
              ));
      if (discard != true ||
          !mounted ||
          FirebaseAuth.instance.currentUser?.uid != owner ||
          _activeTimerTargetId != target) {
        return;
      }
      _timer?.cancel();
      _timer = null;
      _updateDashboardState(() {
        _timerState = TimerState.stopped;
        _activeTimerTargetId = null;
        _activeStartTime = null;
        _segmentStartTime = null;
        _accumulatedWorkedSeconds = 0;
        _secondsElapsed = 0;
        _showPostStopButton = false;
      });
      _saveTimerSession();
      // Discard only the transient execution. Do not register hours or complete a task.
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Apontamento em andamento descartado.')));
    } finally {
      _stoppingTimer = false;
    }
  }

  Future<void> _stopTimer() async {
    if (_stoppingTimer || _activeTimerTargetId == null) return;
    final owner = FirebaseAuth.instance.currentUser?.uid;
    if (owner == null) return;
    final target = _activeTimerTargetId!;
    bool authorized() =>
        mounted &&
        FirebaseAuth.instance.currentUser?.uid == owner &&
        _activeTimerTargetId == target;
    _stoppingTimer = true;
    try {
      final ended = DateTime.now();
      final started = _activeStartTime ?? ended;
      final wasRunning = _timerState == TimerState.running;
      var seconds = _accumulatedWorkedSeconds;
      if (wasRunning && _segmentStartTime != null) {
        final segment = ended.difference(_segmentStartTime!).inSeconds;
        if (segment > 0) seconds += segment;
      }
      if (seconds < 0) seconds = 0;
      _timer?.cancel();
      _timer = null;
      _accumulatedWorkedSeconds = seconds;
      _secondsElapsed = seconds;
      _segmentStartTime = null;
      _timerState = TimerState.paused;
      _saveTimerSession();
      _updateDashboardState(() {});
      final logId = 'timer_${started.microsecondsSinceEpoch}_$target';
      final project = _findProjectByTargetId(target);
      String? savedDuration;
      final saved = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (_) => StopTimerReviewDialog(
                started: started,
                stopped: ended,
                workedSeconds: seconds,
                target: target,
                logId: logId,
                label: project?.client ?? target,
                authorized: authorized,
                loadWindow: (day) => widget.timeLogStore.loadRegisteredDay(day,
                    registeredOnly: false, includePreviousDay: true),
                save: (entry) async {
                  if (!authorized())
                    throw StateError('A conta ou o trabalho mudou.');
                  final log = _createTimeLog(
                      targetId: target,
                      date: entry.day,
                      startTime: entry.startText,
                      endTime: entry.endText,
                      durationFormatted: entry.durationText,
                      isRegistered: false);
                  log.id = logId;
                  log.description = entry.description;
                  final projectId = target.split('_').first;
                  final storedId =
                      await widget.timeLogStore.addFirebaseLog(projectId, log);
                  if (!authorized())
                    throw StateError(
                        'A conta mudou. Confira o apontamento na conta original.');
                  log.id = storedId;
                  widget.timeLogStore.add(log);
                  savedDuration = entry.durationText;
                },
              ));
      if (!authorized()) return;
      if (saved != true) {
        if (wasRunning) {
          _segmentStartTime = DateTime.now();
          _timerState = TimerState.running;
          _startTimerTicker();
        }
        _saveTimerSession();
        _updateDashboardState(() {});
        return;
      }
      unawaited(_setTimerTargetStatus(target, 'TRAB'));
      _updateDashboardState(() {
        _timerState = TimerState.stopped;
        _activeTimerTargetId = null;
        _activeStartTime = null;
        _segmentStartTime = null;
        _accumulatedWorkedSeconds = 0;
        _secondsElapsed = 0;
        _showPostStopButton = true;
      });
      _saveTimerSession();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Apontamento salvo: $savedDuration.')));
    } finally {
      _stoppingTimer = false;
    }
  }
}
