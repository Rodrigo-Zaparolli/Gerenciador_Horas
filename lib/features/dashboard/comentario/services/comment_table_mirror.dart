import '../../../projects/dialogs/spreadsheet_mirror.dart';

/// Images belong to an account, project, workbook, range and confirmed revision.
/// Keeping the image here (rather than in a modal) allows the next comment to
/// reuse it. Failed/cancelled reads never replace the last confirmed copy.
class CommentTableMirror {
  static Future<String> load({
    required String owner,
    required String project,
    required String reference,
    required String range,
    required bool Function() allowed,
    required Future<String> Function() render,
    bool refresh = false,
  }) async {
    if (!allowed()) throw StateError('A conta ou a planilha mudou.');
    final revision = SpreadsheetMirror.read(owner, project, reference, 'snapshot')?['revision'] as String?;
    final section = 'comment-table|${range.trim().toUpperCase()}';
    if (!refresh) {
      final copy = SpreadsheetMirror.read(owner, project, reference, section, revision: revision);
      final image = copy?['image'];
      if (image is String && image.isNotEmpty) return image;
    }
    final image = await render();
    if (!allowed()) throw StateError('A conta ou a planilha mudou.');
    if (image.isEmpty) throw StateError('O Excel não retornou a tabela.');
    SpreadsheetMirror.save(owner, project, reference, section, {'image': image}, revision: revision);
    return image;
  }
}
