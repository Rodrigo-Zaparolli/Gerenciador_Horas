part of '../tabela_projetos_widget.dart';

/// Entry point keeps the table action and original dialog lifetime intact.
extension _ProjectTableWorkEditor on _TabelaProjetosWidgetState {
  void _showLinksDialog(ProjectModel project) {
    _ProjectWorkEditorSession(this, project).open();
  }
}
