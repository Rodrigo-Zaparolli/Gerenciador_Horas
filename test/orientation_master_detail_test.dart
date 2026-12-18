import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/features/orientations/orientacao_screen.dart';
import 'package:gerenciador_horas/features/orientations/orientation_document.dart';
import 'package:gerenciador_horas/features/orientations/orientation_repository.dart';
import 'package:gerenciador_horas/features/orientations/orientation_destination.dart';

class DestinationMemoryOrientations extends MemoryOrientations
    implements OrientationDestinationRepository {
  OrientationDestination? destination;
  var calls = 0;
  @override
  Future<OrientationDestination?> loadDestination() async => destination;
  @override
  Future<OrientationDestination?> configureDestination(String url) async {
    calls++;
    return destination = OrientationDestination(
        folderId: 'a' * 32,
        sharepointUrl: canonicalOrientationSharePointUrl(url));
  }

  @override
  Future<bool> bindPdfDestination(OrientationPdf pdf) async => false;
}

class MemoryOrientations implements OrientationRepository {
  final removedFiles = <String>[];
  final data = [
    OrientationDocument(
        id: 'a',
        title: 'Instalação',
        text: 'Conteúdo exclusivo de configuração'),
    OrientationDocument(
        id: 'b',
        title: 'Processo',
        text: 'Outro procedimento',
        category: 'Equipe')
  ];
  @override
  Future<List<OrientationDocument>> load() async =>
      data.map((d) => d.copy()).toList();
  @override
  Future<void> save(OrientationDocument d) async {
    data.removeWhere((item) => item.id == d.id);
    data.add(d.copy());
  }

  @override
  Future<void> delete(String id) async {
    data.removeWhere((d) => d.id == id);
  }

  @override
  Future<OrientationPdf> uploadPdf(
          String id, String name, Uint8List bytes) async =>
      OrientationPdf(
          name: name, reference: 'fixture/$name', size: bytes.length);
  @override
  Future<Uint8List> readPdf(OrientationPdf pdf) async =>
      throw StateError('Offline PDF fixture');
  @override
  Future<void> removePdf(OrientationPdf pdf) async {
    removedFiles.add(pdf.reference);
  }
}

class FixturePicker extends FilePicker {
  @override
  Future<FilePickerResult?> pickFiles(
      {String? dialogTitle,
      String? initialDirectory,
      FileType type = FileType.any,
      List<String>? allowedExtensions,
      Function(FilePickerStatus)? onFileLoading,
      bool allowCompression = true,
      int compressionQuality = 30,
      bool allowMultiple = false,
      bool withData = false,
      bool withReadStream = false,
      bool lockParentWindow = false,
      bool readSequential = false}) async {
    expect(allowMultiple, true);
    expect(allowedExtensions, contains('pdf'));
    final bytes = Uint8List.fromList(utf8.encode('%PDF-1.7\nfixture'));
    return FilePickerResult([
      for (final name in ['manual.pdf', 'processo.pdf'])
        PlatformFile(name: name, size: bytes.length, bytes: bytes)
    ]);
  }
}

Future<void> start(WidgetTester tester, MemoryOrientations repo,
    {Size size = const Size(1400, 900)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(MaterialApp(
      home: OrientacaoScreen(
          selectedIndex: 4,
          onSelectTab: (_) {},
          userName: '',
          repository: repo,
          showHeader: false)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
      'individual destination validates link and can be configured inside an editing draft',
      (tester) async {
    final repo = DestinationMemoryOrientations();
    await start(tester, repo);
    await tester.tap(find.text('Pasta dos PDFs'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const ValueKey('orientation-sharepoint-url')),
        'https://example.test');
    await tester.tap(find.text('Selecionar pasta sincronizada e salvar'));
    await tester.pumpAndSettle();
    expect(repo.calls, 0);
    expect(find.text('Informe o link HTTPS da sua pasta no SharePoint.'),
        findsOneWidget);
    await tester.enterText(
        find.byKey(const ValueKey('orientation-sharepoint-url')),
        'https://example.sharepoint.com/sites/mine');
    await tester.tap(find.text('Selecionar pasta sincronizada e salvar'));
    await tester.pumpAndSettle();
    expect(repo.calls, 1);
    expect(repo.destination!.sharepointUrl,
        'https://example.sharepoint.com/sites/mine');
    await tester.tap(find.text('Editar'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.widgetWithText(TextField, 'Título'), 'Rascunho preservado');
    await tester.tap(find.text('Pasta dos PDFs').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('orientation-sharepoint-url')),
        findsOneWidget);
    await tester.tap(find.text('Cancelar').last);
    await tester.pumpAndSettle();
    expect(find.text('Rascunho preservado'), findsOneWidget);
    await tester.ensureVisible(find.text('Cancelar').last);
    await tester.tap(find.text('Cancelar').last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
  testWidgets(
      'multiple PDFs save references; cancel preserves removed file; saving removes it',
      (tester) async {
    final repo = MemoryOrientations();
    FilePicker.platform = FixturePicker();
    await start(tester, repo);
    await tester.tap(find.text('Nova orientação'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.widgetWithText(TextField, 'Título'), 'Manuais em PDF');
    await tester.tap(find.text('Escolher arquivos'));
    await tester.pumpAndSettle();
    expect(find.text('manual.pdf'), findsOneWidget);
    expect(find.text('processo.pdf'), findsOneWidget);
    await tester.ensureVisible(find.text('Salvar'));
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    final saved = repo.data.firstWhere((d) => d.title == 'Manuais em PDF');
    expect(saved.pdfs.length, 2);
    expect(saved.toJson()['pdfs'].first['reference'], 'fixture/manual.pdf');
    expect(find.text('PDFs (2)'), findsOneWidget);
    expect(find.text('Não foi possível carregar o PDF.'), findsOneWidget);
    await tester.tap(find.text('Editar'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Remover manual.pdf'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Cancelar'));
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(repo.data.firstWhere((d) => d.id == saved.id).pdfs.length, 2);
    expect(repo.removedFiles, isEmpty);
    await tester.tap(find.text('Editar'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Remover manual.pdf'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Salvar'));
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(repo.data.firstWhere((d) => d.id == saved.id).pdfs.length, 1);
    expect(repo.removedFiles, ['fixture/manual.pdf']);
    expect(tester.takeException(), isNull);
  });
  testWidgets('selects first document and searches body without accents',
      (tester) async {
    await start(tester, MemoryOrientations());
    expect(find.text('Conteúdo exclusivo de configuração'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'CONFIGURACAO');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('orientation-a')), findsOneWidget);
    expect(find.byKey(const ValueKey('orientation-b')), findsNothing);
    expect(find.text('1 resultados'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('pin persists; edit saves; delete can be undone', (tester) async {
    final repo = MemoryOrientations();
    await start(tester, repo);
    await tester.tap(find.text('Fixar'));
    await tester.pumpAndSettle();
    expect(repo.data.firstWhere((d) => d.id == 'a').pinned, true);
    await tester.tap(find.text('Editar'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.widgetWithText(TextField, 'Título'), 'Título revisado');
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(repo.data.any((d) => d.title == 'Título revisado'), true);
    await tester.tap(find.text('Excluir'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Excluir'));
    await tester.pumpAndSettle();
    expect(repo.data.any((d) => d.id == 'a'), false);
    await tester.tap(find.text('Desfazer'));
    await tester.pumpAndSettle();
    expect(repo.data.any((d) => d.id == 'a'), true);
    expect(tester.takeException(), isNull);
  });
  testWidgets('narrow screen stacks list and detail; Escape closes editor',
      (tester) async {
    await start(tester, MemoryOrientations(), size: const Size(600, 900));
    expect(tester.getTopLeft(find.byKey(const ValueKey('orientation-list'))).dy,
        lessThan(tester.getTopLeft(find.text('Copiar texto')).dy));
    await tester.tap(find.text('Nova orientação'));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
