import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/features/admin/monitoring/active_usage_clock.dart';
import 'package:gerenciador_horas/features/admin/monitoring/usage_monitor.dart';
import 'package:gerenciador_horas/features/admin/monitoring/usage_sink.dart';
import 'package:gerenciador_horas/features/admin/monitoring/usage_summary_service.dart';

class Ledger {
  String? owner;
  int seconds = 0;
}

class Sink implements UsageSink {
  Sink(this.id, this.ledger);
  final String id;
  final Ledger ledger;
  int opens = 0, calls = 0, revision = 1;
  bool fail = false;
  Completer<void>? pending;
  @override
  Future<String> open() async {
    opens++;
    return id;
  }

  @override
  Future<UsagePulse> pulse(String session, int expected, int seconds,
      {required bool release, required bool close}) async {
    calls++;
    if (pending != null) await pending!.future;
    if (fail) throw StateError('offline');
    if (expected != revision) return UsagePulse(revision, false);
    final previousOwner = ledger.owner == id;
    if (ledger.owner != null && !previousOwner && !close) {
      return UsagePulse(revision, false);
    }
    if (previousOwner) ledger.seconds += seconds;
    ledger.owner ??= id;
    if (release || close) {
      if (ledger.owner == id) ledger.owner = null;
    }
    return UsagePulse(++revision, ledger.owner == id);
  }
}

void main() {
  test('Daily usage is timestamped in UTC and never accepts negative time', () {
    final day = UsageDay.fromMap(
        'day', {'dayStart': DateTime.utc(2026, 12, 2), 'activeSeconds': 90});
    expect(day.dayUtc.isUtc, true);
    expect(day.activeSeconds, 90);
    expect(
        () => UsageDay.fromMap('day',
            {'dayStart': DateTime.utc(2026, 12, 2), 'activeSeconds': -1}),
        throwsFormatException);
  });
  test('Only foreground, leased and recently active time is counted', () {
    final clock = ActiveUsageClock();
    clock.foreground(true, Duration.zero);
    clock.advance(const Duration(seconds: 15));
    expect(clock.pendingSeconds, 0);
    clock.lease(true, const Duration(seconds: 15));
    for (var seconds = 30; seconds <= 150; seconds += 15) {
      clock.advance(Duration(seconds: seconds));
    }
    expect(clock.takeSeconds(), 105); // idle starts at 120, lease began at 15
    clock.interaction(const Duration(seconds: 150));
    clock.advance(const Duration(seconds: 165));
    expect(clock.takeSeconds(), 15);
    clock.foreground(false, const Duration(seconds: 165));
    clock.advance(const Duration(seconds: 180));
    expect(clock.pendingSeconds, 0);
  });
  test('Long scheduler gaps and wall-clock-like jumps are not backfilled', () {
    final clock = ActiveUsageClock();
    clock.foreground(true, Duration.zero);
    clock.lease(true, Duration.zero);
    clock.advance(const Duration(hours: 1));
    expect(clock.pendingSeconds, 0);
    clock.advance(const Duration(hours: 1, seconds: 15));
    expect(clock.pendingSeconds, 0);
  });
  test('Fractional seconds survive successful flushes', () {
    final clock = ActiveUsageClock();
    clock.foreground(true, Duration.zero);
    clock.lease(true, Duration.zero);
    clock.advance(const Duration(milliseconds: 1500));
    expect(clock.takeSeconds(), 1);
    clock.advance(const Duration(seconds: 2));
    expect(clock.takeSeconds(), 1);
  });
  test('Heartbeat is bounded and does not persist each interaction', () async {
    var now = Duration.zero;
    final sink = Sink('one', Ledger());
    final monitor = UsageMonitor(sink, now: () => now);
    monitor.foreground(true);
    monitor.interaction();
    await monitor.pulse();
    for (var seconds = 1; seconds < 60; seconds++) {
      now = Duration(seconds: seconds);
      monitor.interaction();
      await monitor.pulse();
    }
    expect(sink.calls, 1);
    now = const Duration(seconds: 60);
    await monitor.pulse();
    expect(sink.calls, 2);
    expect(sink.ledger.seconds, 60);
    await monitor.stop();
  });
  test('Two sessions do not add the same active interval twice', () async {
    var now = Duration.zero;
    final ledger = Ledger();
    final first = UsageMonitor(Sink('one', ledger), now: () => now);
    final second = UsageMonitor(Sink('two', ledger), now: () => now);
    first.foreground(true);
    second.foreground(true);
    first.interaction();
    second.interaction();
    await first.pulse();
    await second.pulse();
    for (var seconds = 15; seconds <= 60; seconds += 15) {
      now = Duration(seconds: seconds);
      first.interaction();
      second.interaction();
      await first.pulse();
      await second.pulse();
    }
    expect(ledger.seconds, 60);
    await first.stop();
    await second.stop();
  });
  test('Offline intervals are discarded and retries back off', () async {
    var now = Duration.zero;
    final sink = Sink('one', Ledger())..fail = true;
    final monitor = UsageMonitor(sink, now: () => now);
    monitor.foreground(true);
    monitor.interaction();
    await monitor.pulse();
    for (var seconds = 1; seconds < 60; seconds++) {
      now = Duration(seconds: seconds);
      monitor.interaction();
      await monitor.pulse(force: true);
    }
    expect(sink.calls, 1);
    sink.fail = false;
    now = const Duration(seconds: 60);
    await monitor.pulse();
    expect(sink.ledger.seconds, 0);
    await monitor.stop();
  });
  test('Hidden idle app does not keep sending heartbeats', () async {
    var now = Duration.zero;
    final sink = Sink('one', Ledger());
    final monitor = UsageMonitor(sink, now: () => now);
    monitor.foreground(true);
    monitor.interaction();
    await monitor.pulse();
    now = const Duration(seconds: 15);
    monitor.foreground(false);
    await Future<void>.delayed(Duration.zero);
    final before = sink.calls;
    now = const Duration(minutes: 5);
    await monitor.pulse();
    expect(sink.calls, before);
    await monitor.stop();
  });
  test('Stop while a pulse is pending closes the session after it finishes',
      () async {
    var now = Duration.zero;
    final sink = Sink('one', Ledger())..pending = Completer<void>();
    final monitor = UsageMonitor(sink, now: () => now);
    monitor.foreground(true);
    monitor.interaction();
    final pulse = monitor.pulse();
    await Future<void>.delayed(Duration.zero);
    await monitor.stop();
    sink.pending!.complete();
    await pulse;
    expect(sink.ledger.owner, null);
  });
}
