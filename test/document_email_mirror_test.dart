import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/core/platform/local_user_state.dart';
import 'package:gerenciador_horas/domain/models/project_model.dart';
import 'package:gerenciador_horas/features/projects/dialogs/spreadsheet_mirror.dart';
import 'package:gerenciador_horas/features/projects/dialogs/project_documents_dialog.dart';
import 'package:gerenciador_horas/features/project_emails/email_workbook_mirror.dart';
import 'package:gerenciador_horas/features/project_emails/email_workbook.dart';
import 'package:gerenciador_horas/features/project_emails/email_document.dart';
import 'package:gerenciador_horas/features/project_emails/project_email_modal.dart';
import 'package:gerenciador_horas/features/project_emails/email_body_preview.dart';
import 'project_email_modal_test.dart' show MemoryEmailStore;

void main() {
  setUp(() => LocalUserState.memory = {});
  tearDown(() => LocalUserState.memory = null);
  test('email data preserves recipient roles, isolation, profile and revision', () {
    final data = EmailWorkbookData({'sistema': 'Meu sistema'}, [], externalRecipients: [
      EmailContact(role: 'Propriet\u00e1rio', email: 'cliente@example.com', destination: 'Para')
    ]);
    EmailWorkbookMirror.save('a', 'p', 'file', data, professional: true, enterprise: false, revision: 'r1');
    final restored = EmailWorkbookMirror.read('a', 'p', 'file', professional: true, enterprise: false, revision: 'r1')!;
    expect(restored.externalRecipients.single.destination, 'Para');
    restored.externalRecipients.single.email = 'modified@example.com';
    expect(EmailWorkbookMirror.read('a', 'p', 'file', professional: true, enterprise: false)!.externalRecipients.single.email, 'cliente@example.com');
    expect(EmailWorkbookMirror.read('b', 'p', 'file', professional: true, enterprise: false), isNull);
    expect(EmailWorkbookMirror.read('a', 'p', 'file', professional: false, enterprise: true), isNull);
    expect(EmailWorkbookMirror.read('a', 'p', 'file', professional: true, enterprise: false, revision: 'r2'), isNull);
  });
  testWidgets('document opens saved mirror without Excel; Reload reads source', (tester) async {
    tester.view.physicalSize = const Size(1400, 900); tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize); addTearDown(tester.view.resetDevicePixelRatio);
    final snapshot = {'revision': 'r1', 'columns': [], 'rows': [], 'fields': []};
    SpreadsheetMirror.save('a', 'p', 'file', 'document|timeline|Enterprise', snapshot);
    var reads = 0;
    await tester.pumpWidget(MaterialApp(home: ProjectDocumentsDialog(
      project: ProjectModel.fromJson({'id': 'p', 'excelLink': 'file', 'serviceType': 'Enterprise'}),
      uidProvider: () => 'a', useMirror: true,
      transport: (args) async { reads++; return snapshot; },
    )));
    await tester.pumpAndSettle();
    expect(reads, 0);
    expect(find.textContaining('Espelho salvo neste dispositivo'), findsOneWidget);
    await tester.tap(find.text('Recarregar'));
    await tester.pumpAndSettle();
    expect(reads, 1);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('email automatic import uses parsed mirror without opening workbook', (tester) async {
    tester.view.physicalSize = const Size(1440, 1000); tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize); addTearDown(tester.view.resetDevicePixelRatio);
    EmailWorkbookMirror.save('owner-a', 'p', 'file', EmailWorkbookData({'sistema': 'Sistema do espelho'}, []), professional: true, enterprise: false);
    var reads = 0;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: ProjectEmailModal(
      project: ProjectModel.fromJson({'id': 'p', 'client': 'Cliente', 'excelLink': 'file', 'serviceType': 'Professional'}),
      store: MemoryEmailStore(), useMirror: true,
      workbookLoader: () async { reads++; throw StateError('Workbook must not be opened'); },
    ))));
    await tester.pumpAndSettle();
    expect(reads, 0);
    expect(find.byType(EmailBodyPreview), findsOneWidget);
    expect(find.textContaining('Espelho salvo neste dispositivo'), findsWidgets);
    await tester.ensureVisible(find.text('Carregar dados da planilha'));
    await tester.tap(find.text('Carregar dados da planilha'));
    await tester.pumpAndSettle();
    expect(reads, 1);
    await tester.pumpWidget(const SizedBox());
  });
}
