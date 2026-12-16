import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/platform/local_user_state.dart';

/// Durable account calendar; browser storage is a cache and pending-write copy.
class BillingCalendarStore {
  BillingCalendarStore(this.uid,
      {Future<Map<String, dynamic>?> Function()? readRemote,
      Future<void> Function(Map<String, dynamic>)? writeRemote,
      bool Function()? isCurrentAccount})
      : _readRemote = readRemote,
        _writeRemote = writeRemote,
        _isCurrent = isCurrentAccount ??
            (() => FirebaseAuth.instance.currentUser?.uid == uid);
  final String uid;
  final Future<Map<String, dynamic>?> Function()? _readRemote;
  final Future<void> Function(Map<String, dynamic>)? _writeRemote;
  final bool Function() _isCurrent;
  static const calendarKey = 'metrics.billing.calendar';
  static const workdaysKey = 'metrics.billing.workdays';
  static const syncKey = 'metrics.billing.sync';
  static final Map<String, int> _revisions = {};
  static final Map<String, Map<String, dynamic>> _pendingData = {};
  bool loadFailed = false;
  bool localSaved = false;

  DocumentReference<Map<String, dynamic>> get _document =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('metrics_preferences')
          .doc('config');

  static Map<String, dynamic> local(String? uid) =>
      _pendingData[uid] ??
      {
        if (LocalUserState.read(uid, calendarKey)
            case final Map<String, dynamic> calendar)
          'billingCalendar': calendar,
        if (LocalUserState.read(uid, workdaysKey)
            case final Map<String, dynamic> days)
          'billingWorkdays': days,
      };

  static bool pending(String? uid) =>
      _pendingData.containsKey(uid) ||
      LocalUserState.read(uid, syncKey)?['pending'] == true;

  static Map<String, dynamic> resolved(
          String? uid, Map<String, dynamic>? remote) =>
      pending(uid) || remote?['billingCalendar'] is! Map ? local(uid) : remote!;

  bool _cache(Map<String, dynamic> data) {
    if (!_isCurrent()) return false;
    var saved = true;
    if (data['billingCalendar'] is Map) {
      saved = LocalUserState.write(uid, calendarKey,
              Map<String, dynamic>.from(data['billingCalendar'])) &&
          saved;
    }
    if (data['billingWorkdays'] is Map) {
      saved = LocalUserState.write(uid, workdaysKey,
              Map<String, dynamic>.from(data['billingWorkdays'])) &&
          saved;
    }
    return saved;
  }

  Future<Map<String, dynamic>> load() async {
    loadFailed = false;
    final revision = _revisions[uid] ?? 0;
    final cached = local(uid);
    if (!_isCurrent()) return {};
    try {
      final remote = await (_readRemote != null
              ? _readRemote()
              : _document
                  .get(const GetOptions(source: Source.server))
                  .then((s) => s.data()))
          .timeout(const Duration(seconds: 8));
      if (!_isCurrent()) return {};
      if ((_revisions[uid] ?? 0) != revision) return local(uid);
      // Recover interrupted writes, and migrate calendars from earlier versions.
      if (pending(uid) ||
          (remote?['billingCalendar'] is! Map && cached.isNotEmpty)) {
        await save(cached);
        return cached;
      }
      final result = resolved(uid, remote);
      _cache(result);
      return result;
    } catch (_) {
      loadFailed = true;
      return _isCurrent() ? local(uid) : {};
    }
  }

  Future<bool> save(Map<String, dynamic> data) async {
    if (!_isCurrent()) throw StateError('A conta mudou.');
    final revision = (_revisions[uid] ?? 0) + 1;
    _revisions[uid] = revision;
    _pendingData[uid] = Map<String, dynamic>.from(data);
    localSaved = _cache(data);
    LocalUserState.write(uid, syncKey, {'pending': true});
    try {
      if (_writeRemote != null) {
        await _writeRemote(data).timeout(const Duration(seconds: 12));
      } else {
        await _document.set(
            {
              'billingCalendar':
                  data['billingCalendar'] ?? {'leaves': [], 'holidays': []},
              'billingWorkdays': data['billingWorkdays'] ?? {},
              'billingUpdatedAt': FieldValue.serverTimestamp(),
            },
            SetOptions(mergeFields: [
              'billingCalendar',
              'billingWorkdays',
              'billingUpdatedAt'
            ])).timeout(const Duration(seconds: 12));
      }
      if (_isCurrent() && _revisions[uid] == revision) {
        LocalUserState.write(uid, syncKey, {'pending': false});
        _pendingData.remove(uid);
      }
      return true;
    } catch (_) {
      return false;
    }
  }
}
