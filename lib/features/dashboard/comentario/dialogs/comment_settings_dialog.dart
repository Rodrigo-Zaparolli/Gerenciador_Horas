import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:file_picker/file_picker.dart';
import '../../../../core/platform/local_files.dart';
import '../../../../data/services/file_download.dart';
import '../models/comment_settings_transfer.dart';
import '../../../../core/theme/app_appearance.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/cores_app.dart';
import '../excel_field_edit_dialog.dart';
import '../services/comment_settings_service.dart';

part 'comment_settings_session.dart';
part 'comment_settings_tags.dart';
part 'comment_settings_save.dart';
part 'comment_settings_workspace.dart';
part 'comment_settings_labels_panel.dart';
part 'comment_settings_fields_panel.dart';
part 'comment_settings_templates_panel.dart';
part 'comment_settings_transfer_actions.dart';

/// Edits private copies; only a successful save applies them to the parent.
Future<void> showCommentSettingsDialog(
  BuildContext parentContext, {
  required List<String> etiquetasComentario,
  required Map<String, List<Map<String, String>>> camposExcelPorEtiqueta,
  required List<Map<String, String>> modelosDescricao,
  required String etiquetaSelecionada,
  required SaveCommentSettings salvarConfiguracoesComentariosEdesk,
  required void Function(List<String>, Map<String, List<Map<String, String>>>,
          List<Map<String, String>>)
      onSaved,
}) async {
  await _CommentSettingsSession(
          parentContext,
          etiquetasComentario,
          camposExcelPorEtiqueta,
          modelosDescricao,
          etiquetaSelecionada,
          salvarConfiguracoesComentariosEdesk,
          onSaved)
      .open();
}
