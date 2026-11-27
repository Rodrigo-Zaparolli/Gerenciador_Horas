import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/data/services/project_update_service.dart';
import 'package:gerenciador_horas/features/dashboard/dialogs/external_comment_date_dialog.dart';

void main() {
  test('external confirmation resets deadline without replacing a newer send', () {
    final external = ProjectUpdateService.externalCommentFields(DateTime(2026, 11, 23));
    final old = {'id': 'old', ...ProjectUpdateService.confirmedCommentFields(DateTime(2026, 11, 1))};
    final latest = ProjectUpdateService.latestSent([old, external]);
    expect(latest!.date, DateTime(2026, 11, 23));
    expect(ProjectUpdateService.isDue(latest.date, DateTime(2026, 11, 23)), isFalse);
    expect(ProjectUpdateService.nextUpdate(latest.date), DateTime(2026, 12, 7));
    expect(external['registroExterno'], isTrue);
    final newer = ProjectUpdateService.confirmedCommentFields(DateTime(2026, 11, 24));
    expect(ProjectUpdateService.latestSent([newer, external])!.date, DateTime(2026, 11, 24));
  });

  testWidgets('date dialog identifies project before saving', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: ExternalCommentDateDialog(projectId: '2266963'))));
    expect(find.text('Solicitação 2266963'), findsOneWidget);
    expect(find.text('Registrar data'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
