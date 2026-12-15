import 'dart:async';
import 'active_usage_clock.dart';
import 'usage_sink.dart';

/// Coordinates the pure clock and bounded network writes. Callers never await
/// this monitor from a business operation. Network failure drops uncertain time.
class UsageMonitor {
  UsageMonitor(this.sink,
      {required this.now,
      this.onSession,
      this.heartbeat = const Duration(seconds: 60)}) {
    if (heartbeat < const Duration(seconds: 30) ||
        heartbeat > const Duration(seconds: 90)) {
      throw ArgumentError('Heartbeat deve estar entre 30 e 90 segundos.');
    }
  }
  final UsageSink sink;
  final Duration Function() now;
  final void Function(String action, String session)? onSession;
  final Duration heartbeat;
  final clock = ActiveUsageClock();
  String? _session;
  int _revision = 1, _failures = 0;
  bool _busy = false, _stopped = false, _foreground = false, _ownsLease = false;
  Duration _next = Duration.zero;
  void interaction() {
    if (!_stopped) clock.interaction(now());
  }

  void foreground(bool value) {
    if (_stopped) return;
    clock.foreground(value, now());
    _foreground = value;
    if (!value) {
      unawaited(pulse(force: true));
    }
  }

  Future<void> pulse({bool force = false}) async {
    if (_stopped || _busy) return;
    final at = now();
    clock.advance(at);
    if (((!force || _failures > 0) && at < _next) ||
        (!clock.eligible(at) && clock.pendingSeconds == 0 && !_ownsLease)) {
      return;
    }
    _busy = true;
    try {
      if (_session == null) {
        _session = await sink.open();
        if (_stopped) {
          await sink.pulse(_session!, 1, 0, release: true, close: true);
          return;
        }
        onSession?.call('session_started', _session!);
      }
      final seconds = clock.takeSeconds();
      final release = !_foreground || !clock.eligible(now());
      final result = await sink.pulse(_session!, _revision, seconds,
          release: release, close: _stopped);
      _revision = result.revision;
      _ownsLease = result.ownsLease;
      clock.lease(result.ownsLease, now());
      if (!result.ownsLease) clock.discard();
      if (_stopped) {
        await sink.pulse(_session!, _revision, 0, release: true, close: true);
        onSession?.call('session_closed', _session!);
        return;
      }
      _failures = 0;
      _next = now() + heartbeat;
    } catch (_) {
      _ownsLease = false;
      clock.lease(false, now());
      clock.discard();
      _failures++;
      // No retry loop, no accumulated offline backlog, at most five minutes.
      _next = now() + Duration(seconds: (60 * _failures).clamp(60, 300));
    } finally {
      _busy = false;
      if (!_stopped && !_foreground && _ownsLease) {
        unawaited(pulse(force: true));
      }
    }
  }

  Future<void> stop() async {
    if (_stopped) return;
    clock.foreground(false, now());
    _stopped = true;
    if (_session == null || _busy) return;
    try {
      await sink.pulse(_session!, _revision, clock.takeSeconds(),
          release: true, close: true);
      onSession?.call('session_closed', _session!);
    } catch (_) {/* Last confirmed heartbeat remains the upper bound. */}
    clock.discard();
  }
}
