import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/shared/widgets/app_version_badge.dart';

void main() {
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
