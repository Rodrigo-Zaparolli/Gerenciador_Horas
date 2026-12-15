part of '../comentario_modal.dart';

/// Reads stages for the account that opened the modal. Every asynchronous
/// boundary preserves the original account and workbook checks.
Future<List<CommentStage>> _loadProjectCommentStages(
    ProjectModel project, String? stageOwner) async {
  bool stageAllowed() =>
      stageOwner != null &&
      FirebaseAuth.instance.currentUser?.uid == stageOwner;
  if (!stageAllowed()) throw StateError('A conta mudou.');
  final reference = project.excelLink?.trim() ?? '';
  if (reference.isEmpty) {
    throw StateError(
        'Vincule a planilha deste projeto antes de carregar as etapas.');
  }
  final names = await FirebaseSpreadsheetSheetSettingsStore()
      .load(stageOwner!, project.id, reference);
  if (!stageAllowed()) throw StateError('A conta mudou.');
  return readCommentStages(
      serviceType: project.serviceType,
      sheets: names,
      read: ({String? worksheet, int? firstRow, int? firstColumn}) async {
        if (!stageAllowed() || project.excelLink?.trim() != reference) {
          throw StateError(
              'A conta ou a planilha vinculada mudou. Carregue novamente.');
        }
        final data = await NativeLocalFiles.call('excel-editor-read',
            reference: reference,
            projectId: project.id,
            projectField: 'excelLink',
            serviceType: project.serviceType,
            worksheet: worksheet,
            firstRow: firstRow,
            firstColumn: firstColumn,
            sheetNames: names.isEmpty ? null : names);
        if (!stageAllowed() || project.excelLink?.trim() != reference) {
          throw StateError(
              'A conta ou a planilha vinculada mudou. Carregue novamente.');
        }
        return data;
      });
}
