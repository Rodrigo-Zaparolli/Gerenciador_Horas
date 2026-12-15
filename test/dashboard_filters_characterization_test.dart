// ignore_for_file: depend_on_referenced_packages
// Characterization tests for the dashboard's personal filters: how they are
// restored from LocalUserState, persisted after changes, and reset. They pin
// today's behavior so the filter state can be moved out of the screen's State
// safely. In-memory Firebase only: no network, and any write would fail.
import 'package:cloud_firestore_platform_interface/cloud_firestore_platform_interface.dart';
import 'package:firebase_auth_platform_interface/firebase_auth_platform_interface.dart';
import 'package:firebase_core/firebase_core.dart' show Firebase;
import 'package:firebase_core_platform_interface/firebase_core_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/core/platform/local_user_state.dart';
import 'package:gerenciador_horas/data/services/time_log_store.dart';
import 'package:gerenciador_horas/data/services/user_cache.dart';
import 'package:gerenciador_horas/features/dashboard/dashboard_screen.dart';

import 'support/redesign_firebase.dart';

const _uid = 'visual-fixture';
const _feature = 'filters.dashboard';

const _defaults = <String, dynamic>{
  'service': null,
  'start': null,
  'end': null,
  'group': true,
  'priority': false,
  'active': true,
  'status': null,
  'onlyActiveCard': true,
  'allProjectsCard': false,
  'advancedService': null,
  'shift': 'Todos',
  'date': null,
};

// Layout overflows are unrelated to what is pinned here and depend on the test
// font, so they are ignored; any other error still fails the test.
void _ignoreOverflows() {
  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    if (details.exceptionAsString().contains('overflowed')) return;
    previous?.call(details);
  };
}

Future<void> _openDashboard(WidgetTester tester) async {
  _ignoreOverflows();
  tester.view.physicalSize = const Size(1600, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    home: DashboardScreen(
      selectedIndex: 0,
      onSelectTab: (_) {},
      workFormats: const [],
      timeLogStore: TimeLogStore(),
    ),
  ));
  await tester.pumpAndSettle(const Duration(milliseconds: 200));
}

Map<String, dynamic> _stored() =>
    Map<String, dynamic>.from(LocalUserState.read(_uid, _feature) ?? {});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late VisualFirestore database;

  setUpAll(() async {
    FirebasePlatform.instance = VisualCore();
    FirebaseAuthPlatform.instance = VisualAuth();
    database = VisualFirestore()..seed();
    FirebaseFirestorePlatform.instance = database;
    await Firebase.initializeApp();
    for (final name in ['Segoe UI', 'Roboto', 'Ahem']) {
      await (FontLoader(name)
            ..addFont(rootBundle.load('assets/fonts/Roboto-Regular.ttf')))
          .load();
    }
    await (FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
        .load();
  });

  setUp(() {
    LocalUserState.memory = {};
    UserCache()
      ..carregado = true
      ..userName = 'Consultor de teste';
    database.writes = 0;
  });

  tearDown(() {
    UserCache().limparCache();
    LocalUserState.memory = null;
  });

  testWidgets('first open persists the default filters', (tester) async {
    await _openDashboard(tester);

    expect(_stored(), _defaults);
    expect(database.writes, 0);
  });

  testWidgets('restores saved filters and keeps them unchanged on open',
      (tester) async {
    LocalUserState.write(_uid, _feature, {
      ..._defaults,
      'group': false,
      'priority': true,
      'onlyActiveCard': false,
      'allProjectsCard': true,
      'shift': 'Tarde',
      'start': '2026-11-01T00:00:00.000',
      'end': '2026-11-30T00:00:00.000',
    });

    await _openDashboard(tester);

    final stored = _stored();
    expect(stored['group'], false);
    expect(stored['priority'], true);
    expect(stored['onlyActiveCard'], false);
    expect(stored['allProjectsCard'], true);
    expect(stored['shift'], 'Tarde');
    expect(stored['start'], '2026-11-01T00:00:00.000');
    expect(stored['end'], '2026-11-30T00:00:00.000');
    // The date range is shown in the filter fields.
    expect(find.text('01/11/2026'), findsWidgets);
    expect(find.text('30/11/2026'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('invalid saved values fall back to the defaults once anything changes',
      (tester) async {
    LocalUserState.write(_uid, _feature, {
      'service': 42,
      'start': 'não é data',
      'end': 7,
      'group': 'sim',
      'priority': 'não',
      'active': null,
      'status': 'Status que não existe',
      'onlyActiveCard': 1,
      'allProjectsCard': 'x',
      'advancedService': false,
      'shift': 'Noite',
      'date': 'ontem',
    });

    await _openDashboard(tester);
    // Opening does not rewrite storage: the raw values stay until a change.
    expect(_stored()['service'], 42);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('PROJETOS').first);
    await tester.pumpAndSettle(const Duration(milliseconds: 200));

    // Every invalid field was already read as its default; only the tapped
    // card differs from the defaults.
    expect(_stored(), {
      ..._defaults,
      'onlyActiveCard': false,
      'allProjectsCard': true,
    });
    expect(tester.takeException(), isNull);
  });

  testWidgets('choosing a card filter is persisted', (tester) async {
    await _openDashboard(tester);
    expect(_stored()['allProjectsCard'], false);

    await tester.tap(find.text('PROJETOS').first);
    await tester.pumpAndSettle(const Duration(milliseconds: 200));

    expect(_stored()['allProjectsCard'], true);
    expect(_stored()['onlyActiveCard'], false);
    expect(database.writes, 0);
  });

  testWidgets('Limpar filtros resets the persisted filters', (tester) async {
    LocalUserState.write(_uid, _feature, {
      ..._defaults,
      'group': false,
      'priority': true,
      'onlyActiveCard': false,
      'allProjectsCard': true,
      'start': '2026-11-01T00:00:00.000',
    });
    await _openDashboard(tester);
    expect(_stored()['group'], false);

    await tester.ensureVisible(find.text('Limpar filtros'));
    await tester.tap(find.text('Limpar filtros'));
    await tester.pumpAndSettle(const Duration(milliseconds: 200));

    expect(_stored(), _defaults);
    expect(tester.takeException(), isNull);
  });
  testWidgets('card selection survives disposing and reopening the dashboard',
      (tester) async {
    await _openDashboard(tester);
    await tester.tap(find.text('PROJETOS').first);
    await tester.pumpAndSettle(const Duration(milliseconds: 200));
    expect(_stored()['allProjectsCard'], true);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await _openDashboard(tester);
    expect(_stored()['allProjectsCard'], true);
    expect(_stored()['onlyActiveCard'], false);
    expect(database.writes, 0);
    expect(tester.takeException(), isNull);
  });

}
