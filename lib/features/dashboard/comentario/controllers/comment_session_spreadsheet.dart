part of '../comentario_modal.dart';

/// Spreadsheet operations for a single comment session.
extension _CommentSessionSpreadsheet on _CommentSession {
  Future<List<CommentStage>> loadCommentStages() =>
      _loadProjectCommentStages(project, stageOwner);

  Future<void> carregarExcelProjeto(
    BuildContext dialogContext,
    StateSetter setDialogState, {
    bool refresh = false,
  }) async {
    // =============================================================
    // VALIDAÇÕES
    // =============================================================

    if (carregandoExcel) {
      return;
    }
    final caminho = project.excelLink?.trim() ?? '';
    final intervalo = campoExcelSelecionado?.trim() ?? '';
    if (intervalo.isEmpty) {
      setDialogState(
          () => erroExcel = 'Selecione uma área do Excel para utilizar.');
      return;
    }
    setDialogState(() {
      carregandoExcel = true;
      erroExcel = null;
    });
    try {
      final preview = await CommentTableMirror.load(
          owner: stageOwner ?? '',
          project: project.id,
          reference: caminho,
          range: intervalo,
          refresh: refresh,
          allowed: () =>
              dialogContext.mounted &&
              stageAllowed() &&
              project.excelLink?.trim() == caminho,
          render: () async {
            final service = ProjectExcelPreviewService(projectId: project.id);
            if (kIsWeb) {
              if (caminho.isEmpty ||
                  ProjectFileService.isWebLink(caminho) ||
                  ProjectStorageService.isStorageReference(caminho)) {
                throw StateError(
                    'Selecione a planilha local deste trabalho no editor para gerar o espelho do Excel.');
              }
              return await service.renderRangeAsBase64(
                fileReference: caminho,
                rangeReference: intervalo,
                preserveLayout: true,
              );
            } else {
              if (caminho.isEmpty) {
                throw StateError('Nenhum arquivo Excel vinculado ao projeto.');
              }
              return await renderLocalExcel(caminho, intervalo);
            }
          });
      if (!dialogContext.mounted ||
          !stageAllowed() ||
          campoExcelSelecionado?.trim() != intervalo) {
        return;
      }
      setDialogState(() {
        adicionarImagemAoEditor(preview);
        intervalosExcelAdicionados.add(intervalo);
        imagensExcelBase64.add(preview);
        imagemExcelBase64 = preview;
      });
    } catch (error) {
      if (dialogContext.mounted) {
        setDialogState(() => erroExcel = error.toString());
      }
    } finally {
      if (dialogContext.mounted) {
        setDialogState(() => carregandoExcel = false);
      }
    }
  }
}
