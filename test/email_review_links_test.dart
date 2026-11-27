import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/features/project_emails/email_document.dart';
import 'package:gerenciador_horas/features/project_emails/email_body_preview.dart';

void main() {
  testWidgets(
      'Plugin activities and dates are highlighted without changing exported text',
      (tester) async {
    const text =
        'Data: 26/11/2026\nAtividades Realizadas:\n- Testes\n- Backup\nConfirmar ate dia 03/12/2026.\nhttps://portal.promob.com/';
    final controller = TextEditingController(text: text);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: EmailBodyPreview(
                    body: text, controller: controller, reviewPlugin: true)))));
    final finder = find.byKey(const ValueKey('email-inline-body-0'));
    final editor = tester.widget<TextField>(finder).controller!;
    final span = editor.buildTextSpan(
        context: tester.element(finder), withComposing: false);
    final marked = span.children!
        .whereType<TextSpan>()
        .where((s) => s.style?.backgroundColor != null)
        .map((s) => s.text)
        .toList();
    expect(marked,
        containsAll(['26/11/2026', '- Testes', '- Backup', '03/12/2026']));
    expect(controller.text, text);
    final link = tester.widget<TextButton>(
        find.byKey(const ValueKey('email-link-https://portal.promob.com/')));
    expect(link.onPressed, isNotNull);
    expect(emailBodyHtml(text),
        contains('<a href="https://portal.promob.com/">Portal Promob</a>'));
    expect(emailBodyHtml(text), isNot(contains('background-color')));
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });
  test('External closure uses all three named clickable support channels', () {
    for (final enterprise in [false, true]) {
      final body = defaultEmailBody(ProjectEmailKind.finalization,
          professional: !enterprise, enterprise: enterprise);
      expect(body, isNot(contains('360043401013')));
      final html = emailBodyHtml(body);
      for (final entry in promobSupportLinkLabels.entries
          .where((e) => e.key != 'https://portal.promob.com/')) {
        expect(html, contains('href="${entry.key}"'));
        expect(html, contains(entry.value));
      }
    }
    const old =
        'Texto editado\nD\u00favidas em rela\u00e7\u00e3o \u00e0 abertura de solicita\u00e7\u00f5es podem ser consultadas na p\u00e1gina do suporte:\nhttps://suporte.promob.com/hc/pt-br/articles/360043401013-Portal-Como-cadastrar-responder-e-gerenciar-solicita%C3%A7%C3%B5es\nAtt,';
    expect(updateExternalSupportChannels(old),
        'Texto editado\n$externalSupportChannels\nAtt,');
  });
}
