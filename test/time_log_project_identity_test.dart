// ignore_for_file: depend_on_referenced_packages
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_firestore_platform_interface/cloud_firestore_platform_interface.dart';
import 'package:firebase_auth_platform_interface/firebase_auth_platform_interface.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/firebase_core_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/data/services/time_log_store.dart';
import 'support/redesign_firebase.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Reading a historical work keeps the canonical project ID from its collection', () async {
    FirebasePlatform.instance=VisualCore();
    await Firebase.initializeApp();
    FirebaseAuthPlatform.instance=VisualAuth();
    final db=VisualFirestore();
    FirebaseFirestorePlatform.instance=db;
    db.documents['users/visual-fixture/projects/2262412/time_logs/legacy']={
      'targetId':'2262412_3','taskName':'Implantação','hours':3.5,
      'durationFormatted':'03:30','startTime':'08:30','endTime':'12:00',
      'date':Timestamp.fromDate(DateTime(2026,9,2)), 'isRegistered':true};
    final store=TimeLogStore();
    final logs=await store.streamProjectTimeLogs('visual-fixture','2262412').first;
    expect(logs.single.projectId,'2262412');
    expect(logs.single.targetId,'2262412_3');
    expect(db.writes,0);
    store.dispose();
  });
}
