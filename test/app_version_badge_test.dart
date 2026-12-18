import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/shared/widgets/app_version_badge.dart';

void main() {
  testWidgets(
      'activated local V01 replaces the web label and clears when stopped',
      (tester) async {
    var running = true;
    Future<Map<String, dynamic>> probe() async => running
        ? {
            'status': 200,
            'data': {
              'status': 'ok',
              'service': 'gerenciador-horas-edesk',
              'mode': 'local',
              'integrationPackageVersion': 'beta-pilot-1',
              'integrationPackageNumber': '1',
              'integrationDisplayVersion': 'V01'
            }
          }
        : {'error': 'connection'};
    await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: AppVersionBadge(localProbe: probe))));
    await tester.pumpAndSettle();
    expect(find.text('V01'), findsOneWidget);
    expect(
        find.byWidgetPredicate((w) =>
            w is Tooltip &&
            w.message!.contains('Integração local: V01 (pacote 1)')),
        findsOneWidget);
    running = false;
    await tester.pump(const Duration(seconds: 15));
    await tester.pumpAndSettle();
    expect(find.text('V02'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets(
      'cloud or unknown service cannot claim an activated local version',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: AppVersionBadge(
                localProbe: () async => {
                      'status': 200,
                      'data': {
                        'status': 'ok',
                        'service': 'gerenciador-horas-edesk',
                        'mode': 'cloud',
                        'integrationPackageVersion': '1',
                        'integrationDisplayVersion': 'V01'
                      }
                    }))));
    await tester.pumpAndSettle();
    expect(find.text('V02'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('badge reports running build rather than remote latest release',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: AppVersionBadge(
                displayVersion: 'V02',
                version: '2.4.1',
                buildNumber: '9',
                release: 'installed-release'))));
    expect(find.text('V02'), findsOneWidget);
    expect(
        find.byTooltip('Versão em uso: 2.4.1+9\nPublicação: installed-release'),
        findsOneWidget);
  });
}
