part of '../dashboard_screen.dart';

/// Existing dashboard behavior; state and lifecycle remain owned by the screen.
extension _DashboardAlerts on _DashboardScreenState {
  Future<void> _restoreAlertPreferences() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      _alertPreferencesLoaded = true;
      return;
    }
    final store = DashboardAlertPreferencesStore(uid);
    _alertPreferences = store.readLocal();
    final revision = _alertPreferencesRevision;
    final saved = await store.load();
    if (!mounted ||
        FirebaseAuth.instance.currentUser?.uid != uid ||
        revision != _alertPreferencesRevision) return;
    store.cache(saved);
    _updateDashboardState(() {
      _alertPreferences = saved;
      _alertPreferencesLoaded = true;
    });
  }

  Future<void> _configureAlerts() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final selected =
        await DashboardAlertPreferencesDialog.show(context, _alertPreferences);
    if (selected == null ||
        !mounted ||
        FirebaseAuth.instance.currentUser?.uid != uid) {
      return;
    }
    _alertPreferencesRevision++;
    _updateCheckGeneration++;
    _updateDashboardState(() {
      _alertPreferences = selected;
      _alertPreferencesLoaded = true;
      if (!selected.comments) {
        _pendingCommentAlerts = [];
        _commentAlertsUnavailable = false;
      }
    });
    try {
      final synced = await DashboardAlertPreferencesStore(uid).save(selected);
      if (!mounted || FirebaseAuth.instance.currentUser?.uid != uid) return;
      if (!synced)
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'Preferência salva neste navegador. Não foi possível sincronizar com sua conta agora.')));
    } catch (_) {
      if (mounted && FirebaseAuth.instance.currentUser?.uid == uid) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content:
                Text('Não foi possível salvar as preferências de alertas.')));
      }
    }
    if (mounted &&
        FirebaseAuth.instance.currentUser?.uid == uid &&
        selected.active) {
      unawaited(_checkPendingCommentUpdates(openDialog: false));
    }
  }

  Future<void> _checkPendingCommentUpdates(
      {bool showEmpty = false, bool openDialog = true}) async {
    await _alertPreferencesReady;
    if (!mounted || !_alertPreferences.active) return;
    final preferences = _alertPreferences;
    final generation = ++_updateCheckGeneration;
    bool opened = false;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || widget.selectedIndex != 0 || _updateDialogOpen) return;
    try {
      final deadlines = DeadlineAlert.collect(_projects, DateTime.now())
          .where((e) => preferences.allowsDeadline(e.differenceDays))
          .toList();
      List<PendingProjectUpdate> pending = [];
      bool updatesUnavailable = false;
      try {
        if (preferences.comments) {
          pending = await ProjectUpdateService(uid)
              .pending(_projects, DateTime.now());
        }
      } catch (error) {
        updatesUnavailable = true;
        debugPrint('Erro ao verificar prazos de comentarios: $error');
      }
      if (mounted &&
          generation == _updateCheckGeneration &&
          FirebaseAuth.instance.currentUser?.uid == uid) {
        _updateDashboardState(() {
          _pendingCommentAlerts = pending;
          _commentAlertsUnavailable = updatesUnavailable;
        });
      }
      if (!openDialog) return;
      if (!mounted ||
          generation != _updateCheckGeneration ||
          widget.selectedIndex != 0 ||
          FirebaseAuth.instance.currentUser?.uid != uid ||
          (!showEmpty && pending.isEmpty && deadlines.isEmpty) ||
          _updateDialogOpen) {
        return;
      }
      if (ModalRoute.of(context)?.isCurrent == false) {
        final reminders = PersonalReminderScope.of(context);
        if (reminders?.opened == true) {
          await reminders!.whenClosed;
          if (mounted &&
              generation == _updateCheckGeneration &&
              widget.selectedIndex == 0 &&
              FirebaseAuth.instance.currentUser?.uid == uid) {
            unawaited(_checkPendingCommentUpdates(showEmpty: showEmpty));
          }
        }
        return;
      }
      _updateDialogOpen = true;
      opened = true;
      final action = await DashboardAlertsModal.show(
          context, deadlines, pending,
          updatesUnavailable: updatesUnavailable, preferences: preferences);
      if (!mounted ||
          widget.selectedIndex != 0 ||
          FirebaseAuth.instance.currentUser?.uid != uid) {
        return;
      }
      if (action != null && action.startsWith('work:')) {
        final ids = action.substring(5).split(':');
        final projectIndex = _projects.indexWhere((p) => p.id == ids.first);
        if (projectIndex < 0 || ids.length != 2) return;
        final project = _projects[projectIndex];
        final hasTask =
            project.subTasks?.any((t) => t.subId == ids[1]) ?? false;
        final targetId = hasTask ? '${project.id}_${ids[1]}' : project.id;
        widget.timeLogStore.selectOpenedWork(targetId);
        _updateDashboardState(() {
          // Reveal the selected project even when personal filters hid it.
          _filters.clear();
          _expandedProjectIds.add(project.id);
          _selectedTargetId = targetId;
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final target = _alertWorkKey.currentContext;
          if (mounted && target != null) {
            Scrollable.ensureVisible(target,
                alignment: .35, duration: const Duration(milliseconds: 250));
          }
        });
      } else if (action == 'requests') {
        widget.onSelectTab(7);
      } else if (action != null && action.startsWith('external:')) {
        final saved = await ExternalCommentDateDialog.show(
            context, action.substring('external:'.length));
        if (saved == true && mounted) {
          _updateDialogOpen = false;
          await _checkPendingCommentUpdates(openDialog: false);
        }
      } else if (action != null && action.startsWith('comment:')) {
        final id = action.substring('comment:'.length);
        final project =
            pending.firstWhere((entry) => entry.project.id == id).project;
        ComentarioModal.show(context, project);
      } else if (action == 'alerts') {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final target = _alertsKey.currentContext;
          if (mounted && widget.selectedIndex == 0 && target != null) {
            Scrollable.ensureVisible(target,
                duration: const Duration(milliseconds: 250));
          }
        });
      }
    } catch (error) {
      debugPrint('Erro ao verificar prazos de comentarios: $error');
    } finally {
      if (opened) _updateDialogOpen = false;
    }
  }

  Widget _buildAlerts() {
    if (!_alertPreferencesLoaded || !_alertPreferences.active) {
      return Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
              onPressed: _configureAlerts,
              icon: const Icon(Icons.notifications_off_outlined, size: 18),
              label: const Text('Configurar alertas')));
    }
    return DashboardAlertsStrip(
        key: _alertsKey,
        projects: _projects,
        updates: _pendingCommentAlerts,
        updatesUnavailable: _commentAlertsUnavailable,
        preferences: _alertPreferences,
        onConfigure: _configureAlerts,
        onOpen: () => _checkPendingCommentUpdates(showEmpty: true),
        formatDate: _formatDateShort);
  }
}
