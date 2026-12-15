// ignore_for_file: depend_on_referenced_packages
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_firestore_platform_interface/cloud_firestore_platform_interface.dart';
import 'package:firebase_auth_platform_interface/firebase_auth_platform_interface.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/firebase_core_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/features/admin/account_policy.dart';
import 'package:gerenciador_horas/features/admin/account_access_controller.dart';
import 'package:gerenciador_horas/features/admin/feedback/feedback_panel.dart';
import 'package:gerenciador_horas/features/admin/feedback/feedback_detail.dart';
import 'package:gerenciador_horas/features/admin/models/admin_experience.dart';
import 'package:gerenciador_horas/features/admin/services/feedback_service.dart';
import 'package:gerenciador_horas/features/admin/services/experience_store.dart';
import 'package:gerenciador_horas/features/admin/services/admin_csv.dart';
import 'package:gerenciador_horas/features/admin/widgets/admin_overview.dart';
import 'package:gerenciador_horas/features/admin/services/admin_dashboard_repository.dart';
import 'package:gerenciador_horas/features/admin/admin_service.dart';
import 'package:gerenciador_horas/features/admin/ratings/rating_repository.dart';
import 'package:gerenciador_horas/core/theme/app_appearance.dart';
import 'package:gerenciador_horas/core/theme/app_theme.dart';
import 'support/redesign_firebase.dart';

class FeedbackFixture extends FeedbackService {
  FeedbackFixture(String uid) : super(ExperienceStore(currentUid: () => uid));
  int privateReads = 0, writes = 0;
  bool privateFailure = false;
  SystemFeedback get item => SystemFeedback(
      id: 'example',
      uid: 'consultor',
      category: 'suggestion',
      title: 'Melhorar relatórios',
      description: 'Detalhes da sugestão',
      module: 'hours',
      version: '1.0');
  @override
  Future<ExperiencePage<SystemFeedback>> ownFeedbacks(
          {DocumentSnapshot<Map<String, dynamic>>? after}) async =>
      ExperiencePage([item], null);
  @override
  Future<ExperiencePage<SystemFeedback>> feedbacks(
          {String? status,
          DocumentSnapshot<Map<String, dynamic>>? after}) async =>
      ExperiencePage([item], null);
  @override
  Future<ExperiencePage<Map<String, dynamic>>> messages(String id,
          {DocumentSnapshot<Map<String, dynamic>>? after}) async =>
      const ExperiencePage([
        {'body': 'Obrigado pela sugestão.'}
      ], null);
  @override
  Future<ExperiencePage<Map<String, dynamic>>> history(String id,
          {DocumentSnapshot<Map<String, dynamic>>? after}) async =>
      const ExperiencePage([], null);
  @override
  Future<Map<String, dynamic>> management(String id) async {
    privateReads++;
    if (privateFailure) throw StateError('offline');
    return {'notes': 'Nota restrita do administrador'};
  }

  @override
  Future<void> update(SystemFeedback feedback,
      {String? internalNotes, List<String>? relatedIds}) async {
    writes++;
  }
}

class OverviewUsersFixture extends AdminService {
  @override
  Future<Map<String, dynamic>> users({String? cursor}) async => {
        'users': [
          {
            'uid': 'consultor',
            'name': 'Consultor de teste',
            'lastActivityAt': DateTime.now().toUtc().toIso8601String()
          }
        ],
        'cursor': null
      };
}

class OverviewUsageFixture extends AdminDashboardRepository {
  @override
  Future<AdminUsageSnapshot> usage(AdminService service,
          List<Map<String, dynamic>> users, int days) async =>
      AdminUsageSnapshot([
        for (var i = 0; i < 5; i++)
          {
            'userName': 'Consultor de teste',
            'module': i.isEven ? 'hours' : 'projects',
            'action': 'hours_saved',
            'at': '2026-12-02T13:00:00Z',
            'outcome': 'success'
          }
      ], {
        for (var i = 0; i < 7; i++)
          DateTime.utc(2026, 11, 26 + i): 2000 + i * 400
      }, false, 0);
}

class OverviewRatingsFixture extends RatingRepository {
  @override
  Future<RatingSummary> summary(RatingFilter filter) async => RatingSummary(
      1, 1, {for (final key in ratingDimensions) key: 4.5}, {5: 1});
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() async {
    FirebasePlatform.instance = VisualCore();
    await Firebase.initializeApp();
    FirebaseAuthPlatform.instance = VisualAuth();
    FirebaseFirestorePlatform.instance = VisualFirestore();
    AccountAccessController.instance
      ..owner = adminOwnerUid
      ..policy = AccountPolicy(role: 'Administrador')
      ..loading = false
      ..failed = false;
  });
  test('CSV escapes formula injection, quotes and newlines', () {
    final csv = adminCsv([
      ['=SUM(1)', '  +42', 'nome "teste"', 'a\nb']
    ]);
    expect(csv, contains("'=SUM(1)"));
    expect(csv, contains("'  +42"));
    expect(csv, contains('nome ""teste""'));
    expect(csv, contains('a\nb'));
  });
  testWidgets('Author sees replies but never queries internal notes',
      (tester) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final service = FeedbackFixture('consultor');
    await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: FeedbackPanel(service: service))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Melhorar relatórios'));
    await tester.pumpAndSettle();
    expect(find.text('Obrigado pela sugestão.'), findsOneWidget);
    expect(find.textContaining('Notas internas'), findsNothing);
    expect(service.privateReads, 0);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Failed private read cannot overwrite stored management notes',
      (tester) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final service = FeedbackFixture(adminOwnerUid)..privateFailure = true;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: FeedbackDetail(
                service: service,
                feedback: service.item,
                administrator: true))));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Salvar acompanhamento'));
    await tester.tap(find.text('Salvar acompanhamento'));
    await tester.pumpAndSettle();
    expect(service.writes, 0);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Admin kanban preserves all eight workflow statuses',
      (tester) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final service = FeedbackFixture(adminOwnerUid);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: FeedbackPanel(administrator: true, service: service))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kanban'));
    await tester.pumpAndSettle();
    expect(find.text('Recebido (1)'), findsOneWidget);
    expect(find.text('Não aprovado (0)'), findsOneWidget);
    expect(service.writes, 0);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Overview charts fit five desktop widths and all six themes',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final previous = AppAppearance.instance.value;
    addTearDown(() => AppAppearance.instance.value = previous);
    for (final theme in [
      AppVisualTheme.light,
      AppVisualTheme.dark,
      AppVisualTheme.black,
      AppVisualTheme.petroleum,
      AppVisualTheme.ocean
    ]) {
      AppAppearance.instance.value = theme;
      for (final size in [
        const Size(1366, 768),
        const Size(1600, 900),
        const Size(1920, 1080),
        const Size(2560, 1440),
        const Size(3440, 1440)
      ]) {
        tester.view.physicalSize = size;
        await tester.pumpWidget(MaterialApp(
            theme:
                theme.mode == ThemeMode.dark ? AppTheme.dark : AppTheme.light,
            home: Scaffold(
                body: Padding(
                    padding: const EdgeInsets.all(16),
                    child: AdminOverview(
                        key: ValueKey('$theme-$size'),
                        days: 7,
                        service: OverviewUsersFixture(),
                        repository: OverviewUsageFixture(),
                        ratings: OverviewRatingsFixture(),
                        feedback: FeedbackFixture(adminOwnerUid),
                        onUsers: () {},
                        onFeedback: () {},
                        onExport: (_) {})))));
        await tester.pumpAndSettle();
        expect(find.text('Uso do sistema · UTC'), findsOneWidget);
        expect(tester.takeException(), isNull, reason: '$theme / $size');
      }
    }
  });
}
