import 'spreadsheet_mirror.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/config/pilot_feature_access.dart';
import 'catalog_panel_settings.dart';

abstract class SpreadsheetSheetSettingsStore {
  Future<Map<String, String>> load(
      String uid, String project, String reference);
  Future<void> save(
      String uid, String project, String reference, Map<String, String> names);
}

class FirebaseSpreadsheetSheetSettingsStore
    implements SpreadsheetSheetSettingsStore {
  void check(String uid) {
    final user = FirebaseAuth.instance.currentUser;
    if (user?.uid != uid ||
        !PilotFeatureAccess.allows(uid: user?.uid, email: user?.email)) {
      throw StateError('A conta mudou.');
    }
  }

  DocumentReference<Map<String, dynamic>> document(
          String uid, String project) =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('projects')
          .doc(project)
          .collection('spreadsheet')
          .doc('sheet-settings');
  @override
  Future<Map<String, String>> load(
      String uid, String project, String reference) async {
    check(uid);
    final cached = SpreadsheetMirror.read(uid, project, reference, 'settings');
    if (cached != null) return Map<String, String>.from(cached);
    final data = (await document(uid, project)
            .get()
            .timeout(const Duration(seconds: 15)))
        .data();
    check(uid);
    if (data == null || data['reference'] != reference) return {};
    final result = <String, String>{
      for (final key in [
        'entry',
        'checklist',
        'catalogEnabled',
        'catalogSource',
        'catalogReference',
        'catalogSheet',
        'catalogChecklistSheet',
        'catalogTasksRange',
        'catalogRange'
      ])
        if (data[key] is String) key: data[key] as String
    };
    SpreadsheetMirror.save(uid, project, reference, 'settings', result);
    return result;
  }

  @override
  Future<void> save(String uid, String project, String reference,
      Map<String, String> names) async {
    check(uid);
    await document(uid, project)
        .set({'reference': reference, ...names}).timeout(
            const Duration(seconds: 15));
    check(uid);
    SpreadsheetMirror.save(uid, project, reference, 'settings', names);
  }
}

Future<Map<String, String>?> selectSpreadsheetSheets(
    BuildContext context, List<String> available, Map<String, String> current,
    {Map<String, List<String>>? candidates,
    String? filename,
    String? mainReference,
    CatalogFileRequest? catalogRequest}) async {
  final existing = available.where((n) => n.trim().isNotEmpty).toSet().toList();
  List<String> options(String role) {
    final declared = candidates?[role];
    if (declared != null) return existing.where(declared.contains).toList();
    final named = existing
        .where((n) =>
            n.toLowerCase().contains(role == 'entry' ? 'entrada' : 'checklist'))
        .toList();
    return named.isNotEmpty ? named : existing;
  }

  final entries = options('entry'), checklists = options('checklist');
  String? entry = entries.contains(current['entry']) ? current['entry'] : null;
  String? checklist =
      checklists.contains(current['checklist']) ? current['checklist'] : null;
  Map<String, String> catalog = {
    for (final entry in current.entries)
      if (entry.key.startsWith('catalog')) entry.key: entry.value
  };
  bool catalogValid = current['catalogEnabled'] != 'true';
  return showDialog<Map<String, String>>(
    context: context,
    builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
              title: const Text('Configurar planilha'),
              content: SizedBox(
                  width: 440,
                  child: SingleChildScrollView(
                      child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                          'Selecione os nomes existentes no Excel. A escolha fica salva neste projeto; o arquivo não será renomeado.'),
                      if (filename != null)
                        Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text('Arquivo: $filename',
                                style: Theme.of(context).textTheme.bodySmall)),
                      const SizedBox(height: 20),
                      for (final kind in ['entry', 'checklist']) ...[
                        DropdownButtonFormField<String>(
                          initialValue: kind == 'entry' ? entry : checklist,
                          isExpanded: true,
                          decoration: InputDecoration(
                              labelText: kind == 'entry'
                                  ? 'Aba de informações de entrada'
                                  : 'Aba de checklist'),
                          items: (kind == 'entry' ? entries : checklists)
                              .map((name) => DropdownMenuItem(
                                  value: name,
                                  child: Text(name,
                                      overflow: TextOverflow.ellipsis)))
                              .toList(),
                          onChanged: (value) => update(() {
                            if (kind == 'entry') {
                              entry = value;
                            } else {
                              checklist = value;
                            }
                          }),
                        ),
                        const SizedBox(height: 16),
                      ],
                      if (mainReference != null)
                        CatalogPanelSettings(
                            initial: current,
                            mainReference: mainReference,
                            mainSheets: existing,
                            request: catalogRequest,
                            onChanged: (value, valid) => update(() {
                                  catalog = value;
                                  catalogValid = valid;
                                })),
                    ],
                  ))),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancelar')),
                FilledButton(
                    onPressed: entry == null ||
                            checklist == null ||
                            entry == checklist ||
                            !catalogValid
                        ? null
                        : () => Navigator.pop(context, {
                              'entry': entry!,
                              'checklist': checklist!,
                              ...catalog
                            }),
                    child: const Text('Salvar configura\u00e7\u00e3o')),
              ],
            )),
  );
}
