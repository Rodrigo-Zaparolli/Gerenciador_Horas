import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/core/platform/local_user_state.dart';
import 'package:gerenciador_horas/features/projects/dialogs/spreadsheet_mirror.dart';
import 'package:gerenciador_horas/features/projects/dialogs/spreadsheet_draft.dart';
import 'package:gerenciador_horas/features/projects/dialogs/catalog_training_panel.dart';
import 'package:gerenciador_horas/features/projects/dialogs/catalog_schedule_tasks.dart';

void main() {
  setUp(() => LocalUserState.memory = {});
  tearDown(() => LocalUserState.memory = null);
  test('mirror is isolated by account, project, file and configuration', () {
    expect(
        SpreadsheetMirror.save('a', 'p', 'file', 'B5:I31', {'value': 7},
            revision: 'r1'),
        isTrue);
    expect(
        SpreadsheetMirror.read('a', 'p', 'file', 'B5:I31',
            revision: 'r1')?['value'],
        7);
    expect(SpreadsheetMirror.read('b', 'p', 'file', 'B5:I31'), isNull);
    expect(SpreadsheetMirror.read('a', 'other', 'file', 'B5:I31'), isNull);
    expect(SpreadsheetMirror.read('a', 'p', 'other', 'B5:I31'), isNull);
    expect(SpreadsheetMirror.read('a', 'p', 'file', 'B5:I32'), isNull);
    expect(SpreadsheetMirror.read('a', 'p', 'file', 'B5:I31', revision: 'r2'),
        isNull);
    expect(SpreadsheetMirror.read(null, 'p', 'file', 'B5:I31'), isNull);
  });
  test('returned data cannot mutate the saved original', () {
    SpreadsheetMirror.save('a', 'p', 'file', 'snapshot', {
      'fields': [
        {'value': 10}
      ]
    });
    final first = SpreadsheetMirror.read('a', 'p', 'file', 'snapshot')!;
    (first['fields'] as List).clear();
    expect(SpreadsheetMirror.read('a', 'p', 'file', 'snapshot')!['fields'],
        hasLength(1));
  });
  test('draft remains separate from confirmed data and clears only explicitly',
      () {
    SpreadsheetMirror.save(
        'a', 'p', 'file', 'snapshot', {'revision': 'r1', 'value': 1});
    SpreadsheetDraft.save('a', 'p', 'file', 'Checklist', {
      'revision': 'r1',
      'changes': [
        {'sheet': 'Checklist', 'cell': 'A1', 'before': 1, 'value': 2}
      ]
    });
    final draft = SpreadsheetDraft.read('a', 'p', 'file', 'Checklist')!;
    expect(SpreadsheetMirror.read('a', 'p', 'file', 'snapshot')!['value'], 1);
    expect(SpreadsheetDraft.validatedChanges(draft, 'r2', []), isNull);
    expect(SpreadsheetDraft.read('b', 'p', 'file', 'Checklist'), isNull);
    SpreadsheetDraft.clear('a', 'p', 'file', 'Checklist');
    expect(SpreadsheetDraft.read('a', 'p', 'file', 'Checklist'), isNull);
    expect(SpreadsheetMirror.read('a', 'p', 'file', 'snapshot'), isNotNull);
  });
  testWidgets(
      'Catalog summary opens saved image without Excel, refresh explicitly reads Excel',
      (tester) async {
    const image =
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aD1sAAAAASUVORK5CYII=';
    SpreadsheetMirror.save(
        'a', 'p', 'file', 'catalog-summary|Catalog|B34:I38', {'image': image},
        revision: 'r1');
    var reads = 0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: CatalogTrainingPanel(
      reference: 'file',
      sheet: 'Catalog',
      range: 'B34:I38',
      mirrorOwner: 'a',
      mirrorProject: 'p',
      mirrorRevision: 'r1',
      request: (action, {reference, name, range}) async {
        reads++;
        return {
          'renderer': 'excel',
          'imagemBase64': base64Encode(base64Decode(image))
        };
      },
    ))));
    await tester.pumpAndSettle();
    expect(reads, 0);
    expect(find.byType(Image), findsOneWidget);
    await tester.tap(find.byTooltip('Atualizar treinamento'));
    await tester.pumpAndSettle();
    expect(reads, 1);
  });
  testWidgets('Catalog attendance reopens saved rows without Excel',
      (tester) async {
    SpreadsheetMirror.save(
        'a',
        'p',
        'file|Catalog',
        'catalog-attendance|Catalog|B5:I6',
        {
          'fields': [
            {'cell': 'B6', 'display': '15/03/2027'},
            {'cell': 'I6', 'display': 'Treinamento'}
          ]
        },
        revision: 'r1');
    var reads = 0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: CatalogScheduleTasks(
      allowed: () => true,
      identity: 'file|Catalog',
      sheet: 'Catalog',
      range: 'B5:I6',
      mirrorOwner: 'a',
      mirrorProject: 'p',
      mirrorRevision: 'r1',
      search: '',
      filter: 'Todas',
      call: (args) async {
        reads++;
        throw StateError('Excel must not be read');
      },
    ))));
    await tester.pumpAndSettle();
    expect(reads, 0);
    expect(find.text('1 atendimentos'), findsOneWidget);
  });
}
