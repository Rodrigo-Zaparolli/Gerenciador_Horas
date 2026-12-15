import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/data/services/spreadsheet_link_service.dart';
import 'package:gerenciador_horas/features/projects/widgets/spreadsheet_link_status.dart';

const file = 'desktop-file://local/u/11111111-1111-1111-1111-111111111111/P.xlsm';
const folder =
    'desktop-folder://local/u/22222222-2222-2222-2222-222222222222/Pasta';
const linked =
    'desktop-file://local/u/33333333-3333-3333-3333-333333333333/Nova.xlsm';

class Recorder {
  final calls = <Map<String, String?>>[];
  Map<String, dynamic> status = {'state': 'ok'};
  Map<String, dynamic> discovery = {
    'state': 'ok',
    'candidates': [
      {
        'name': '2263800 - Projeto.xlsm',
        'size': 2048,
        'modified': '2026-12-01T10:00:00+00:00',
        'match': 'request'
      },
      {'name': 'Outra.xlsx', 'size': 900, 'modified': null, 'match': null},
    ],
    'truncated': false
  };
  bool failStatus = false;

  Future<Map<String, dynamic>> call(String action,
      {String? reference,
      String? projectId,
      String? requestNumber,
      String? candidate}) async {
    calls.add({
      'action': action,
      'reference': reference,
      'requestNumber': requestNumber,
      'candidate': candidate
    });
    if (action == 'link-status') {
      if (failStatus) throw StateError('integração offline');
      return status;
    }
    if (action == 'discover-workbooks') return discovery;
    return {'reference': linked};
  }

  SpreadsheetLinkService get service => SpreadsheetLinkService(call: call);
}

Future<void> pump(WidgetTester tester, Recorder recorder,
    {String excel = file, String pasta = folder}) async {
  final excelController = TextEditingController(text: excel);
  final folderController = TextEditingController(text: pasta);
  addTearDown(excelController.dispose);
  addTearDown(folderController.dispose);
  tester.view.physicalSize = const Size(900, 700);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
      home: Scaffold(
          body: SpreadsheetLinkStatusBar(
              excelController: excelController,
              folderController: folderController,
              projectId: () => '2263800',
              service: recorder.service))));
  await tester.pumpAndSettle();
  // Permite aos testes ler o controlador depois.
  _controllers = (excelController, folderController);
}

(TextEditingController, TextEditingController)? _controllers;

void main() {
  group('serviço', () {
    test('só consulta vínculos locais de arquivo e nunca lança', () async {
      final recorder = Recorder();
      expect(await recorder.service.status(null), isNull);
      expect(await recorder.service.status('https://exemplo.com/x.xlsx'), isNull);
      expect(await recorder.service.status(folder), isNull);
      expect(recorder.calls, isEmpty);
      recorder.failStatus = true;
      expect(await recorder.service.status(file), isNull);
    });

    test('interpreta estados, quem abriu e somente leitura', () async {
      final recorder = Recorder()
        ..status = {'state': 'in_use', 'usedBy': 'Maria', 'readOnly': true};
      final status = (await recorder.service.status(file))!;
      expect(status.state, SpreadsheetLinkState.inUse);
      expect(status.label, 'Planilha aberta no Excel por Maria');
      recorder.status = {'state': 'estado-novo-desconhecido'};
      expect(await recorder.service.status(file), isNull);
      expect(SpreadsheetLinkState.missing.canRelink, isTrue);
      expect(SpreadsheetLinkState.ok.canRelink, isFalse);
      expect(SpreadsheetLinkState.inUse.canRelink, isFalse);
    });

    test('descoberta devolve candidatas ou null', () async {
      final recorder = Recorder();
      final found = (await recorder.service
          .discover(folder, requestNumber: '2263800'))!;
      expect(found.map((c) => c.name), ['2263800 - Projeto.xlsm', 'Outra.xlsx']);
      expect(found.first.isLikely, isTrue);
      expect(found.last.isLikely, isFalse);
      expect(recorder.calls.single['requestNumber'], '2263800');
      expect(await recorder.service.discover(file), isNull);
      recorder.discovery = {'state': 'missing', 'candidates': []};
      expect(await recorder.service.discover(folder), isNull);
    });

    test('vínculo devolve a nova referência e exige referência válida', () async {
      final recorder = Recorder();
      expect(await recorder.service.link(folder, 'Outra.xlsx'), linked);
      final broken = SpreadsheetLinkService(
          call: (action, {reference, projectId, requestNumber, candidate}) async =>
              {'reference': 'qualquer-coisa'});
      expect(() => broken.link(folder, 'Outra.xlsx'), throwsA(anything));
    });
  });

  group('widget', () {
    testWidgets('mostra o estado e quem está com a planilha aberta',
        (tester) async {
      final recorder = Recorder()
        ..status = {'state': 'in_use', 'usedBy': 'Maria Souza'};
      await pump(tester, recorder);
      expect(find.text('Planilha aberta no Excel por Maria Souza'),
          findsOneWidget);
      expect(find.byKey(const ValueKey('spreadsheet-link-search')),
          findsNothing);
    });

    testWidgets('planilha acessível não oferece busca', (tester) async {
      await pump(tester, Recorder());
      expect(find.text('Planilha acessível'), findsOneWidget);
      expect(find.byKey(const ValueKey('spreadsheet-link-search')),
          findsNothing);
    });

    testWidgets('sem vínculo local e sem pasta não ocupa espaço',
        (tester) async {
      await pump(tester, Recorder(), excel: '', pasta: '');
      expect(find.byKey(const ValueKey('spreadsheet-link-status')),
          findsNothing);
      expect(find.byType(SizedBox), findsWidgets);
    });

    testWidgets('consulta com falha fica em silêncio', (tester) async {
      final recorder = Recorder()..failStatus = true;
      await pump(tester, recorder);
      expect(find.byKey(const ValueKey('spreadsheet-link-label')),
          findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('planilha ausente: procura na pasta e vincula a escolhida',
        (tester) async {
      final recorder = Recorder()..status = {'state': 'missing'};
      await pump(tester, recorder);
      expect(find.text('Planilha não encontrada: foi movida ou apagada'),
          findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('spreadsheet-link-search')));
      await tester.pumpAndSettle();
      expect(find.text('2263800 - Projeto.xlsm'), findsOneWidget);
      expect(find.textContaining('Provável'), findsOneWidget);
      await tester
          .tap(find.byKey(const ValueKey('candidate-2263800 - Projeto.xlsm')));
      await tester.pumpAndSettle();
      expect(_controllers!.$1.text, linked);
      final link = recorder.calls.lastWhere((c) => c['action'] == 'link-candidate');
      expect(link['reference'], folder);
      expect(link['candidate'], '2263800 - Projeto.xlsm');
      expect(find.textContaining('Salve o projeto'), findsOneWidget);
    });

    testWidgets('sem planilha vinculada mas com pasta: oferece procurar',
        (tester) async {
      await pump(tester, Recorder(), excel: '');
      expect(find.byKey(const ValueKey('spreadsheet-link-search')),
          findsOneWidget);
    });

    testWidgets('cancelar a escolha não altera o vínculo', (tester) async {
      final recorder = Recorder()..status = {'state': 'missing'};
      await pump(tester, recorder);
      await tester.tap(find.byKey(const ValueKey('spreadsheet-link-search')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(_controllers!.$1.text, file);
      expect(recorder.calls.where((c) => c['action'] == 'link-candidate'),
          isEmpty);
    });

    testWidgets('pasta sem planilhas mostra aviso claro', (tester) async {
      final recorder = Recorder()
        ..status = {'state': 'missing'}
        ..discovery = {'state': 'ok', 'candidates': [], 'truncated': false};
      await pump(tester, recorder);
      await tester.tap(find.byKey(const ValueKey('spreadsheet-link-search')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Nenhuma planilha do Excel'), findsOneWidget);
    });
  });
}
