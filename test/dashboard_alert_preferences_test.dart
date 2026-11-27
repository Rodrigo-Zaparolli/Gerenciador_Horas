import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/core/platform/local_user_state.dart';
import 'package:gerenciador_horas/data/services/dashboard_alert_preferences_store.dart';
import 'package:gerenciador_horas/domain/models/dashboard_alert_preferences.dart';
import 'package:gerenciador_horas/features/dashboard/dialogs/dashboard_alert_preferences_dialog.dart';

void main() {
  setUp(() => LocalUserState.memory = {});
  tearDown(() => LocalUserState.memory = null);

  test('defaults preserve alerts and categories filter independently', () {
    expect(DashboardAlertPreferences.fromJson(null).active, isTrue);
    const value = DashboardAlertPreferences(overdue: false, comments: false);
    expect(value.allowsDeadline(-1), isFalse);
    expect(value.allowsDeadline(0), isTrue);
    expect(DashboardAlertPreferences.fromJson(value.toJson()).comments, isFalse);
    expect(const DashboardAlertPreferences(enabled: false).allowsDeadline(1), isFalse);
  });

  test('save is isolated by account and cloud failure retains local choice', () async {
    final store = DashboardAlertPreferencesStore('a',
        isCurrentAccount: () => true,
        writeRemote: (_) async => throw StateError('offline'));
    expect(await store.save(const DashboardAlertPreferences(enabled: false)), isFalse);
    expect(store.readLocal().enabled, isFalse);
    expect(DashboardAlertPreferencesStore('b').readLocal().enabled, isTrue);
  });

  test('changed account cannot save preferences', () async {
    var writes = 0;
    final store = DashboardAlertPreferencesStore('a',
        isCurrentAccount: () => false,
        writeRemote: (_) async { writes++; });
    await expectLater(store.save(const DashboardAlertPreferences()), throwsStateError);
    expect(writes, 0);
    expect(LocalUserState.memory, isEmpty);
  });

  test('remote load reads flags without writing project data', () async {
    final store = DashboardAlertPreferencesStore('a',
        isCurrentAccount: () => true,
        readRemote: () async => {'enabled': true, 'comments': false});
    expect((await store.load()).comments, isFalse);
    expect(LocalUserState.memory, isEmpty);
  });

  testWidgets('dialog saves selection and permits disabling central', (tester) async {
    DashboardAlertPreferences? result;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) =>
      TextButton(onPressed: () async {
        result = await DashboardAlertPreferencesDialog.show(context,
          const DashboardAlertPreferences());
      }, child: const Text('Open')))));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('alerts-enabled')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(result?.enabled, isFalse);
    expect(result?.comments, isTrue);
  });
}
