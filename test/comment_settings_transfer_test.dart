import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/features/dashboard/comentario/models/comment_settings_transfer.dart';

void main() {
  CommentSettingsTransfer sample(
          {String name = 'Enterprise',
          String content = 'Contato: {contato}\n• Próximos passos\n'}) =>
      CommentSettingsTransfer.fromSettings(etiquetas: [
        name
      ], campos: {
        name: [
          {'nome': 'Status Projeto', 'intervalo': "'Linha do Tempo'!A1:E16"}
        ]
      }, modelos: [
        {'nome': name, 'conteudo': content}
      ]);

  test('round trip preserves templates and Excel mappings exactly', () {
    final original = sample();
    final loaded = CommentSettingsTransfer.decode(original.encode());
    expect(loaded.modelos, original.modelos);
    expect(loaded.campos, original.campos);
    expect(loaded.etiquetas, original.etiquetas);
  });

  test('export projects only allowed fields, never contact or account keys',
      () {
    final config = CommentSettingsTransfer.fromSettings(etiquetas: [
      'Enterprise'
    ], campos: {
      'Enterprise': [
        {
          'nome': 'Status',
          'intervalo': 'A1:E16',
          'email': 'private@example.com'
        }
      ]
    }, modelos: [
      {
        'nome': 'Enterprise',
        'conteudo': 'Conteúdo padrão',
        'phone': 'secret-phone'
      }
    ]);
    expect(config.encode(), isNot(contains('private@example.com')));
    expect(config.encode(), isNot(contains('secret-phone')));
    final data = jsonDecode(config.encode()) as Map;
    expect(data.keys.toSet(), {'kind', 'version', 'data'});
  });

  test('foreign backups and files containing contact sections are rejected',
      () {
    for (final text in [
      '{}',
      '[]',
      'not json',
      jsonEncode({...jsonDecode(sample().encode()) as Map, 'contacts': []}),
      jsonEncode({...jsonDecode(sample().encode()) as Map, 'version': 2})
    ]) {
      expect(() => CommentSettingsTransfer.decode(text), throwsFormatException);
    }
    final data = jsonDecode(sample().encode()) as Map;
    data['data']['clientContacts'] = [
      {'name': 'Private contact'}
    ];
    expect(() => CommentSettingsTransfer.decode(jsonEncode(data)),
        throwsFormatException);
  });

  test('merge updates matching names and preserves unrelated local settings',
      () {
    final local = sample().mergeInto(sample(name: 'Professional'));
    final imported =
        sample(name: 'enterprise', content: 'Novo conteúdo').mergeInto(local);
    expect(imported.etiquetas, ['Professional', 'Enterprise']);
    expect(imported.modelos.length, 2);
    expect(imported.modelos.last['conteudo'], 'Novo conteúdo');
    expect(local.modelos.last['conteudo'], isNot('Novo conteúdo'));
  });

  test('invalid content and oversized data do not mutate existing settings',
      () {
    final original = sample();
    final before = original.encode();
    final data = jsonDecode(before) as Map;
    data['data']['modelosDescricao'][0]['conteudo'] = 123;
    expect(() => CommentSettingsTransfer.decode(jsonEncode(data)),
        throwsFormatException);
    expect(() => CommentSettingsTransfer.decode('x' * (901 * 1024)),
        throwsFormatException);
    expect(original.encode(), before);
  });
}
