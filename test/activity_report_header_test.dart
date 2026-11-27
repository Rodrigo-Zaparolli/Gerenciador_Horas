import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/features/project_emails/email_document.dart';
import 'package:gerenciador_horas/features/project_emails/email_body_preview.dart';
import 'package:gerenciador_horas/features/project_emails/activity_report_header.dart';

void main() {
  test(
      'Outlook report has a two-column table, divider and embedded original logo',
      () {
    final logo =
        File('assets/images/email_report_cyncly.png').readAsBytesSync();
    final eml = utf8.decode(buildEmailDraft(
        subject: 'Solicitacao',
        body: 'Prezado Cliente,\n$activityReportTitle\nData: 26/11/2026',
        contacts: [
          EmailContact(email: 'cliente@example.com', destination: 'Para')
        ],
        activityReportLogo: logo));
    final part = RegExp(
            r'Content-Type: text/html; charset=UTF-8\r\nContent-Transfer-Encoding: base64\r\n\r\n([A-Za-z0-9+/=\r\n]+)')
        .firstMatch(eml)!;
    final html =
        utf8.decode(base64Decode(part[1]!.replaceAll(RegExp(r'\s'), '')));
    expect(html, contains('border-right:1px solid'));
    expect(html, contains('alt="Cyncly" width="138" height="39"'));
    expect(html, contains('_report@gerenciador-horas'));
    expect(activityReportTitle.allMatches(html).length, 1);
    expect(eml, contains('filename="cyncly-report.png"'));
    expect(eml, contains(base64Encode(logo).substring(0, 76)));
  });
  testWidgets('Header stays between introduction and editable report data',
      (tester) async {
    final body =
        'Prezado Cliente,\n$activityReportTitle\nData: 26/11/2026\nAtividades Realizadas:\n- Testes';
    final controller = TextEditingController(text: body);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: EmailBodyPreview(
                    body: body, controller: controller, reviewPlugin: true)))));
    await tester.pumpAndSettle();
    expect(find.byType(ActivityReportHeader), findsOneWidget);
    expect(find.text(activityReportTitle), findsOneWidget);
    expect(controller.text, body);
    await tester.enterText(find.byKey(const ValueKey('email-inline-body-1')),
        '\nData: 27/11/2026\n- Backup');
    await tester.pump();
    expect(controller.text,
        'Prezado Cliente,\n$activityReportTitle\nData: 27/11/2026\n- Backup');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });
}
