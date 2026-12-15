// ignore_for_file: depend_on_referenced_packages
import 'package:firebase_auth_platform_interface/firebase_auth_platform_interface.dart';
import 'package:cloud_firestore_platform_interface/cloud_firestore_platform_interface.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/firebase_core_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/features/admin/account_access_controller.dart';
import 'package:gerenciador_horas/features/admin/account_policy.dart';
import 'package:gerenciador_horas/features/admin/monitoring/usage_monitor_host.dart';
import 'support/redesign_firebase.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() async {
    FirebasePlatform.instance = VisualCore();
    await Firebase.initializeApp();
    FirebaseAuthPlatform.instance = VisualAuth();
    FirebaseFirestorePlatform.instance = VisualFirestore();
    AccountAccessController.instance
      ..owner = 'visual-fixture'
      ..loading = false
      ..failed = false
      ..policy = AccountPolicy();
  });
  testWidgets('Telemetry failure does not consume editing or block app actions',
      (tester) async {
    final controller = TextEditingController();
    var clicks = 0;
    await tester.pumpWidget(MaterialApp(
        home: UsageMonitorHost(
            child: Scaffold(
                body: Column(children: [
      TextField(controller: controller),
      TextButton(onPressed: () => clicks++, child: const Text('Salvar'))
    ])))));
    await tester.enterText(
        find.byType(TextField), 'Texto do usuário preservado');
    await tester.tap(find.text('Salvar'));
    await tester.pump(const Duration(seconds: 15));
    expect(controller.text, 'Texto do usuário preservado');
    expect(clicks, 1);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump(const Duration(minutes: 3));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.tap(find.text('Salvar'));
    expect(clicks, 2);
    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
    AccountAccessController.instance
      ..owner = null
      ..policy = null
      ..loading = true;
  });
}
