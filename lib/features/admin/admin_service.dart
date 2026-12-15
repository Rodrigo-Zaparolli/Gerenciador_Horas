import '../../data/services/edesk_integration.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'account_policy.dart';

/// Administrative operations use Firestore rules, never a local Admin key.
class AdminService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  Future<Map<String, dynamic>> users({String? cursor}) async {
    Query<Map<String, dynamic>> query =
        _db.collection('usage_profiles').orderBy(FieldPath.documentId);
    if (cursor != null) query = query.startAfter([cursor]);
    final docs =
        (await query.limit(101).get(const GetOptions(source: Source.server)))
            .docs;
    final users = <Map<String, dynamic>>[];
    final policies = await Future.wait(docs.take(100).map((doc) => _db
        .collection('admin_access')
        .doc(doc.id)
        .get(const GetOptions(source: Source.server))));
    for (var i = 0; i < policies.length; i++) {
      final doc = docs[i];
      final data = doc.data();
      if (data['deleted'] == true) continue;
      users.add({
        ...data,
        'uid': doc.id,
        'lastActivityAt': _iso(data['lastAt']),
        'createdAt': _iso(data['createdAt']),
        'lastLoginAt': _iso(data['lastLoginAt']),
        'policy':
            AccountPolicy.fromMap(policies[i].data() ?? {}, uid: doc.id).toMap()
      });
    }
    return {'users': users, 'cursor': docs.length > 100 ? docs[99].id : null};
  }

  Future<Map<String, dynamic>> activity(String uid, DateTime from, DateTime to,
      {String? cursor}) async {
    Query<Map<String, dynamic>> query = _db
        .collection('usage_profiles')
        .doc(uid)
        .collection('events')
        .where('at', isGreaterThanOrEqualTo: Timestamp.fromDate(from))
        .where('at', isLessThanOrEqualTo: Timestamp.fromDate(to))
        .orderBy('at', descending: true);
    if (cursor != null) {
      final previous = await _db
          .collection('usage_profiles')
          .doc(uid)
          .collection('events')
          .doc(cursor)
          .get();
      if (!previous.exists)
        throw StateError('Página expirada. Recarregue o histórico.');
      query = query.startAfterDocument(previous);
    }
    final docs =
        (await query.limit(101).get(const GetOptions(source: Source.server)))
            .docs;
    return {
      'events': [
        for (final doc in docs.take(100))
          {...doc.data(), 'id': doc.id, 'at': _iso(doc.data()['at'])}
      ],
      'cursor': docs.length > 100 ? docs[99].id : null
    };
  }

  Future<Map<String, dynamic>> save(
      String uid, Map<String, dynamic> policy) async {
    final actor = FirebaseAuth.instance.currentUser?.uid;
    if (actor == null || uid == actor || uid == adminOwnerUid) {
      throw StateError(
          'Esta conta está protegida contra alteração por este painel.');
    }
    final modules = Map<String, dynamic>.from(policy['modules'] as Map);
    if (modules['projects'] != 'edit' &&
        ['hours', 'comments', 'spreadsheets', 'completed']
            .any((m) => modules[m] == 'edit')) {
      throw StateError(
          'Para restringir Projetos, ajuste tambem Horas, Comentarios, Planilhas e Finalizados para leitura ou sem acesso.');
    }
    final reference = _db.collection('admin_access').doc(uid);
    final audit = _db.collection('admin_audit').doc();
    final saved = await _db.runTransaction<Map<String, dynamic>>((tx) async {
      final current = AccountPolicy.fromMap(
          (await tx.get(reference)).data() ?? {},
          uid: uid);
      if (current.revision != policy['revision'])
        throw StateError('As permissões mudaram. Recarregue antes de salvar.');
      final next = {
        ...policy,
        'revision': current.revision + 1,
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': actor,
        'auditId': audit.id
      };
      tx.set(reference, next);
      tx.set(audit, {
        'actor': actor,
        'target': uid,
        'at': FieldValue.serverTimestamp(),
        'revision': current.revision + 1,
        'operation': 'access_updated'
      });
      return {...policy, 'revision': current.revision + 1};
    });
    return {'policy': saved};
  }

  Future<void> deleteUser(String uid, String confirmation) async {
    final actor = FirebaseAuth.instance.currentUser?.uid;
    if (actor != adminOwnerUid || uid == actor || uid == adminOwnerUid) {
      throw StateError('Esta conta esta protegida contra exclusao.');
    }
    const endpoint = String.fromEnvironment('ADMIN_API_URL');
    final uri = Uri.tryParse(endpoint);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      throw StateError(
          'A exclusao de contas exige configurar o servidor administrativo seguro. Nenhum usuario foi excluido.');
    }
    final result = await EdeskIntegrationApi.call(
      '/api/admin/users/${Uri.encodeComponent(uid)}/delete',
      body: {'confirmed': true, 'confirmation': confirmation.trim()},
      timeout: const Duration(seconds: 45),
      baseUrl: endpoint,
    );
    if (result['deleted'] != true || result['uid'] != uid) {
      throw StateError('A exclusao do usuario nao foi confirmada.');
    }
  }

  static String? _iso(dynamic value) => value is Timestamp
      ? value.toDate().toUtc().toIso8601String()
      : value?.toString();
  void dispose() {}
}
