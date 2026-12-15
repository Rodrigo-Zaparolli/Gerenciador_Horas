import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'account_policy.dart';

/// App-reported usage, not proof of a remote save or time spent working.
/// Errors never change the result of the user's original operation.
class UsageRecorder {
  UsageRecorder._();
  static final instance = UsageRecorder._();
  DateTime? _lastTouch;
  DateTime? _lastNavigation;
  String? _uid, _lastModule;
  String? _sessionUid, _sessionId;

  void bindSession(String uid, String session) {
    if (FirebaseAuth.instance.currentUser?.uid == uid) {
      _sessionUid = uid;
      _sessionId = session;
    }
  }

  void clearSession(String uid, String session) {
    if (_sessionUid == uid && _sessionId == session) {
      _sessionUid = null;
      _sessionId = null;
    }
  }

  Future<void> registerSession() async {
    if (!adminAccessEnabled) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final uid = user.uid;
    try {
      final ref =
          FirebaseFirestore.instance.collection('usage_profiles').doc(uid);
      await FirebaseFirestore.instance.runTransaction((tx) async {
        final current = await tx.get(ref);
        if (FirebaseAuth.instance.currentUser?.uid != uid) return;
        tx.set(
            ref,
            {
              'name': (user.displayName ?? '')
                  .substring(0, (user.displayName ?? '').length.clamp(0, 256)),
              'email': user.email ?? '',
              'lastLoginAt': FieldValue.serverTimestamp(),
              if (!current.exists) 'createdAt': FieldValue.serverTimestamp()
            },
            SetOptions(merge: true));
      }).timeout(const Duration(seconds: 10));
      if (FirebaseAuth.instance.currentUser?.uid == uid)
        await record('system', 'app_open', expectedUid: uid);
    } catch (_) {
      /* A telemetry outage must not prevent use of the application. */
    }
  }

  Future<void> record(String module, String action,
      {String outcome = 'opened',
      String? projectId,
      String? sessionId,
      String? expectedUid}) async {
    if (!adminAccessEnabled) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || !{...adminModuleLabels.keys, 'system'}.contains(module))
      return;
    final uid = user.uid;
    if (expectedUid != null && uid != expectedUid) return;
    final eventSession = sessionId ?? (_sessionUid == uid ? _sessionId : null);
    if (_uid != uid) {
      _uid = uid;
      _lastTouch = null;
      _lastNavigation = null;
      _lastModule = null;
    }
    final now = DateTime.now();
    if (outcome == 'opened' &&
        _lastModule == module &&
        _lastNavigation != null &&
        now.difference(_lastNavigation!) < const Duration(seconds: 20)) return;
    if (outcome == 'opened') {
      _lastModule = module;
      _lastNavigation = now;
    }
    final db = FirebaseFirestore.instance;
    final profile = db.collection('usage_profiles').doc(uid);
    try {
      if (FirebaseAuth.instance.currentUser?.uid != uid) return;
      final batch = db.batch();
      batch.set(
          profile,
          {'lastAt': FieldValue.serverTimestamp(), 'module': module},
          SetOptions(merge: true));
      batch.set(profile.collection('events').doc(), {
        'at': FieldValue.serverTimestamp(),
        'module': module,
        'action': action,
        'outcome': outcome,
        'source': 'app',
        if (projectId != null && projectId.length <= 128)
          'projectId': projectId,
        if (eventSession != null && eventSession.length <= 128)
          'sessionId': eventSession,
        'version':
            const String.fromEnvironment('WEB_RELEASE', defaultValue: '1.0.2+3')
                .substring(
                    0,
                    const String.fromEnvironment('WEB_RELEASE',
                            defaultValue: '1.0.2+3')
                        .length
                        .clamp(0, 64)),
      });
      await batch.commit().timeout(const Duration(seconds: 8));
      if (FirebaseAuth.instance.currentUser?.uid == uid) _lastTouch = now;
    } catch (_) {/* Tracking is independent of project/hour persistence. */}
  }

  void touch(String module) {
    if (!adminAccessEnabled) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final now = DateTime.now();
    if (_uid == uid &&
        _lastTouch != null &&
        now.difference(_lastTouch!) < const Duration(minutes: 5)) return;
    _uid = uid;
    _lastTouch = now;
    unawaited(_touch(uid, module));
  }

  Future<void> _touch(String uid, String module) async {
    try {
      if (FirebaseAuth.instance.currentUser?.uid != uid) return;
      await FirebaseFirestore.instance
          .collection('usage_profiles')
          .doc(uid)
          .set({'lastAt': FieldValue.serverTimestamp(), 'module': module},
              SetOptions(merge: true)).timeout(const Duration(seconds: 8));
    } catch (_) {/* No retry loop and no background heartbeat. */}
  }
}
