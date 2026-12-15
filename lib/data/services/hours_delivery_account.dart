import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'hours_delivery_state.dart';

/// Durable receipts inside the existing per-account E-Desk history namespace.
/// Contains only interval metadata, never credentials or request bodies.
class HoursDeliveryAccount {
  static final error = ValueNotifier<String?>(null);
  static StreamSubscription<User?>? _auth;
  static StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _receipts;
  static final _written = <String, String>{};
  static String _signature(Map<String, dynamic> data) => jsonEncode(
      Map.fromEntries(data.entries.toList()..sort((a, b) => a.key.compareTo(b.key))));
  static void _restore(String uid, QuerySnapshot<Map<String, dynamic>> snapshot) {
    final entries = snapshot.docs.map((doc) => doc.data()).toList();
    for (final item in entries) {
      final key = HoursDeliveryState.identity('${item['target']}', '${item['date']}',
          '${item['start']}', '${item['end']}');
      // A cached/local snapshot is not proof that the account write reached the server.
      if (!snapshot.metadata.hasPendingWrites && !snapshot.metadata.isFromCache) {
        _written['$uid/$key'] = _signature(item);
      }
    }
    HoursDeliveryState.mergeAccount(uid, entries);
  }
  static void start() {
    if (_auth != null) return;
    HoursDeliveryState.persist = save;
    _auth = FirebaseAuth.instance.authStateChanges().listen((user) async {
      await _receipts?.cancel();
      _written.clear();
      if (user == null || FirebaseAuth.instance.currentUser?.uid != user.uid)
        return;
      var restored = false;
      _receipts = _collection(user.uid).snapshots().listen((snapshot) {
        if (FirebaseAuth.instance.currentUser?.uid != user.uid) return;
        _restore(user.uid, snapshot);
        if (!restored) {
          restored = true;
          unawaited(save(user.uid, HoursDeliveryState.read(user.uid))
              .catchError((Object _) {}));
        }
      }, onError: (Object _) {
        error.value =
            'Nao foi possivel consultar os comprovantes da conta. Confira a conexao e as permissoes.';
      });
    });
  }

  static CollectionReference<Map<String, dynamic>> _collection(String uid) =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('edesk_operations')
          .doc('hours_delivery')
          .collection('receipts');

  static Future<void> save(String uid, Map<String, dynamic> entries) async {
    try {
      for (final entry in entries.entries) {
        if (FirebaseAuth.instance.currentUser?.uid != uid)
          throw StateError('A conta mudou.');
        final data = Map<String, dynamic>.from(entry.value as Map);
        final signature = _signature(data);
        final cacheKey = '$uid/${entry.key}';
        if (_written[cacheKey] == signature) continue;
        final ref = _collection(uid)
            .doc(sha256.convert(utf8.encode(entry.key)).toString());
        await FirebaseFirestore.instance.runTransaction((transaction) async {
          final remote = (await transaction.get(ref)).data();
          if (remote?['state'] == 'confirmed' && data['state'] != 'confirmed')
            return;
          transaction.set(ref, data);
        }).timeout(const Duration(seconds: 15));
        _written[cacheKey] = signature;
      }
      error.value = null;
    } catch (_) {
      error.value =
          'Comprovantes ainda nao sincronizados com a conta. As pendencias locais foram preservadas.';
      rethrow;
    }
  }

  static Future<void> refresh(String uid) async {
    if (FirebaseAuth.instance.currentUser?.uid != uid)
      throw StateError('A conta mudou.');
    final snapshot = await _collection(uid)
        .get(const GetOptions(source: Source.server))
        .timeout(const Duration(seconds: 20));
    if (FirebaseAuth.instance.currentUser?.uid != uid)
      throw StateError('A conta mudou.');
    _restore(uid, snapshot);
  }
}
