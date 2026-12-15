import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../data/services/time_log_store.dart';
import '../../domain/models/dashboard_models.dart';
import '../../domain/models/project_model.dart';
import '../admin/account_access_controller.dart';
import 'hours_data.dart';

/// Session-local snapshot only. No global cache, collection-group reads or writes.
class HoursQueryService {
  HoursQueryService(
      {FirebaseFirestore? database, FirebaseAuth? auth, TimeLogStore? store})
      : database = database ?? FirebaseFirestore.instance,
        auth = auth ?? FirebaseAuth.instance,
        store = store ?? TimeLogStore(firestore: database, auth: auth),
        _ownsStore = store == null;
  final FirebaseFirestore database;
  final FirebaseAuth auth;
  final TimeLogStore store;
  final bool _ownsStore;
  void dispose() {
    if (_ownsStore) store.dispose();
  }

  Future<HoursSnapshot> load(
      {required String uid,
      required bool Function() alive,
      void Function(int done, int total)? progress}) async {
    void check() {
      if (!alive() ||
          auth.currentUser?.uid != uid ||
          !AccountAccessController.instance.allows('hours') ||
          !AccountAccessController.instance.allows('projects')) {
        throw StateError(
            'A conta ou as permissões mudaram. Reabra a Central de Horas.');
      }
    }

    check();
    final owner = database.collection('users').doc(uid);
    final projects = <String, HoursProject>{};
    final warnings = <String>[];
    for (final collection in ['projects', 'completed_projects']) {
      check();
      if (collection == 'completed_projects' &&
          !AccountAccessController.instance.allows('completed')) {
        warnings
            .add('Projetos finalizados não incluídos: acesso indisponível.');
        continue;
      }
      QueryDocumentSnapshot<Map<String, dynamic>>? cursor;
      do {
        Query<Map<String, dynamic>> query = owner
            .collection(collection)
            .orderBy(FieldPath.documentId)
            .limit(200);
        if (cursor != null) query = query.startAfterDocument(cursor);
        final page = await query
            .get(const GetOptions(source: Source.server))
            .timeout(const Duration(seconds: 30));
        check();
        for (final doc in page.docs) {
          final data = doc.data();
          final id = (data['id']?.toString().trim().isNotEmpty ?? false)
              ? data['id'].toString().trim()
              : doc.id;
          if (id.contains('/') || id.isEmpty) {
            warnings.add('Cadastro ${doc.id} com ID inválido.');
            continue;
          }
          if (projects.containsKey(id)) {
            warnings.add(
                'Projeto $id aparece mais de uma vez. Foi mantido o cadastro ativo/primeiro; as horas não foram duplicadas.');
            continue;
          }
          projects[id] = HoursProject(
              ProjectModel.fromJson({...data, 'id': id}),
              archived: collection == 'completed_projects');
        }
        cursor = page.docs.length == 200 ? page.docs.last : null;
      } while (cursor != null);
    }
    final logs = <TimeLog>[];
    final ids = projects.keys.toList();
    var done = 0;
    // Limit concurrent project reads; pages and progress do not create listeners.
    for (var offset = 0; offset < ids.length; offset += 4) {
      await Future.wait(ids.skip(offset).take(4).map((id) async {
        try {
          QueryDocumentSnapshot<Map<String, dynamic>>? cursor;
          do {
            check();
            final page = await store.readHistoryPage(id, after: cursor);
            check();
            logs.addAll(page.logs);
            cursor = page.next;
          } while (cursor != null);
        } catch (_) {
          check();
          warnings.add(
              'Histórico do projeto $id incompleto. Atualize para tentar novamente.');
        }
        done++;
        if (alive()) progress?.call(done, ids.length);
      }));
    }
    check();
    final operations = <Map<String, dynamic>>[];
    if (AccountAccessController.instance.allows('edesk')) {
      try {
        final result = await owner
            .collection('edesk_operations')
            .orderBy('created', descending: true)
            .limit(200)
            .get(const GetOptions(source: Source.server))
            .timeout(const Duration(seconds: 12));
        check();
        operations.addAll(result.docs.map((d) => d.data()));
      } catch (_) {
        check();
        warnings.add(
            'Histórico de operações E-Desk indisponível. Isso não altera as horas cadastradas.');
      }
    }
    return HoursSnapshot(List.unmodifiable(projects.values), logs,
        warnings: List.unmodifiable(warnings), operations: operations);
  }
}
