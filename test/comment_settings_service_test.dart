// SDK fakes keep all reads and writes in memory.
// ignore_for_file: subtype_of_sealed_class
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/features/dashboard/comentario/services/comment_settings_service.dart';
import 'time_log_query_test.dart' show TestAuth, TestUser;

class SettingsDatabase extends Fake implements FirebaseFirestore {
  final data = <String, Map<String, dynamic>>{};
  final reads = <String>[];
  final writes = <({String path, Map<String, dynamic> data, bool merge})>[];
  bool fail = false;
  @override
  CollectionReference<Map<String, dynamic>> collection(String path) =>
      _Collection(this, path);
}

class _Collection extends Fake
    implements CollectionReference<Map<String, dynamic>> {
  _Collection(this.db, this.path);
  final SettingsDatabase db;
  @override
  final String path;
  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) =>
      _Reference(db, '${this.path}/$path');
}

class _Reference extends Fake
    implements DocumentReference<Map<String, dynamic>> {
  _Reference(this.db, this.path);
  final SettingsDatabase db;
  @override
  final String path;
  @override
  CollectionReference<Map<String, dynamic>> collection(String path) =>
      _Collection(db, '${this.path}/$path');
  @override
  Future<DocumentSnapshot<Map<String, dynamic>>> get(
      [GetOptions? options]) async {
    if (db.fail) throw StateError('offline');
    db.reads.add(path);
    return _Snapshot(db.data[path]);
  }

  @override
  Future<void> set(Map<String, dynamic> data, [SetOptions? options]) async {
    if (db.fail) throw StateError('offline');
    db.writes
        .add((path: path, data: Map.of(data), merge: options?.merge == true));
    db.data[path] = {if (options?.merge == true) ...?db.data[path], ...data};
  }
}

class _Snapshot extends Fake implements DocumentSnapshot<Map<String, dynamic>> {
  _Snapshot(this.value);
  final Map<String, dynamic>? value;
  @override
  bool get exists => value != null;
  @override
  Map<String, dynamic>? data() => value;
}

void main() {
  late SettingsDatabase db;
  late TestAuth auth;
  late CommentSettingsService service;
  setUp(() {
    db = SettingsDatabase();
    auth = TestAuth();
    service = CommentSettingsService(auth: auth, firestore: db);
  });
  test('settings and project labels use the current account and original paths',
      () async {
    db.data['users/a/configuracoes/comentarios_edesk'] = {
      'etiquetas': <String>[]
    };
    final loaded = await service.carregarConfiguracoesComentariosEdesk();
    expect(loaded.exists, isTrue);
    expect(loaded.data()!['etiquetas'], isEmpty);
    await service.carregarEtiquetaProjeto(' 123 ');
    auth.user = TestUser('b');
    expect((await service.carregarConfiguracoesComentariosEdesk()).exists,
        isFalse);
    expect(db.reads, [
      'users/a/configuracoes/comentarios_edesk',
      'users/a/projects/123',
      'users/b/configuracoes/comentarios_edesk'
    ]);
  });
  test(
      'save replaces settings and preserves normalization and model formatting',
      () async {
    db.data['users/a/configuracoes/comentarios_edesk'] = {'old': true};
    await service.salvarConfiguracoesComentariosEdesk(etiquetas: [
      ' Enterprise ',
      ' '
    ], campos: {
      'Enterprise': [
        {'nome': ' Cronograma ', 'intervalo': ' a1:e16 '},
        {'nome': '', 'intervalo': ''}
      ],
      'Removed': []
    }, modelos: [
      {'nome': ' Modelo ', 'conteudo': '  Linha 1\n\tLinha 2  '},
      {'nome': ' ', 'conteudo': 'ignored'}
    ]);
    final write = db.writes.single;
    expect(write.merge, isFalse);
    expect(write.data['etiquetas'], ['Enterprise']);
    expect(write.data['camposExcel'], {
      'Enterprise': [
        {'nome': 'Cronograma', 'intervalo': 'A1:E16'}
      ]
    });
    expect(write.data['modelosDescricao'], [
      {'nome': 'Modelo', 'conteudo': '  Linha 1\n\tLinha 2  '}
    ]);
    expect(write.data['atualizadoEm'], FieldValue.serverTimestamp());
    expect(db.data[write.path], isNot(contains('old')));
  });
  test('project label merges without replacing other project fields', () async {
    db.data['users/a/projects/123'] = {
      'client': 'Customer',
      'estimatedHours': '10:00'
    };
    await service.salvarEtiquetaProjeto(' 123 ', ' Professional ');
    final write = db.writes.single;
    expect(write.path, 'users/a/projects/123');
    expect(write.merge, isTrue);
    expect(write.data['etiquetaComentarioEdesk'], 'Professional');
    expect(write.data['etiquetaComentarioEdeskAtualizadaEm'],
        FieldValue.serverTimestamp());
    expect(db.data[write.path]!['client'], 'Customer');
  });
  test('empty label does nothing and unauthenticated calls retain failure',
      () async {
    auth.user = null;
    await service.salvarEtiquetaProjeto('123', ' ');
    expect(db.writes, isEmpty);
    expect(
        () => service.carregarConfiguracoesComentariosEdesk(), throwsException);
    await expectLater(
        service.salvarEtiquetaProjeto('123', 'Enterprise'), throwsException);
    expect(db.reads, isEmpty);
  });
  test('read and write failures propagate to the existing UI handlers',
      () async {
    db.fail = true;
    await expectLater(
        service.carregarConfiguracoesComentariosEdesk(), throwsStateError);
    await expectLater(
        service.salvarConfiguracoesComentariosEdesk(
            etiquetas: [], campos: {}, modelos: []),
        throwsStateError);
    await expectLater(
        service.salvarEtiquetaProjeto('123', 'Enterprise'), throwsStateError);
  });
}
