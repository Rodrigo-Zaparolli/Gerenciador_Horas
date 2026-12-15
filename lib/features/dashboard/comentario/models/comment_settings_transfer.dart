import 'dart:convert';

/// Portable configuration only. No user, project, contact, draft or attachment.
class CommentSettingsTransfer {
  CommentSettingsTransfer._(this.etiquetas, this.campos, this.modelos);
  final List<String> etiquetas;
  final Map<String, List<Map<String, String>>> campos;
  final List<Map<String, String>> modelos;

  factory CommentSettingsTransfer.fromSettings(
          {required List<String> etiquetas,
          required Map<String, List<Map<String, String>>> campos,
          required List<Map<String, String>> modelos}) =>
      CommentSettingsTransfer.decode(jsonEncode({
        'kind': 'gerenciador-horas/comment-settings',
        'version': 1,
        'data': {
          'etiquetas': etiquetas,
          'camposExcel': {
            for (final label in etiquetas)
              label: [
                for (final field in campos[label] ?? <Map<String, String>>[])
                  {
                    'nome': field['nome'] ?? '',
                    'intervalo': field['intervalo'] ?? ''
                  }
              ]
          },
          'modelosDescricao': [
            for (final model in modelos)
              {'nome': model['nome'] ?? '', 'conteudo': model['conteudo'] ?? ''}
          ],
        }
      }));

  String encode() => const JsonEncoder.withIndent('  ').convert({
        'kind': 'gerenciador-horas/comment-settings',
        'version': 1,
        'data': {
          'etiquetas': etiquetas,
          'camposExcel': campos,
          'modelosDescricao': modelos
        }
      });

  factory CommentSettingsTransfer.decode(String text) {
    Never invalid() => throw const FormatException(
        'Arquivo de configurações de comentários inválido ou incompatível.');
    if (utf8.encode(text).length > 900 * 1024) {
      throw const FormatException(
          'As configurações excedem o tamanho permitido para gravação no sistema.');
    }
    final root = jsonDecode(text);
    bool keys(Map value, Set<String> allowed) =>
        value.keys.every(allowed.contains);
    if (root is! Map ||
        root['kind'] != 'gerenciador-horas/comment-settings' ||
        root['version'] != 1 ||
        !keys(root, {'kind', 'version', 'data'})) {
      invalid();
    }
    final data = root['data'];
    if (data is! Map ||
        !keys(data, {'etiquetas', 'camposExcel', 'modelosDescricao'})) {
      invalid();
    }
    final labels = data['etiquetas'],
        fields = data['camposExcel'],
        templates = data['modelosDescricao'];
    if (labels is! List ||
        labels.isEmpty ||
        fields is! Map ||
        templates is! List) {
      invalid();
    }
    final cleanLabels = <String>[];
    final seen = <String>{};
    for (final label in labels) {
      if (label is! String ||
          label.trim().isEmpty ||
          label.length > 300 ||
          !seen.add(label.trim().toLowerCase())) {
        invalid();
      }
      cleanLabels.add(label.trim());
    }
    if (fields.keys.any((key) => !cleanLabels.contains(key))) {
      invalid();
    }
    final cleanFields = <String, List<Map<String, String>>>{};
    for (final label in cleanLabels) {
      final rows = fields[label] ?? [];
      if (rows is! List) {
        invalid();
      }
      cleanFields[label] = [];
      for (final row in rows) {
        if (row is! Map ||
            !keys(row, {'nome', 'intervalo'}) ||
            row['nome'] is! String ||
            row['intervalo'] is! String) {
          invalid();
        }
        final name = (row['nome'] as String).trim(),
            range = (row['intervalo'] as String).trim();
        if (name.isEmpty || range.isEmpty) {
          invalid();
        }
        cleanFields[label]!.add({'nome': name, 'intervalo': range});
      }
    }
    final cleanModels = <Map<String, String>>[];
    final modelNames = <String>{};
    for (final row in templates) {
      if (row is! Map ||
          !keys(row, {'nome', 'conteudo'}) ||
          row['nome'] is! String ||
          row['conteudo'] is! String) {
        invalid();
      }
      final name = (row['nome'] as String).trim(),
          content = row['conteudo'] as String;
      if (name.isEmpty ||
          content.trim().isEmpty ||
          !modelNames.add(name.toLowerCase())) {
        invalid();
      }
      cleanModels.add({'nome': name, 'conteudo': content});
    }
    return CommentSettingsTransfer._(cleanLabels, cleanFields, cleanModels);
  }

  /// Imported names update their counterparts. Unrelated local entries remain.
  CommentSettingsTransfer mergeInto(CommentSettingsTransfer current) {
    final labels = [...current.etiquetas];
    final fields = {
      for (final entry in current.campos.entries)
        entry.key:
            entry.value.map((value) => Map<String, String>.from(value)).toList()
    };
    final models = current.modelos
        .map((value) => Map<String, String>.from(value))
        .toList();
    for (final label in etiquetas) {
      final existing =
          labels.where((value) => value.toLowerCase() == label.toLowerCase());
      final key = existing.isEmpty ? label : existing.first;
      if (existing.isEmpty) labels.add(label);
      fields[key] = (campos[label] ?? <Map<String, String>>[])
          .map((field) => Map<String, String>.from(field))
          .toList();
    }
    for (final model in modelos) {
      final index = models.indexWhere((value) =>
          value['nome']!.toLowerCase() == model['nome']!.toLowerCase());
      if (index < 0) {
        models.add(Map.from(model));
      } else {
        models[index] = Map.from(model);
      }
    }
    return CommentSettingsTransfer.fromSettings(
        etiquetas: labels, campos: fields, modelos: models);
  }
}
