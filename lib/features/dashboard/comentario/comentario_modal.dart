import '../../admin/account_access_controller.dart';
import '../../admin/usage_recorder.dart';
import 'comment_additional_block.dart';
import 'comment_blocks.dart';
import 'comment_formatting.dart';
import 'comment_work_percentages.dart';
import 'services/comment_table_mirror.dart';
import 'services/comment_clipboard_document.dart';
import 'services/comment_image_document.dart';
import '../../comment_queue/comment_queue.dart';
import '../../comment_queue/comment_queue_store.dart';
import '../../comment_queue/comment_queue_dialog.dart';
import 'comment_attachment_strip.dart';
import 'client_contacts.dart';
import 'comment_contact_insert.dart';
import '../../../core/config/pilot_feature_access.dart';
import 'comment_template.dart';
import 'comment_reference_correction.dart';
import '../../../domain/models/comment_category.dart';
import 'controllers/comment_reference_controller.dart';
import 'widgets/comment_reference_panels.dart';
import 'comment_stage.dart';
import 'comment_stage_panel.dart';
import 'comment_stage_source.dart';
import '../../../data/services/native_local_files_service.dart';
import '../../projects/dialogs/spreadsheet_sheet_settings.dart';
import 'dialogs/comment_settings_dialog.dart';
import 'services/comment_settings_service.dart';
import 'standalone_percentage_dialog.dart';
import '../../../shared/widgets/writing_review.dart';
import 'comment_writing_review.dart';
import '../../../data/services/project_update_service.dart';
import 'comment_save_gate.dart';
import '../../../core/platform/comment_paste.dart';
import '../../../core/platform/comment_editor.dart';
import 'comment_paste_action.dart';
import 'comment_tab.dart';
import '../../edesk/comment_document_snapshot.dart';
import '../../edesk/comment_delta_html.dart';
import '../../../data/services/recoverable_draft.dart';
import 'package:gerenciador_horas/shared/widgets/recovery_error.dart';
import 'package:gerenciador_horas/core/theme/app_visuals.dart';
import 'package:gerenciador_horas/core/theme/app_appearance.dart';
import 'package:gerenciador_horas/core/theme/app_palette.dart';
import 'comment_percentage.dart';
import 'package:gerenciador_horas/data/services/project_file_service.dart';
import 'comment_body_viewport.dart';
import 'comment_type_selector.dart';
import 'comment_editor_images.dart';
import 'comment_editor_toolbar.dart';
import 'dart:async';
import 'dart:convert';
import 'package:gerenciador_horas/core/platform/excel_preview.dart';
import 'package:gerenciador_horas/data/services/project_excel_preview_service.dart';
import 'package:gerenciador_horas/data/services/project_storage_service.dart';
import 'dart:ui' as ui;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gerenciador_horas/data/services/edesk_service.dart';
import 'package:gerenciador_horas/domain/models/project_model.dart';
import 'package:gerenciador_horas/core/theme/cores_app.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pasteboard/pasteboard.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_quill_extensions/flutter_quill_extensions.dart'
    as quill_extensions;

part 'controllers/comment_session.dart';
part 'controllers/comment_session_editor.dart';
part 'controllers/comment_session_settings.dart';
part 'controllers/comment_session_persistence.dart';
part 'controllers/comment_session_delivery.dart';
part 'controllers/comment_session_spreadsheet.dart';
part 'controllers/comment_session_history.dart';
part 'widgets/comment_workspace.dart';
part 'widgets/comment_workspace_header.dart';
part 'widgets/comment_workspace_options.dart';
part 'widgets/comment_workspace_stages.dart';
part 'widgets/comment_workspace_editor_actions.dart';
part 'widgets/comment_workspace_editor_toolbar.dart';
part 'widgets/comment_workspace_editor_document.dart';
part 'widgets/comment_workspace_attachments.dart';
part 'widgets/comment_workspace_footer.dart';
part 'controllers/comment_rich_text_controller.dart';
part 'models/comment_format.dart';
part 'widgets/comment_color_item.dart';
part 'services/comment_stage_loader.dart';
part 'services/comment_indicator_image.dart';
part 'dialogs/comment_history_dialog.dart';
part 'widgets/comment_history_panel.dart';
part 'models/comment_history_selection.dart';

// Intent exclusivo para interceptar Ctrl+V no editor de comentários.
// Isso permite ler texto e imagem do clipboard do Windows no mesmo paste.
class _ColarComentarioIntent extends Intent {
  const _ColarComentarioIntent();
}

/// Public entry point retained for all existing callers.
class ComentarioModal {
  static void show(BuildContext context, ProjectModel project,
          {String initialText = ''}) {
    if (!AccountAccessController.instance.allows('comments')) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Comentarios nao liberados para sua conta.')));
      return;
    }
    unawaited(UsageRecorder.instance.record('comments', 'comment_open'));
    _CommentSession(context, project, initialText).open();
  }
}
