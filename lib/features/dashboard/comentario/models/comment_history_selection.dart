part of '../comentario_modal.dart';

/// Selection passed to the parent, which owns all editor mutations.
class _CommentHistorySelection {
  const _CommentHistorySelection(
      {required this.id,
      required this.dados,
      required this.texto,
      required this.imagem,
      required this.imagens,
      required this.blocos,
      required this.tipo,
      required this.editar});
  final String id, texto;
  final String? imagem, tipo;
  final Map<String, dynamic> dados;
  final List<String> imagens;
  final List<Map<String, String>> blocos;
  final bool editar;
}

Future<_CommentHistorySelection> _resolveCommentHistorySelection(
    _CommentHistorySelection selection,
    DocumentReference<Map<String, dynamic>> document) async {
  final count = _commentPartCount(selection.dados);
  final queueId = selection.dados['queueSnapshotId'];
  Map<String, dynamic> data;
  if (count > 0) {
    data = await FirebaseFirestore.instance.runTransaction((transaction) async {
      final current = (await transaction.get(document)).data();
      if (current == null) throw StateError('Comentario excluido.');
      final currentCount = _commentPartCount(current);
      if (currentCount == 0) return current;

      final parts = <String>[];
      for (var i = 0; i < currentCount; i++) {
        final part =
            await transaction.get(document.collection('content').doc('$i'));
        final value = part.data()?['data'];
        if (value is! String) throw StateError('Conteudo incompleto.');
        parts.add(value);
      }
      final content =
          jsonDecode(utf8.decode(base64Decode(parts.join()))) as Map;
      return {...current, ...Map<String, dynamic>.from(content)};
    });
  } else if (queueId is String && queueId.isNotEmpty) {
    final saved = await FirebaseCommentQueueStore().load(queueId);
    data = {...saved.snapshot, ...selection.dados};
  } else {
    return selection;
  }
  return _CommentHistorySelection(
    id: selection.id,
    dados: data,
    editar: selection.editar,
    texto: data['comentario']?.toString() ?? '',
    imagem: data['imagemBase64'] as String?,
    imagens: (data['imagensBase64'] as List? ?? []).cast<String>(),
    blocos: (data['blocosComentario'] as List? ?? [])
        .whereType<Map>()
        .map((b) => b.map((k, v) => MapEntry(k.toString(), v.toString())))
        .toList(),
    tipo: data['tipoComentario'] as String?,
  );
}

Future<void> _loadCommentHistorySelection(
    BuildContext context,
    _CommentHistorySelection selection,
    DocumentReference<Map<String, dynamic>> document,
    ValueChanged<_CommentHistorySelection> onLoad) async {
  try {
    final restored = await _resolveCommentHistorySelection(selection, document);
    if (context.mounted) onLoad(restored);
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text(
            'Nao foi possivel recuperar o comentario completo. Tente novamente.'),
      ));
    }
  }
}
