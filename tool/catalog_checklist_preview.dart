// Local preview only. No Firebase connection or filesystem writes.
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:gerenciador_horas/core/platform/local_user_state.dart';
import 'package:gerenciador_horas/core/theme/app_appearance.dart';
import 'package:gerenciador_horas/core/theme/app_theme.dart';
import 'package:gerenciador_horas/domain/models/project_model.dart';
import 'package:gerenciador_horas/features/projects/dialogs/project_spreadsheet_dialog.dart';
import 'package:gerenciador_horas/features/projects/dialogs/spreadsheet_sheet_settings.dart';
import 'catalog_preview_data.dart';

class PreviewSettings implements SpreadsheetSheetSettingsStore {
  Map<String, String> names = {'entry': 'Informações de entrada', 'checklist': 'Checklist-Processo',
    'catalogEnabled': 'true', 'catalogSource': 'main', 'catalogReference': '',
    'catalogSheet': 'Cronograma Treinamento Catalog', 'catalogChecklistSheet': 'Checklist-Catalog', 'catalogRange': 'B34:I38'};
  @override
  Future<Map<String, String>> load(String uid, String project, String reference) async => Map.of(names);
  @override
  Future<void> save(String uid, String project, String reference, Map<String, String> value) async { names = Map.of(value); }
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LocalUserState.memory = {};
  AppAppearance.instance.value = AppVisualTheme.ocean;
  final fixture = jsonDecode(utf8.decode(base64Decode(catalogPreviewData))) as Map;
  final settings = PreviewSettings();
  Future<Map<String, dynamic>> transport(Map<String, dynamic> args) async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (args['action'] == 'pick-file') return {'reference': 'preview-catalog.xlsm'};
    if (args['action'] == 'excel-editor-sheets') return {'filename': 'Prévia local · Miralli', 'sheetNames': ['Informações de entrada', 'Checklist-Processo', 'Cronograma Treinamento Catalog', 'Checklist-Catalog']};
    if (args['action'] == 'preview') return {'renderer': 'excel', 'imagemBase64': fixture['image']};
    final isCatalog = args['serviceType'] == 'catalog-checklist';
    final result = Map<String, dynamic>.from(fixture[isCatalog ? 'catalog' : 'main'] as Map);
    if (args['action'] == 'excel-editor-write') throw StateError('Prévia: nenhuma alteração é gravada na planilha.');
    if (args['action'] == 'excel-editor-preview') return {...result, 'preview': true};
    if (!isCatalog) { result['statusPreviewRevision'] = result['revision']; result['statusPreviewSheets'] = {'entry': 'Informações de entrada', 'checklist': 'Checklist-Processo'}; }
    return result;
  }
  runApp(MaterialApp(debugShowCheckedModeBanner: false, theme: AppTheme.dark,
    home: Scaffold(body: Column(children: [
      Container(width: double.infinity, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5), color: const Color(0xFF123846),
        child: const Text('PRÉVIA LOCAL · Tarefas e tabela da Miralli · Nenhum dado será gravado', style: TextStyle(color: Colors.cyanAccent, fontSize: 12))),
      Expanded(child: ProjectSpreadsheetDialog(
        project: ProjectModel.fromJson({'id': '122111', 'client': 'Miralli Moveis · prévia', 'serviceType': 'Enterprise + Catalog', 'excelLink': 'preview-enterprise.xlsm'}),
        uidProvider: () => 'preview-user', emailProvider: () => 'rodrigozaparolli79@gmail.com',
        sheetSettingsStore: settings, transport: transport, initialTab: 1,
      )),
    ])),
  ));
}
