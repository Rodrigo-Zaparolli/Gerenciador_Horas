import 'dart:math' as math;

/// Pure monotonic clock. No input content or wall-clock changes are observed.
/// Long scheduler gaps are discarded: sleep/background time is never backfilled.
class ActiveUsageClock {
  ActiveUsageClock(
      {this.idleAfter = const Duration(minutes: 2),
      this.maximumGap = const Duration(seconds: 30)});
  final Duration idleAfter, maximumGap;
  Duration _at = Duration.zero, _interaction = Duration.zero;
  int _pendingMicroseconds = 0;
  bool _foreground = false, _lease = false;

  void advance(Duration now) {
    final gap = now - _at;
    if (gap > Duration.zero && gap <= maximumGap && _foreground && _lease) {
      final end = math.min(
          now.inMicroseconds, (_interaction + idleAfter).inMicroseconds);
      _pendingMicroseconds += math.max(0, end - _at.inMicroseconds);
    }
    _at = now;
  }

  void interaction(Duration now) {
    advance(now);
    _interaction = now;
  }

  void foreground(bool value, Duration now) {
    advance(now);
    _foreground = value;
  }

  void lease(bool value, Duration now) {
    advance(now);
    _lease = value;
  }

  bool eligible(Duration now) => _foreground && now - _interaction < idleAfter;
  int get pendingSeconds =>
      _pendingMicroseconds ~/ Duration.microsecondsPerSecond;
  int takeSeconds() {
    final seconds = pendingSeconds;
    _pendingMicroseconds -= seconds * Duration.microsecondsPerSecond;
    return seconds;
  }

  void discard() {
    _pendingMicroseconds = 0;
  }
}
