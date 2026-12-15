part of '../dashboard_screen.dart';

/// Existing dashboard behavior; state and lifecycle remain owned by the screen.
extension _DashboardAssistant on _DashboardScreenState {
  Future<void> _handleJarvisLaunch() async {
    if (!mounted || !hasJarvisRequest()) return;
    if (ModalRoute.of(context)?.isCurrent == false) return;
    final raw = takeJarvisRequest();
    final owner = FirebaseAuth.instance.currentUser?.uid;
    if (owner == null) return;
    bool accountCurrent() =>
        mounted && FirebaseAuth.instance.currentUser?.uid == owner;
    try {
      final request = JarvisRequest.parse(raw);
      await reviewJarvisRequest(context, request,
          projects: _projects,
          accountCurrent: accountCurrent,
          saveHours: (project, log) async {
            if (!accountCurrent()) throw StateError('A conta mudou.');
            final id = await widget.timeLogStore
                .addFirebaseLog(project.id, log)
                .timeout(const Duration(seconds: 30));
            if (!accountCurrent()) throw StateError('A conta mudou.');
            log.id = id;
            widget.timeLogStore.add(log);
          },
          openComment: (project, text) =>
              ComentarioModal.show(context, project, initialText: text),
          openEmail: (project) => ProjectEmailModal.show(context, project));
    } catch (_) {
      if (!mounted) return;
      if (accountCurrent())
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'Não foi possível preparar o pedido do JARVIS. Confira se ele é recente e se o projeto está disponível na sua conta.')));
    }
  }
}
