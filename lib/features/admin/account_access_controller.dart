import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'account_policy.dart';

class AccountAccessController extends ChangeNotifier {
  AccountAccessController._();
  static final instance = AccountAccessController._();
  StreamSubscription<User?>? _auth;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _subscription;
  String? owner;
  AccountPolicy? policy;
  bool loading = true;
  bool failed = false;

  void start() {
    if (!adminAccessEnabled || _auth != null) return;
    _auth = FirebaseAuth.instance.authStateChanges().listen(_watch);
  }

  void _watch(User? user) {
    unawaited(_subscription?.cancel());
    owner = user?.uid;
    policy = null;
    loading = user != null;
    failed = false;
    notifyListeners();
    if (user == null) return;
    final uid = user.uid;
    _subscription = FirebaseFirestore.instance
        .collection('admin_access')
        .doc(uid)
        .snapshots()
        .listen((doc) {
      if (owner != uid || FirebaseAuth.instance.currentUser?.uid != uid) return;
      policy = AccountPolicy.fromMap(doc.data() ?? {}, uid: uid);
      loading = false;
      failed = false;
      notifyListeners();
    }, onError: (Object _) {
      if (owner != uid) return;
      // Never retain permissions from a previous account or cached success.
      policy = null;
      loading = false;
      failed = true;
      notifyListeners();
    });
  }

  void retry() => _watch(FirebaseAuth.instance.currentUser);

  bool get administrator =>
      adminAccessEnabled &&
      owner == adminOwnerUid &&
      !loading &&
      !failed &&
      policy?.administrator == true;
  bool allows(String module, {bool write = false}) =>
      !adminAccessEnabled ||
      (!loading && !failed && policy?.allows(module, write: write) == true);
}
