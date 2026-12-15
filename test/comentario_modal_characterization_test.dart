// ignore_for_file: depend_on_referenced_packages
// Characterization tests for the assembled ComentarioModal. They pin today's
// behavior so the modal can be split into smaller widgets safely. They use the
// in-memory Firebase adapters: no network, and any write would fail the test.
import 'package:cloud_firestore_platform_interface/cloud_firestore_platform_interface.dart';
import 'package:firebase_auth_platform_interface/firebase_auth_platform_interface.dart';
import 'package:firebase_core/firebase_core.dart' show Firebase;
import 'package:firebase_core_platform_interface/firebase_core_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/core/platform/local_user_state.dart';
import 'package:gerenciador_horas/data/services/user_cache.dart';
import 'package:gerenciador_horas/domain/models/project_model.dart';
import 'package:gerenciador_horas/features/dashboard/comentario/comentario_modal.dart';

import 'support/redesign_firebase.dart';

ProjectModel _project() => ProjectModel(
      id: '2265173',
      id2: '4',
      client: 'Cliente Teste',
      serviceType: 'Implantação',
      stage: 'Implantação',
      task: 'Tarefa',
      status: 'INI_PRO',
      startDate: DateTime(2026, 11, 1),
      estimatedHours: '10:00',
      leader: 'Líder',
      hourType: 'Hs Cobradas',
    );

// The test font (Roboto) has a taller line box than Segoe UI, so the fixed 26px
// footer buttons overflow by 3px only here. Larger overflows still fail. It is
// installed inside the test body because flutter_test resets the handler
// after setUp.
void _ignoreTinyFontOverflows() {
  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    final match = RegExp(r'overflowed by ([\d.]+) pixels')
        .firstMatch(details.exceptionAsString());
    if (match != null && double.parse(match.group(1)!) <= 4) return;
    previous?.call(details);
  };
}

Future<void> _openModal(WidgetTester tester, {String initialText = ''}) async {
  _ignoreTinyFontOverflows();
  tester.view.physicalSize = const Size(1600, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed: () => ComentarioModal.show(
              context,
              _project(),
              initialText: initialText,
            ),
            child: const Text('abrir'),
          ),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late VisualFirestore database;

  setUpAll(() async {
    FirebasePlatform.instance = VisualCore();
    FirebaseAuthPlatform.instance = VisualAuth();
    database = VisualFirestore()..seed();
    FirebaseFirestorePlatform.instance = database;
    await Firebase.initializeApp();
    // The default test font (Ahem) is far wider than real text and would
    // report overflows that do not exist in the app.
    for (final name in ['Segoe UI', 'Roboto', 'Ahem']) {
      await (FontLoader(name)
            ..addFont(rootBundle.load('assets/fonts/Roboto-Regular.ttf')))
          .load();
    }
    await (FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
        .load();
  });

  setUp(() {
    LocalUserState.memory = {};
    UserCache()
      ..carregado = true
      ..userName = 'Consultor de teste';
    database.writes = 0;
  });

  tearDown(() {
    UserCache().limparCache();
    LocalUserState.memory = null;
  });

  testWidgets('opens as a dialog with the main actions available', (tester) async {
    await _openModal(tester);

    expect(find.byType(Dialog), findsWidgets);
    expect(find.text('Limpar'), findsOneWidget);
    expect(find.text('Adicionar à fila'), findsOneWidget);
    expect(find.text('Fila de comentários'), findsOneWidget);
    expect(find.text('Enviar só %'), findsOneWidget);
    expect(find.byTooltip('Fechar'), findsWidgets);
    expect(tester.takeException(), isNull);
    expect(database.writes, 0);
  });

  testWidgets('closes with the Fechar button and returns to the page', (tester) async {
    await _openModal(tester);

    await tester.tap(find.byTooltip('Fechar').first);
    await tester.pumpAndSettle();

    expect(find.text('Limpar'), findsNothing);
    expect(find.text('abrir'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('opens with the initial text already in the editor', (tester) async {
    await _openModal(tester, initialText: 'Texto inicial do comentário');

    expect(find.textContaining('Texto inicial do comentário', findRichText: true), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Limpar removes the initial text', (tester) async {
    await _openModal(tester, initialText: 'Texto para limpar');
    expect(find.textContaining('Texto para limpar', findRichText: true), findsWidgets);

    await tester.tap(find.text('Limpar'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Texto para limpar', findRichText: true), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Adicionar bloco validates, then joins the block into the editor',
      (tester) async {
    await _openModal(tester);

    await tester.ensureVisible(find.text('Adicionar bloco'));
    await tester.tap(find.text('Adicionar bloco'));
    await tester.pumpAndSettle();
    expect(find.text('Adicionar comentário / bloco'), findsOneWidget);

    // An empty comment is rejected and the dialog stays open.
    await tester.tap(find.widgetWithText(FilledButton, 'Adicionar'));
    await tester.pumpAndSettle();
    expect(find.text('Preencha o comentário e selecione seu trabalho.'),
        findsOneWidget);

    await tester.enterText(
        find.widgetWithText(TextField, 'Comentário — editável'),
        'Texto do bloco adicional');
    await tester.tap(find.widgetWithText(FilledButton, 'Adicionar'));
    await tester.pumpAndSettle();

    expect(find.text('Adicionar comentário / bloco'), findsNothing);
    expect(find.textContaining('Texto do bloco adicional', findRichText: true),
        findsWidgets);
    expect(tester.takeException(), isNull);
  });

  Future<void> openHistory(WidgetTester tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 0.8;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.view.physicalSize = const Size(1000, 1000);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Hist\u00f3rico do projeto').first);
    await tester.pumpAndSettle();
    expect(find.text('Hist\u00f3rico de coment\u00e1rios'), findsOneWidget);
  }

  void seedHistory() {
    const path = 'users/visual-fixture/projects/2265173/comentarios_edesk/history-test';
    database.documents[path] = {
      'comentario': 'History fixture content',
      'usuario': 'History fixture author',
      'status': 'Pendente', 'tipoComentario': 'Externo', 'percentualRealizado': 35,
    };
    addTearDown(() => database.documents.remove(path));
  }

  testWidgets('history search filters by text and author without writing', (tester) async {
    seedHistory();
    await _openModal(tester);
    await openHistory(tester);
    final history = find.byType(Dialog).last;
    final search = find.descendant(of: history, matching: find.byType(TextField));
    await tester.enterText(search, 'not present');
    await tester.pumpAndSettle();
    expect(find.text('Nenhum coment\u00e1rio encontrado.'), findsOneWidget);
    await tester.enterText(search, 'fixture author');
    await tester.pumpAndSettle();
    expect(find.descendant(of: history, matching: find.text('History fixture content')), findsWidgets);
    expect(database.writes, 0);
    expect(tester.takeException(), isNull);
  });

  for (final action in ['Editar', 'Reutilizar']) {
    testWidgets('history $action restores text without writing', (tester) async {
      seedHistory();
      await _openModal(tester, initialText: 'Previous editor text');
      await openHistory(tester);
      await tester.tap(find.descendant(of: find.byType(Dialog).last,
          matching: find.byType(PopupMenuButton<String>)).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(action).last);
      await tester.pumpAndSettle();
      expect(find.text('Hist\u00f3rico de coment\u00e1rios'), findsNothing);
      final editor = tester.widget<quill.QuillEditor>(find.byType(quill.QuillEditor).first);
      expect(editor.controller.document.toPlainText(), contains('History fixture content'));
      expect(editor.controller.document.toPlainText(), isNot(contains('Previous editor text')));
      expect(database.writes, 0);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('history deletion requests confirmation and cancel does not write', (tester) async {
    seedHistory();
    await _openModal(tester);
    await openHistory(tester);
    await tester.tap(find.descendant(of: find.byType(Dialog).last,
        matching: find.byType(PopupMenuButton<String>)).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Excluir').last);
    await tester.pumpAndSettle();
    expect(find.text('Deseja realmente excluir este coment\u00e1rio?'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Cancelar').last);
    await tester.pumpAndSettle();
    expect(find.text('Hist\u00f3rico de coment\u00e1rios'), findsOneWidget);
    expect(database.writes, 0);
    expect(tester.takeException(), isNull);
  });

  Future<Finder> openPanel(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Hist\u00f3rico do projeto').first);
    await tester.pumpAndSettle();
    final panel = find.byWidgetPredicate((w) => w.runtimeType.toString() == '_CommentHistoryPanel');
    expect(panel, findsOneWidget);
    expect(find.byType(Dialog), findsOneWidget);
    return panel;
  }

  testWidgets('wide history search filters without opening another dialog', (tester) async {
    seedHistory();
    await _openModal(tester);
    final panel = await openPanel(tester);
    final search = find.descendant(of: panel, matching: find.byType(TextField));
    await tester.enterText(search, 'not present');
    await tester.pumpAndSettle();
    expect(find.descendant(of: panel, matching: find.text('Nenhum coment\u00e1rio encontrado.')), findsOneWidget);
    await tester.enterText(search, 'fixture author');
    await tester.pumpAndSettle();
    expect(find.descendant(of: panel, matching: find.text('History fixture content')), findsOneWidget);
    expect(database.writes, 0);
    expect(tester.takeException(), isNull);
  });

  for (final action in ['Editar', 'Reutilizar']) {
    testWidgets('wide history $action restores editor and keeps panel open', (tester) async {
      seedHistory();
      await _openModal(tester, initialText: 'Previous editor text');
      final panel = await openPanel(tester);
      await tester.tap(find.descendant(of: panel, matching: find.byType(PopupMenuButton<String>)).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(action).last);
      await tester.pumpAndSettle();
      expect(panel, findsOneWidget);
      final editor = tester.widget<quill.QuillEditor>(find.byType(quill.QuillEditor).first);
      expect(editor.controller.document.toPlainText(), contains('History fixture content'));
      expect(editor.controller.document.toPlainText(), isNot(contains('Previous editor text')));
      expect(database.writes, 0);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('wide history deletion confirmation can be canceled without writing', (tester) async {
    seedHistory();
    await _openModal(tester);
    final panel = await openPanel(tester);
    await tester.tap(find.descendant(of: panel, matching: find.byType(PopupMenuButton<String>)).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Excluir').last);
    await tester.pumpAndSettle();
    expect(find.text('Deseja realmente excluir este coment\u00e1rio?'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Cancelar').last);
    await tester.pumpAndSettle();
    expect(panel, findsOneWidget);
    expect(database.writes, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reopening creates a fresh editor without leaking previous session text', (tester) async {
    await _openModal(tester);
    final first = tester.widget<quill.QuillEditor>(find.byType(quill.QuillEditor).first).controller;
    first.replaceText(0, 0, 'Previous session content', const TextSelection.collapsed(offset: 24));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Fechar').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    final second = tester.widget<quill.QuillEditor>(find.byType(quill.QuillEditor).first).controller;
    expect(identical(first, second), isFalse);
    expect(second.document.toPlainText(), isNot(contains('Previous session content')));
    expect(database.writes, 0);
    expect(tester.takeException(), isNull);
  });
}
