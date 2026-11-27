import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/features/project_emails/email_body_preview.dart';
import 'package:gerenciador_horas/features/project_emails/email_document.dart';
import 'package:gerenciador_horas/features/project_emails/email_workbook.dart';
import 'products_image_field_test.dart' show png;

void main() {
  testWidgets('Tab indents the body instead of leaving the editor',
      (tester) async {
    final controller = TextEditingController(text: 'Resumo:\n');
    var changes = 0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: EmailBodyPreview(
                body: controller.text,
                controller: controller,
                onChanged: () => changes++))));
    final field = find.byKey(const ValueKey('email-inline-body-0'));
    await tester.tap(field);
    await tester.pump();
    tester.widget<TextField>(field).controller!.selection =
        TextSelection.collapsed(offset: controller.text.length);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(controller.text, 'Resumo:\n\t');
    expect(changes, greaterThan(0));
    expect(emailBodyHtml(controller.text),
        contains('<br>&nbsp;&nbsp;&nbsp;&nbsp;'));
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });

  testWidgets('Products image is left aligned in editable and readonly body',
      (tester) async {
    for (final editable in [false, true]) {
      final controller =
          TextEditingController(text: 'Produtos:\n$productsImageMarker\nFim');
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: EmailBodyPreview(
                  body: controller.text,
                  productsImage: png,
                  controller: editable ? controller : null))));
      await tester.pumpAndSettle();
      final image = find.byKey(const ValueKey('email-products-image-preview'));
      expect(tester.widget<Image>(image).alignment, Alignment.centerLeft);
      expect(tester.getTopLeft(image).dx, 0);
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
    }
  });

  test('Internal email uses G18, never the technical phone in H18', () {
    for (final enterprise in [false, true]) {
      final rows = List.generate(48, (_) => List.filled(8, ''));
      rows[15][4] = 'CLIENTE';
      rows[16][4] = 'Propriet\u00e1rio';
      rows[16][5] = 'Cliente';
      rows[16][6] = 'cliente@example.com';
      rows[17][4] = 'Respons\u00e1vel T\u00e9cnico';
      rows[17][5] = 'Tecnico';
      rows[17][6] = 'tecnico@example.com';
      rows[17][7] = '(54) 99999-1111';
      rows[18][4] = 'Participante adicional 01';
      rows[18][6] = 'outro@example.com';
      final data = parseEmailWorkbookRows(rows,
          professionalInternal: !enterprise, enterpriseInternal: enterprise);
      expect(data.fields['email_tecnico'], 'tecnico@example.com');
      rows[17][6] = '';
      final missing = parseEmailWorkbookRows(rows,
          professionalInternal: !enterprise, enterpriseInternal: enterprise);
      expect(missing.fields['email_tecnico'], '');
    }
  });
}
