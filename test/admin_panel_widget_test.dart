// ignore_for_file: depend_on_referenced_packages
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/firebase_core_platform_interface.dart';
import 'package:firebase_auth_platform_interface/firebase_auth_platform_interface.dart';
import 'package:cloud_firestore_platform_interface/cloud_firestore_platform_interface.dart';
import 'package:gerenciador_horas/features/admin/admin_screen.dart';
import 'package:gerenciador_horas/features/admin/admin_service.dart';
import 'package:gerenciador_horas/features/admin/account_policy.dart';
import 'package:gerenciador_horas/features/admin/account_access_controller.dart';
import 'support/redesign_firebase.dart';

class FixtureAdmin extends AdminService {
  int loads = 0, saves = 0;
  @override
  Future<Map<String, dynamic>> users({String? cursor}) async {
    loads++;
    return {
      'users': [
        {
          'uid': 'consultor',
          'name': 'Consultor teste',
          'email': 'test@example.invalid',
          'createdAt': '2026-11-01T12:00:00Z',
          'lastActivityAt': DateTime.now().toUtc().toIso8601String(),
          'policy': AccountPolicy().toMap()
        }
      ],
      'cursor': null
    };
  }

  @override
  Future<Map<String, dynamic>> activity(String uid, DateTime from, DateTime to,
          {String? cursor}) async =>
      {
        'events': [
          {
            'action': 'hours_saved',
            'module': 'hours',
            'source': 'app',
            'outcome': 'success',
            'at': DateTime.now().toIso8601String()
          }
        ],
        'cursor': null
      };
  @override
  Future<Map<String, dynamic>> save(
      String uid, Map<String, dynamic> policy) async {
    saves++;
    return {
      'policy': {...policy, 'revision': 1}
    };
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() async {
    FirebasePlatform.instance = VisualCore();
    await Firebase.initializeApp();
    FirebaseAuthPlatform.instance = VisualAuth();
    FirebaseFirestorePlatform.instance = VisualFirestore();
    final access = AccountAccessController.instance;
    access.loading = false;
    access.failed = false;
    access.owner = adminOwnerUid;
    access.policy = AccountPolicy(role: 'Administrador');
  });
  testWidgets('Admin lists real service results, opens access and usage tabs',
      (tester) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final service = FixtureAdmin();
    await tester.pumpWidget(MaterialApp(home: AdminScreen(service: service)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Usuários e atividades'));
    await tester.pumpAndSettle();
    expect(find.text('Consultor teste'), findsOneWidget);
    expect(service.loads, 2);
    expect(find.byIcon(Icons.person_remove_outlined), findsNothing);
    await tester.tap(find.widgetWithText(TextButton, 'Perfil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Acessos e recursos'));
    await tester.pumpAndSettle();
    expect(find.text('Projetos e trabalhos'), findsOneWidget);
    expect(find.text('Somente consultas'), findsNothing);
    await tester.tap(find.text('Atividade'));
    await tester.pumpAndSettle();
    expect(find.text('Apontamento salvo'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Consultant cannot load administrative registry', (tester) async {
    AccountAccessController.instance.policy = AccountPolicy();
    final service = FixtureAdmin();
    await tester.pumpWidget(MaterialApp(home: AdminScreen(service: service)));
    await tester.pumpAndSettle();
    expect(service.loads, 0);
    expect(find.text('Acesso exclusivo de administradores.'), findsOneWidget);
  });
}
