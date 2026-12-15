import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/platform/usage_visibility.dart';
import '../account_access_controller.dart';
import '../account_policy.dart';
import '../services/experience_store.dart';
import '../usage_recorder.dart';
import 'firestore_usage_sink.dart';
import 'usage_monitor.dart';

/// One host above Navigator covers pages and dialogs without changing layout.
/// Input handlers only mark an interaction; no key, value or position is stored.
class UsageMonitorHost extends StatefulWidget {
  const UsageMonitorHost({super.key, required this.child});
  final Widget child;
  @override
  State<UsageMonitorHost> createState() => _UsageMonitorHostState();
}

class _UsageMonitorHostState extends State<UsageMonitorHost>
    with WidgetsBindingObserver {
  final _elapsed = Stopwatch()..start();
  UsageMonitor? _monitor;
  UsageVisibility? _visibility;
  StreamSubscription<User?>? _auth;
  Timer? _timer;
  String? _owner;
  bool _resumed = true;
  bool _browserVisible = true;
  Duration _lastInteraction = const Duration(seconds: -1);
  static const _version =
      String.fromEnvironment('WEB_RELEASE', defaultValue: '1.0.2+3');

  @override
  void initState() {
    super.initState();
    if (!adminAccessEnabled) return;
    _resumed = WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
    HardwareKeyboard.instance.addHandler(_keyActivity);
    _visibility = UsageVisibility((visible) {
      _browserVisible = visible;
      _focus();
    });
    _browserVisible = _visibility!.visible;
    AccountAccessController.instance.addListener(_account);
    _auth = FirebaseAuth.instance.authStateChanges().listen((_) => _account());
    _timer = Timer.periodic(const Duration(seconds: 15), (_) {
      final monitor = _monitor;
      if (monitor != null) unawaited(monitor.pulse());
    });
    _account();
  }

  void _account() {
    if (!mounted) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final access = AccountAccessController.instance;
    final authorized = uid != null &&
        access.owner == uid &&
        !access.loading &&
        !access.failed &&
        access.policy?.enabled == true;
    final owner = authorized ? uid : null;
    if (_owner == owner) return;
    final previous = _monitor;
    _monitor = null;
    _owner = owner;
    if (previous != null) unawaited(previous.stop());
    if (owner == null) return;
    final version = _version.substring(0, _version.length.clamp(0, 64));
    _monitor = UsageMonitor(
      FirestoreUsageSink(ExperienceStore(), owner, version),
      now: () => _elapsed.elapsed,
      onSession: (action, session) {
        final recorder = UsageRecorder.instance;
        if (action == 'session_started') {
          recorder.bindSession(owner, session);
        }
        unawaited(recorder.record('system', action,
            outcome: 'success', sessionId: session, expectedUid: owner));
        if (action == 'session_closed') {
          recorder.clearSession(owner, session);
        }
      },
    );
    _focus();
    _monitor!.interaction();
    unawaited(_monitor!.pulse());
  }

  void _focus() => _monitor?.foreground(_resumed && _browserVisible);
  void _interaction() {
    final at = _elapsed.elapsed;
    if (at - _lastInteraction < const Duration(seconds: 1)) return;
    _lastInteraction = at;
    _monitor?.interaction();
  }

  bool _keyActivity(KeyEvent _) {
    _interaction();
    return false;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _resumed = state == AppLifecycleState.resumed;
    _focus();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _visibility?.dispose();
    unawaited(_auth?.cancel());
    if (adminAccessEnabled) {
      HardwareKeyboard.instance.removeHandler(_keyActivity);
      AccountAccessController.instance.removeListener(_account);
      WidgetsBinding.instance.removeObserver(this);
    }
    final monitor = _monitor;
    if (monitor != null) unawaited(monitor.stop());
    _elapsed.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _interaction(),
      onPointerSignal: (_) => _interaction(),
      onPointerHover: (_) => _interaction(),
      child: widget.child);
}
