import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/core/platform/local_user_state.dart';
import 'package:gerenciador_horas/domain/models/project_model.dart';
import 'package:gerenciador_horas/features/project_emails/project_email_modal.dart';
import 'package:gerenciador_horas/features/project_emails/email_recipient_fields.dart';
import 'project_email_modal_test.dart' show MemoryEmailStore;

void main() {
  setUp(() => LocalUserState.memory = {});
  tearDown(() => LocalUserState.memory = null);
  for(final restore in [false, true]) {
    testWidgets('Plugin generates with manual addresses and no workbook: restored=$restore', (tester) async {
      tester.view.physicalSize = const Size(1600,1100);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize); addTearDown(tester.view.resetDevicePixelRatio);
      final store = MemoryEmailStore();
      store.drafts['owner-a/2266963/pluginClosure'] = {
        'subject': '2266963 - Implantacao Plugin', 'body': 'Relatorio revisado pelo consultor.',
        if(restore) 'recipientSelectionManual': true,
        'contacts': restore ? [
          {'email':'cliente@example.com','destination':'Para','group':'Cliente'},
          {'email':'gestor@example.com','destination':'Cc','group':'Cyncly'}
        ] : [],
      };
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: ProjectEmailModal(
        project: ProjectModel.fromJson({'id':'2266963','client':'PROMAD','serviceType':'Enterprise'}), store: store))));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Encerramento Plugin').first); await tester.pumpAndSettle();
      expect(tester.widget<EmailRecipientFields>(find.byType(EmailRecipientFields)).allowedEmails, isNull);
      if(!restore) {
        await tester.enterText(find.byKey(const ValueKey('recipient-input-Para')), 'cliente@example.com');
        await tester.enterText(find.byKey(const ValueKey('recipient-input-Cc')), 'gestor@example.com');
      }
      await tester.tap(find.text('Gerar e-mail para Outlook')); await tester.pumpAndSettle();
      expect(find.text('Gerar rascunho para Outlook?'), findsOneWidget);
      final contacts = tester.widget<EmailRecipientFields>(find.byType(EmailRecipientFields)).contacts;
      expect(contacts.singleWhere((c)=>c.destination=='Para').email, 'cliente@example.com');
      expect(contacts.singleWhere((c)=>c.destination=='Cc').email, 'gestor@example.com');
      expect(find.text('O e-mail ainda nao foi gerado'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
