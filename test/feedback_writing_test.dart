// ignore_for_file: depend_on_referenced_packages
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/firebase_core_platform_interface.dart';
import 'package:cloud_firestore_platform_interface/cloud_firestore_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/features/admin/feedback/feedback_panel.dart';
import 'package:gerenciador_horas/features/admin/models/admin_experience.dart';
import 'package:gerenciador_horas/features/admin/services/experience_store.dart';
import 'package:gerenciador_horas/features/admin/services/feedback_service.dart';
import 'support/redesign_firebase.dart';

class _Service extends FeedbackService {
  _Service() : super(ExperienceStore(currentUid: () => 'consultor'));
  @override
  String newId() => 'draft';
  @override
  Future<ExperiencePage<SystemFeedback>> ownFeedbacks(
          {DocumentSnapshot<Map<String, dynamic>>? after}) async =>
      const ExperiencePage([], null);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() async {
    FirebasePlatform.instance = VisualCore();
    await Firebase.initializeApp();
    FirebaseFirestorePlatform.instance = VisualFirestore();
  });
  for (final size in [const Size(1200, 800), const Size(390, 750)]) {
    testWidgets('consultant can write immediately at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
        body: FeedbackPanel(service: _Service()),
      )));
      await tester.pumpAndSettle();
      expect(find.text('Escreva sua sugestão ou feedback'), findsOneWidget);
      final fields = find.byType(TextFormField);
      expect(fields, findsNWidgets(3));
      await tester.enterText(fields.at(0), 'Melhorar o sistema');
      await tester.enterText(fields.at(1), 'Minha sugestão escrita aqui.');
      expect(find.text('Minha sugestão escrita aqui.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
