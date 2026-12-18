import 'dart:convert';
import '../../features/admin/account_access_controller.dart';
import 'dart:typed_data';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/platform/native_file_transport.dart';
import 'firebase_service.dart';

bool requiresLegacyProjectRecovery(String? reference, String? projectId) {
  try {
    if (!RegExp(r'^[0-9]{1,20}$').hasMatch(projectId?.trim() ?? '')) {
      return false;
    }
    final uri = Uri.tryParse(reference ?? '');
    if (uri == null ||
        !const {
          'desktop-folder',
          'desktop-file',
          'browser-folder',
          'browser-file'
        }.contains(uri.scheme) ||
        uri.host != 'local' ||
        uri.pathSegments.length != 3) {
      return false;
    }
    return !RegExp(r'^(?:[A-Za-z]:[\\/]|\\\\[^\\]+\\[^\\]+)')
        .hasMatch(uri.pathSegments.last);
  } on FormatException {
    return false;
  }
}

class NativeFilesException implements Exception {
  final String message;
  final String? code;
  const NativeFilesException(this.message, {this.code});
  bool get needsSetup =>
      const {'connection', 'permission', 'timeout', 'update'}.contains(code);
  @override
  String toString() => message;
}

class NativeLocalFiles {
  static Future<Map<String, dynamic>> call(String action,
      {String? reference,
      String? projectId,
      String? projectField,
      String? name,
      String? range,
      String? revision,
      String? worksheet,
      int? firstRow,
      int? firstColumn,
      String? serviceType,
      Map<String, String>? sheetNames,
      String? destination,
      String? requestNumber,
      String? candidate,
      String? sourceReference,
      String? excelReference,
      String? operation,
      Map<String, dynamic>? documentData,
      bool updateImplantation = false,
      List<Map<String, dynamic>>? changes}) async {
    final access = AccountAccessController.instance;
    final module = action.startsWith('orientation-')
        ? 'orientations'
        : action.startsWith('project-move') || action == 'create-folder'
            ? 'projects'
            : 'spreadsheets';
    final writing = {
      'excel-editor-write',
      'project-move-commit',
      'create-folder',
      'link-candidate',
      'orientation-upload',
      'orientation-delete'
    }.contains(action);
    if (!access.allows(module, write: writing)) {
      throw const NativeFilesException(
          'Operacao de arquivos nao liberada para sua conta.');
    }
    final user = FirebaseAuth.instance.currentUser;
    final token = await user?.getIdToken();
    if (token == null) {
      throw const NativeFilesException('Entre novamente na sua conta.');
    }
    if (action.startsWith('orientation-')) {
      final health =
          await nativeFileRequest({'action': 'health', 'interactive': true});
      if (FirebaseAuth.instance.currentUser?.uid != user!.uid) {
        throw const NativeFilesException(
            'A conta mudou. Abra as orientações novamente.');
      }
      if (health['error'] != null) {
        throw NativeFilesException(
            health['message']?.toString() ??
                'Inicie a integração local para acessar os PDFs.',
            code: health['error']?.toString());
      }
      final data = health['data'];
      if (health['status'] != 200 ||
          data is! Map ||
          data['nativeActions'] is! List ||
          !(data['nativeActions'] as List).contains(action)) {
        throw const NativeFilesException(
            'Atualize e reinicie a integração local V01 (pacote 1) para usar sua pasta do SharePoint nas orientações.',
            code: 'update');
      }
    }
    if (requiresLegacyProjectRecovery(reference, projectId)) {
      final health =
          await nativeFileRequest({'action': 'health', 'interactive': true});
      if (FirebaseAuth.instance.currentUser?.uid != user!.uid) {
        throw const NativeFilesException('A conta mudou.');
      }
      if (health['error'] != null) {
        throw NativeFilesException(
            health['message']?.toString() ??
                'Não foi possível acessar a integração.',
            code: health['error']?.toString());
      }
      if (health['status'] != 200 ||
          health['data'] is! Map ||
          (health['data'] as Map)['nativeProjectLinkRecovery'] != true) {
        throw const NativeFilesException(
            'Atualize e reinicie a integração v46 para recuperar os vínculos antigos deste projeto sem selecionar novamente os caminhos já autorizados.',
            code: 'update');
      }
    }
    if (const {'pick-file', 'pick-folder', 'create-folder'}.contains(action)) {
      final health =
          await nativeFileRequest({'action': 'health', 'interactive': true});
      if (FirebaseAuth.instance.currentUser?.uid != user!.uid) {
        throw const NativeFilesException('A conta mudou.');
      }
      if (health['error'] != null) {
        throw NativeFilesException(
            health['message']?.toString() ??
                'Não foi possível acessar a integração local.',
            code: health['error']?.toString());
      }
      if (health['status'] != 200 ||
          health['data'] is! Map ||
          (health['data'] as Map)['durableLocalLinks'] != true) {
        throw const NativeFilesException(
            'Atualize e reinicie a integração v41 para salvar os vínculos permanentes de pasta e planilha.',
            code: 'update');
      }
    }
    final kind = serviceType?.toLowerCase() ?? '';
    if (action == 'excel-editor-sheets' || sheetNames != null) {
      final health =
          await nativeFileRequest({'action': 'health', 'interactive': true})
              .timeout(const Duration(seconds: 4));
      if (FirebaseAuth.instance.currentUser?.uid != user!.uid) {
        throw const NativeFilesException('A conta mudou.');
      }
      if (health['status'] != 200 ||
          health['data'] is! Map ||
          (health['data'] as Map)['nativeSpreadsheetSheetNames'] != true) {
        throw const NativeFilesException(
            'Atualize e reinicie a integração local v34 para configurar os nomes das abas.');
      }
    }
    if (action == 'project-move-prepare') {
      final health =
          await nativeFileRequest({'action': 'health', 'interactive': true})
              .timeout(const Duration(seconds: 4));
      if (FirebaseAuth.instance.currentUser?.uid != user!.uid) {
        throw const NativeFilesException('A conta mudou.');
      }
      final data = health['data'];
      if (health['status'] != 200 ||
          data is! Map ||
          data['projectRootMove'] != true ||
          data['verifiedProjectMove'] != true) {
        throw const NativeFilesException(
            'Atualize e reinicie a integração local v32 para conferir e mover a pasta inteira com todos os arquivos. Nenhum arquivo foi movido.');
      }
    }
    if (action == 'excel-editor-write' &&
        (kind.contains('professional') || kind.contains('profissional'))) {
      final health =
          await nativeFileRequest({'action': 'health', 'interactive': true})
              .timeout(const Duration(seconds: 4));
      if (FirebaseAuth.instance.currentUser?.uid != user!.uid) {
        throw const NativeFilesException('A conta mudou.');
      }
      final capabilities = health['data'];
      if (health['status'] != 200 ||
          capabilities is! Map ||
          capabilities['nativeSpreadsheetLayouts'] is! List ||
          !(capabilities['nativeSpreadsheetLayouts'] as List)
              .contains('professional-maker')) {
        throw const NativeFilesException(
            'Atualize e reinicie a integração local v25 para editar a planilha Professional/Maker. Nenhuma alteração foi enviada.');
      }
    }
    // The preview endpoint is authoritative. A health flag must not block a
    // supported operation or hide the actual file/Excel/permission error.
    // Allow the user to answer the browser's device-access permission prompt.
    final result = await nativeFileRequest({
      'action': action,
      'token': token,
      'reference': reference,
      if (projectId != null) 'projectId': projectId.trim(),
      'name': name,
      'range': range,
      if (worksheet != null) 'worksheet': worksheet,
      if (firstRow != null) 'firstRow': firstRow,
      if (firstColumn != null) 'firstColumn': firstColumn,
      if (serviceType != null) 'serviceType': serviceType,
      if (sheetNames != null) 'sheetNames': sheetNames,
      if (destination != null) 'destination': destination,
      if (requestNumber != null) 'requestNumber': requestNumber,
      if (candidate != null) 'candidate': candidate,
      if (sourceReference != null) 'sourceReference': sourceReference,
      if (excelReference != null) 'excelReference': excelReference,
      if (operation != null) 'operation': operation,
      if (documentData != null) 'documentData': documentData,
      if (updateImplantation) 'updateImplantation': true,
      if (revision != null) 'revision': revision,
      if (changes != null) 'changes': changes,
      'interactive': true
    });
    if (FirebaseAuth.instance.currentUser?.uid != user!.uid) {
      throw const NativeFilesException('A conta mudou. Selecione novamente.');
    }
    if (result['error'] != null) {
      throw NativeFilesException(
          result['message']?.toString() ??
              'Não foi possível acessar a integração local.',
          code: result['error']?.toString());
    }
    final data = result['data'];
    if (action == 'project-document' &&
        data is Map &&
        data['message'] == 'Ação local inválida.') {
      throw const NativeFilesException(
          'Atualize e reinicie a integração v73 para usar o cronograma, Plano de Projeto e relatório.',
          code: 'update');
    }
    if (data is! Map<String, dynamic>) {
      throw const NativeFilesException(
          'Resposta inválida da integração local.');
    }
    if (result['status'] != 200) {
      if (action == 'excel-editor-preview' &&
          data['message'] == 'Ação local inválida.') {
        throw const NativeFilesException(
            'Atualize e reinicie a integração local v28 para calcular a prévia da porcentagem.');
      }
      if (const {'link-status', 'discover-workbooks', 'link-candidate'}
              .contains(action) &&
          data['message'] == 'Ação local inválida.') {
        throw const NativeFilesException(
            'Atualize e reinicie a integração local para verificar e vincular planilhas na pasta do projeto.',
            code: 'update');
      }
      if (action == 'authorize' && data['message'] == 'Ação local inválida.') {
        throw const NativeFilesException(
            'Atualize e reinicie a integração local v26 para autorizar os vínculos nesta janela.');
      }
      if (action.startsWith('project-move-') &&
          data['message'] == 'Ação local inválida.') {
        throw const NativeFilesException(
            'Atualize e reinicie a integração local para a versão project-destinations-24 para mover pastas de projetos finalizados.');
      }
      if (action.startsWith('excel-editor-') &&
          data['message'] == 'Ação local inválida.') {
        throw const NativeFilesException(
            'Atualize a integração local para usar o editor da planilha.');
      }
      if (action == 'preview' &&
          result['status'] == 400 &&
          data['message'] == 'Ação local inválida.') {
        throw const NativeFilesException(
            'A integração ativa não possui o espelho do Excel. Atualize e reinicie a abertura local neste computador.');
      }
      throw NativeFilesException(
          data['message']?.toString() ?? 'Não foi possível abrir o arquivo.',
          code: data['errorCode']?.toString());
    }
    final resolved = data['reference'];
    if (data['cancelled'] != true &&
        projectId != null &&
        projectId.trim().isNotEmpty &&
        projectField != null &&
        reference != null &&
        resolved is String &&
        resolved != reference) {
      try {
        await FirebaseService()
            .upgradeProjectLocalReference(projectId.trim(),
                field: projectField, previous: reference, resolved: resolved)
            .timeout(const Duration(seconds: 15));
      } catch (_) {
        throw const NativeFilesException(
            'O recurso foi acessado, mas o vínculo recuperado ainda não foi confirmado no projeto. Confira a conexão e tente novamente.');
      }
    }
    return data;
  }

  static Future<Uint8List> read(String reference, {String? projectId}) async =>
      base64Decode((await call('read',
          reference: reference,
          projectId: projectId,
          projectField: 'excelLink'))['base64'] as String);
}
