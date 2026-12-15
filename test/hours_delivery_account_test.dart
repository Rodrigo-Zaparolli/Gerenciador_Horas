// ignore_for_file: depend_on_referenced_packages
import 'package:cloud_firestore_platform_interface/cloud_firestore_platform_interface.dart';
import 'package:firebase_auth_platform_interface/firebase_auth_platform_interface.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/firebase_core_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/core/platform/local_user_state.dart';
import 'package:gerenciador_horas/data/services/hours_delivery_account.dart';
import 'package:gerenciador_horas/data/services/hours_delivery_state.dart';
import 'support/redesign_firebase.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
      'server recovery restores account receipts without touching time records',
      () async {
    FirebasePlatform.instance = VisualCore();
    await Firebase.initializeApp();
    FirebaseAuthPlatform.instance = VisualAuth();
    final db = VisualFirestore();
    FirebaseFirestorePlatform.instance = db;
    LocalUserState.memory = {};
    addTearDown(() => LocalUserState.memory = null);
    db.documents[
        'users/visual-fixture/edesk_operations/hours_delivery/receipts/receipt'] = {
      'target': '123_4',
      'date': '10/12/2026',
      'start': '08:00',
      'end': '10:00',
      'state': 'uncertain',
      'minutes': 120
    };
    await HoursDeliveryAccount.refresh('visual-fixture');
    expect(HoursDeliveryState.pending('visual-fixture'), hasLength(1));
    expect(HoursDeliveryState.pending('other'), isEmpty);
    expect(db.writes, 0);
    db.failReads = true;
    await expectLater(
        HoursDeliveryAccount.refresh('visual-fixture'), throwsStateError);
    expect(HoursDeliveryState.pending('visual-fixture'), hasLength(1));
    await expectLater(HoursDeliveryAccount.refresh('other'), throwsStateError);
    expect(db.writes, 0);
  });
}
