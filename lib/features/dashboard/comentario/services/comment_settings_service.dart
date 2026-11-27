import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

typedef SaveCommentSettings = Future<void> Function({
  required List<String> etiquetas,
  required Map<String, List<Map<String, String>>> campos,
  required List<Map<String, String>> modelos,
});

/// Keeps the existing per-user paths, replace/merge semantics and timestamps.
/// Optional SDK instances allow tests without connecting to Firebase.
class CommentSettingsService {
  CommentSettingsService({FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _auth = auth,
        _firestore = firestore;
  final FirebaseAuth? _auth;
  final FirebaseFirestore? _firestore;

  Future<DocumentSnapshot<Map<String, dynamic>>>
      carregarConfiguracoesComentariosEdesk() =>
          _configuracaoComentariosEdeskRef().get();

  Future<DocumentSnapshot<Map<String, dynamic>>> carregarEtiquetaProjeto(
          String projectId) =>
      _projetoEdeskRef(projectId).get();

  DocumentReference<Map<String, dynamic>> _configuracaoComentariosEdeskRef() {
    final user = (_auth ?? FirebaseAuth.instance).currentUser;

    if (user == null) {
      throw Exception('Usuário não autenticado.');
    }

    return (_firestore ?? FirebaseFirestore.instance)
        .collection('users')
        .doc(user.uid)
        .collection('configuracoes')
        .doc('comentarios_edesk');
  }

  Future<void> salvarConfiguracoesComentariosEdesk({
    required List<String> etiquetas,
    required Map<String, List<Map<String, String>>> campos,
    required List<Map<String, String>> modelos,
  }) async {
    final etiquetasLimpas = etiquetas
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList();

    final camposFirebase = <String, dynamic>{};

    for (final etiqueta in etiquetasLimpas) {
      final lista = campos[etiqueta] ?? const [];

      camposFirebase[etiqueta] = lista
          .map(
            (campo) => {
              'nome': campo['nome']?.trim() ?? '',
              'intervalo': campo['intervalo']?.trim().toUpperCase() ?? '',
            },
          )
          .where(
            (campo) =>
                campo['nome']!.isNotEmpty || campo['intervalo']!.isNotEmpty,
          )
          .toList();
    }

    final modelosFirebase = modelos
        .map(
          (modelo) => {
            'nome': modelo['nome']?.trim() ?? '',
            'conteudo': modelo['conteudo'] ?? '',
          },
        )
        .where((modelo) => modelo['nome']!.isNotEmpty)
        .toList();

// Substitui completamente a configuração.
// Assim, etiquetas e campos excluídos também são removidos do Firebase.
    await _configuracaoComentariosEdeskRef().set(
      {
        'etiquetas': etiquetasLimpas,
        'camposExcel': camposFirebase,
        'modelosDescricao': modelosFirebase,
        'atualizadoEm': FieldValue.serverTimestamp(),
      },
    );
  }

  DocumentReference<Map<String, dynamic>> _projetoEdeskRef(String projectId) {
    final user = (_auth ?? FirebaseAuth.instance).currentUser;
    if (user == null) {
      throw Exception('Usuário não autenticado.');
    }
    return (_firestore ?? FirebaseFirestore.instance)
        .collection('users')
        .doc(user.uid)
        .collection('projects')
        .doc(projectId.trim());
  }

  Future<void> salvarEtiquetaProjeto(String projectId, String etiqueta) async {
    final valor = etiqueta.trim();
    if (valor.isEmpty) return;

    await _projetoEdeskRef(projectId).set(
      {
        'etiquetaComentarioEdesk': valor,
        'etiquetaComentarioEdeskAtualizadaEm': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }
}
