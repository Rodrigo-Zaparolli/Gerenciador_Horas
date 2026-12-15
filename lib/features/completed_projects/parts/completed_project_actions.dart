part of '../completed_projects_screen.dart';

// Mantém as confirmações antes de reabrir ou excluir registros do histórico.
extension _CompletedProjectActions on _CompletedProjectsScreenState {
  Widget _buildActionControls(
    Map<String, dynamic> project,
  ) {
    final excelLink = _stringValue(
      project,
      'excelLink',
    ).trim();

    final folderPath = _stringValue(
      project,
      'folderPath',
    ).trim();

    final hasExcel = excelLink.isNotEmpty;
    final hasFolder = folderPath.isNotEmpty;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 3,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: CoresApp.textoPrincipal.withValues(alpha: 0.025),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(
          color: CoresDashboard.tabelaBorda.withValues(alpha: 0.65),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (hasFolder)
            _buildActionButton(
              icon: Icons.folder_open_rounded,
              color: CoresApp.destaqueVerde,
              tooltip: 'Abrir pasta do trabalho',
              onPressed: () => _openProjectResource(
                  folderPath, project['id'].toString(),
                  field: 'folderPath'),
            ),
          if (hasExcel)
            _buildActionButton(
              icon: Icons.link_rounded,
              color: CoresApp.destaqueVerde,
              tooltip: 'Abrir arquivo/link',
              onPressed: () => _openProjectResource(
                  excelLink, project['id'].toString(),
                  field: 'excelLink'),
            ),
          _buildActionButton(
            icon: Icons.undo_rounded,
            color: CoresApp.destaqueVerde,
            tooltip: 'Reabrir trabalho',
            onPressed: () => _reopenProject(project),
          ),
          _buildActionButton(
            icon: Icons.visibility_rounded,
            color: CoresApp.destaque,
            tooltip: 'Visualizar trabalho',
            onPressed: () => _viewProject(project),
          ),
          _buildActionButton(
            icon: Icons.delete_outline_rounded,
            color: CoresApp.erro,
            tooltip: 'Excluir do histórico',
            onPressed: () => _deleteProjectFromHistory(project),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required Color color,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    return Tooltip(
      message: tooltip,
      child: IconButton(
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints(
          minWidth: 31,
          minHeight: 31,
        ),
        padding: EdgeInsets.zero,
        splashRadius: 18,
        onPressed: onPressed,
        icon: Icon(
          icon,
          color: color,
          size: TamanhosApp.iconeAcao,
        ),
      ),
    );
  }

  Future<void> _reopenProject(
    Map<String, dynamic> project,
  ) async {
    final id = project['id']?.toString() ?? '';

    if (id.isEmpty) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        AppAppearance.watch(context);
        return AlertDialog(
          backgroundColor: CoresDashboard.tabelaFundo,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: CoresApp.destaqueVerde.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(
                  Icons.undo_rounded,
                  color: CoresApp.destaqueVerde,
                  size: 19,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Reabrir trabalho?',
                  style: TextStyle(
                    color: CoresApp.textoPrincipal,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            'O trabalho "$id" será devolvido para a lista de projetos ativos.',
            style: TextStyle(
              color: CoresApp.textoSecundario,
              fontSize: 11,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(false);
              },
              child: Text(
                'Cancelar',
                style: TextStyle(
                  color: CoresApp.textoSecundario,
                ),
              ),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: CoresApp.destaqueVerde,
                foregroundColor:
                    AppPalette.foregroundOn(CoresApp.destaqueVerde),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
              onPressed: () {
                Navigator.of(context).pop(true);
              },
              icon: const Icon(
                Icons.undo_rounded,
                size: 16,
              ),
              label: const Text(
                'Reabrir',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    try {
      await widget.firebaseService.reopenCompletedProject(id);

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Trabalho $id reaberto com sucesso.',
          ),
          backgroundColor: CoresApp.sucesso,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Erro ao reabrir o trabalho: $e',
          ),
          backgroundColor: CoresApp.erro,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    }
  }

  Future<void> _deleteProjectFromHistory(
    Map<String, dynamic> project,
  ) async {
    final id = project['id']?.toString() ?? '';

    if (id.isEmpty) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        AppAppearance.watch(context);
        return AlertDialog(
          backgroundColor: CoresDashboard.tabelaFundo,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: CoresApp.erro.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(
                  Icons.delete_outline_rounded,
                  color: CoresApp.erro,
                  size: 19,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Excluir do histórico?',
                  style: TextStyle(
                    color: CoresApp.textoPrincipal,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            'O trabalho "$id" será excluído do histórico. '
            'Essa ação não poderá ser desfeita.',
            style: TextStyle(
              color: CoresApp.textoSecundario,
              fontSize: 11,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(false);
              },
              child: Text(
                'Cancelar',
                style: TextStyle(
                  color: CoresApp.textoSecundario,
                ),
              ),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: CoresApp.erro,
                foregroundColor: AppPalette.foregroundOn(CoresApp.erro),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
              onPressed: () {
                Navigator.of(context).pop(true);
              },
              icon: const Icon(
                Icons.delete_outline_rounded,
                size: 16,
              ),
              label: const Text(
                'Excluir',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    try {
      await widget.firebaseService.deleteCompletedProject(id);

      if (!mounted) {
        return;
      }

      _updateCompletedState(() {
        _expandedProjectIds.remove(id);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Trabalho $id removido do histórico.',
          ),
          backgroundColor: CoresApp.sucesso,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Erro ao excluir o trabalho: $e',
          ),
          backgroundColor: CoresApp.erro,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    }
  }
}
