// ignore_for_file: depend_on_referenced_packages
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/firebase_core_platform_interface.dart';
import 'package:cloud_firestore_platform_interface/cloud_firestore_platform_interface.dart';
import 'package:gerenciador_horas/features/admin/account_access_controller.dart';
import 'package:gerenciador_horas/features/admin/account_policy.dart';
import 'package:gerenciador_horas/features/admin/models/admin_experience.dart';
import 'package:gerenciador_horas/features/admin/services/experience_store.dart';
import 'package:gerenciador_horas/features/admin/services/rating_session_service.dart';
import 'package:gerenciador_horas/features/admin/ratings/rating_dialog.dart';
import 'package:gerenciador_horas/features/admin/ratings/rating_labels.dart';
import 'package:gerenciador_horas/features/admin/ratings/rating_repository.dart';
import 'package:gerenciador_horas/features/admin/ratings/admin_ratings_screen.dart';
import 'support/redesign_firebase.dart';
import 'package:gerenciador_horas/core/theme/app_appearance.dart';
import 'package:gerenciador_horas/core/theme/app_theme.dart';

class RatingFixture extends RatingSessionService {
  RatingFixture(super.store);
  SystemRating? current;
  Completer<void>? pending;
  bool fail = false;
  int saves = 0;
  @override
  Future<SystemRating?> ownRating() async => current;
  @override
  Future<void> saveRating(SystemRating rating) async {
    saves++;
    if (pending != null) await pending!.future;
    if (fail) throw StateError('fixture');
    current = rating;
  }
}

class RepositoryFixture extends RatingRepository {
  RepositoryFixture(ExperienceStore superStore) : super(store: superStore);
  int loads = 0;
  RatingFilter? received;
  @override
  Future<ExperiencePage<SystemRating>> list(RatingFilter filter,
      {dynamic after}) async {
    loads++;
    received = filter;
    return ExperiencePage([], null);
  }

  @override
  Future<Map<String, String>> identities(Iterable<String> ids) async => {};
  @override
  Future<RatingSummary> summary(RatingFilter filter) async =>
      const RatingSummary(0, 10, {}, {});
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late String? uid;
  late ExperienceStore store;
  setUp(() async {
    FirebasePlatform.instance = VisualCore();
    await Firebase.initializeApp();
    FirebaseFirestorePlatform.instance = VisualFirestore();
    uid = 'consultor';
    store = ExperienceStore(currentUid: () => uid);
    AccountAccessController.instance
      ..owner = adminOwnerUid
      ..loading = false
      ..failed = false
      ..policy = AccountPolicy(role: 'Administrador');
  });

  test('Participation unavailable for missing or inconsistent denominator', () {
    expect(const RatingSummary(0, 0, {}, {}).participation, isNull);
    expect(const RatingSummary(2, 1, {}, {}).participation, isNull);
    expect(const RatingSummary(2, 4, {}, {}).participation, 50);
    expect(ratingClassification(0), 'Não avaliado');
    expect(ratingClassification(5), 'Excelente');
  });

  testWidgets('All seven criteria required; existing rating can update',
      (tester) async {
    tester.view.physicalSize = const Size(1000, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final service = RatingFixture(store);
    await tester.pumpWidget(MaterialApp(home: RatingDialog(service: service)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enviar avaliação'));
    await tester.pump();
    expect(service.saves, 0);
    expect(
        find.text('Avalie os sete critérios antes de salvar.'), findsOneWidget);
    for (final label in ratingLabels.values) {
      await tester.ensureVisible(find.byTooltip('$label: 4 de 5'));
      await tester.tap(find.byTooltip('$label: 4 de 5'));
    }
    await tester.tap(find.text('Enviar avaliação'));
    await tester.pumpAndSettle();
    expect(service.saves, 1);
    expect(service.current!.scores.values.every((v) => v == 4), isTrue);
    await tester.tap(find.text('Atualizar avaliação'));
    await tester.pumpAndSettle();
    expect(service.current!.revision, 1);
    expect(service.saves, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Failed save preserves comment and prevents blind repeated send',
      (tester) async {
    final service = RatingFixture(store)..fail = true;
    service.current = SystemRating(
        uid: 'consultor',
        scores: {for (final key in ratingDimensions) key: 5},
        version: 'fixture',
        revision: 3,
        comment: 'Manter meu texto');
    await tester.pumpWidget(MaterialApp(home: RatingDialog(service: service)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Atualizar avaliação'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byType(TextField), 150,
        scrollable: find.byType(Scrollable).first);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'Manter meu texto');
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull);
    expect(service.saves, 1);
  });

  testWidgets(
      'Pending save blocks duplicate clicks and account switch blocks stale form',
      (tester) async {
    final service = RatingFixture(store)..pending = Completer<void>();
    service.current = SystemRating(
        uid: 'consultor',
        scores: {for (final key in ratingDimensions) key: 5},
        version: 'fixture');
    await tester.pumpWidget(MaterialApp(home: RatingDialog(service: service)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enviar avaliação'));
    await tester.pump();
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull);
    uid = 'other';
    AccountAccessController.instance.notifyListeners();
    await tester.pump();
    expect(
        find.text('A conta mudou. Feche e reabra esta tela.'), findsOneWidget);
    service.pending!.complete();
    await tester.pumpAndSettle();
    expect(service.saves, 1);
  });

  testWidgets(
      'Admin filter applied only by explicit button; empty mean never zero',
      (tester) async {
    final repo = RepositoryFixture(store);
    await tester
        .pumpWidget(MaterialApp(home: AdminRatingsScreen(repository: repo)));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'release-test');
    await tester.pump();
    expect(repo.loads, 1);
    await tester.tap(find.text('Aplicar filtros'));
    await tester.pumpAndSettle();
    expect(repo.received!.version, 'release-test');
    expect(find.textContaining('Não avaliado'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Non-administrator cannot request ratings', (tester) async {
    AccountAccessController.instance.policy = AccountPolicy();
    final repo = RepositoryFixture(store);
    await tester
        .pumpWidget(MaterialApp(home: AdminRatingsScreen(repository: repo)));
    await tester.pumpAndSettle();
    expect(repo.loads, 0);
    expect(find.text('Acesso exclusivo do administrador.'), findsOneWidget);
  });

  testWidgets('Rating form fits narrow light and dark screens', (tester) async {
    tester.view.physicalSize = const Size(390, 700);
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
      await tester.pumpWidget(MaterialApp(
          theme: theme.mode == ThemeMode.dark ? AppTheme.dark : AppTheme.light,
          home: RatingDialog(
              key: ValueKey(theme), service: RatingFixture(store))));
      await tester.pumpAndSettle();
      expect(find.text('Enviar avaliação'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
