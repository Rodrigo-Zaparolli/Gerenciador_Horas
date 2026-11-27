import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/features/project_emails/email_document.dart';
import 'package:gerenciador_horas/features/project_emails/project_email_modal.dart';
import 'package:gerenciador_horas/features/project_emails/email_body_preview.dart';
import 'package:gerenciador_horas/domain/models/project_model.dart';
import 'package:gerenciador_horas/data/services/user_cache.dart';
import 'package:gerenciador_horas/core/platform/local_user_state.dart';
import 'project_email_modal_test.dart' show MemoryEmailStore;

void main() {
  setUp(() { LocalUserState.memory = {}; UserCache().userName = 'Consultor conectado'; });
  tearDown(() { LocalUserState.memory = null; UserCache().limparCache(); });
  test('Plugin closure dates use seven calendar days across year boundary', () {
    final fields = pluginClosureDefaults(DateTime(2026, 12, 28, 23, 59));
    expect(fields['data_relatorio_plugin'], '28/12/2026');
    expect(fields['prazo_aceite_plugin'], '04/01/2027');
    final body = renderEmailTemplate(defaultEmailBody(ProjectEmailKind.pluginClosure), {
      ...fields, 'consultor': 'Consultor conectado', 'email_consultor': 'consultor@example.com',
      'solicitacao': '2260886', 'cliente': 'Ana Colla', 'sistema': 'Promob Studio Start',
      'nome_plugin': 'Plugin Etools Pro LAB Syntec Router',
    }, markMissing: true);
    expect(body, contains('Consultor(a): Consultor conectado'));
    expect(body, contains('N\u00ba da Solicita\u00e7\u00e3o: 2260886'));
    expect(body, contains('dia 04/01/2027.'));
    expect(body, contains('- Backup'));
    expect(body, contains('https://portal.promob.com/'));
    expect(body, isNot(contains('[PREENCHER:')));
  });
  testWidgets('Plugin closure uses current user, reads request subject and edits in body', (tester) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = MemoryEmailStore();
    final project = ProjectModel(id: '2260886', client: 'Ana Colla', serviceType: 'Desenvolvimento Plugin', id2: '', stage: '', task: '', status: 'TRAB', startDate: DateTime(2026), estimatedHours: '08:00', leader: '', hourType: 'Hs Cobradas');
    await tester.pumpWidget(MaterialApp(home: ProjectEmailModal(project: project, store: store, requestTitleQuery: (data) async { expect(data['requestTitleOnly'], true); expect(data.containsKey('importWorkGrid'), false); return {'rows': [{'solicitacao': '2260886', 'values': {'requestTitle': 'Promob Studio Start PROMAD - Implantação Plugin ETools Pro Max Syntech 60CA Router'}}]}; })));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Encerramento Plugin').first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Buscar assunto no E-Desk'));
    await tester.tap(find.text('Buscar assunto no E-Desk'));
    await tester.pumpAndSettle();
    expect(find.text('2260886 - Promob Studio Start PROMAD - Implantação Plugin ETools Pro Max Syntech 60CA Router'), findsOneWidget);
    final body = tester.widget<EmailBodyPreview>(find.byType(EmailBodyPreview));
    expect(body.body, contains('Consultor(a): Consultor conectado'));
    expect(body.body, contains('2260886'));
    expect(body.body, contains(pluginClosureDefaults(DateTime.now())['prazo_aceite_plugin']!));
    final editor = find.byKey(const ValueKey('email-inline-body-0'));
    await tester.enterText(editor, 'Relatorio editado com cliente, datas e atividades.');
    await tester.pump();
    expect(body.controller!.text, startsWith('Relatorio editado com cliente, datas e atividades.'));
    expect(body.controller!.text, contains(activityReportTitle));
    expect(body.controller!.text, contains('Atividades Realizadas:'));
    await tester.pumpWidget(const SizedBox());
  });
}
