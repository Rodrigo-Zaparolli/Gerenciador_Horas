import 'native_local_files_service.dart';

/// Estado de uma planilha vinculada, como informado pela integração local.
enum SpreadsheetLinkState {
  ok,
  inUse,
  onlineOnly,
  missing,
  notAFile,
  unavailable,
  unauthorized,
  mismatch;

  static SpreadsheetLinkState? parse(Object? value) => switch (value) {
        'ok' => ok,
        'in_use' => inUse,
        'online_only' => onlineOnly,
        'missing' => missing,
        'not_a_file' => notAFile,
        'unavailable' => unavailable,
        'unauthorized' => unauthorized,
        'mismatch' => mismatch,
        _ => null,
      };

  /// Quando faz sentido oferecer "procurar na pasta do projeto".
  bool get canRelink => const {missing, notAFile, unauthorized, mismatch}
      .contains(this);
}

class SpreadsheetLinkStatus {
  const SpreadsheetLinkStatus(this.state, {this.usedBy, this.readOnly = false});
  final SpreadsheetLinkState state;
  final String? usedBy;
  final bool readOnly;

  String get label => switch (state) {
        SpreadsheetLinkState.ok =>
          readOnly ? 'Planilha acessível (somente leitura)' : 'Planilha acessível',
        SpreadsheetLinkState.inUse => (usedBy ?? '').isEmpty
            ? 'Planilha aberta no Excel por outra pessoa'
            : 'Planilha aberta no Excel por $usedBy',
        SpreadsheetLinkState.onlineOnly =>
          'Planilha somente online (OneDrive): sincronize antes de editar',
        SpreadsheetLinkState.missing => 'Planilha não encontrada: foi movida ou apagada',
        SpreadsheetLinkState.notAFile => 'O vínculo não aponta para um arquivo',
        SpreadsheetLinkState.unavailable => 'Planilha indisponível no momento',
        SpreadsheetLinkState.unauthorized =>
          'Vínculo não autorizado neste computador',
        SpreadsheetLinkState.mismatch => 'O vínculo não corresponde ao arquivo salvo',
      };

  static SpreadsheetLinkStatus? fromJson(Map<String, dynamic> json) {
    final state = SpreadsheetLinkState.parse(json['state']);
    if (state == null) return null;
    return SpreadsheetLinkStatus(state,
        usedBy: json['usedBy'] is String ? json['usedBy'] as String : null,
        readOnly: json['readOnly'] == true);
  }
}

class WorkbookCandidate {
  const WorkbookCandidate(
      {required this.name, required this.size, this.modified, this.match});
  final String name;
  final int size;
  final DateTime? modified;

  /// 'request' (número no nome do arquivo), 'folder' (número na pasta) ou nulo.
  final String? match;

  bool get isLikely => match != null;

  static WorkbookCandidate? fromJson(Object? value) {
    if (value is! Map || value['name'] is! String) return null;
    return WorkbookCandidate(
        name: value['name'] as String,
        size: value['size'] is int ? value['size'] as int : 0,
        modified: DateTime.tryParse('${value['modified']}'),
        match: value['match'] is String ? value['match'] as String : null);
  }
}

typedef LocalFilesCall = Future<Map<String, dynamic>> Function(String action,
    {String? reference,
    String? projectId,
    String? requestNumber,
    String? candidate});

Future<Map<String, dynamic>> _nativeCall(String action,
        {String? reference,
        String? projectId,
        String? requestNumber,
        String? candidate}) =>
    NativeLocalFiles.call(action,
        reference: reference,
        projectId: projectId,
        requestNumber: requestNumber,
        candidate: candidate);

/// Consulta e religa planilhas pela integração local. Falhas na consulta nunca
/// bloqueiam o usuário: o estado simplesmente fica desconhecido (null).
class SpreadsheetLinkService {
  SpreadsheetLinkService({LocalFilesCall? call}) : _call = call ?? _nativeCall;
  final LocalFilesCall _call;

  static bool isDesktopFile(String? reference) =>
      (reference ?? '').startsWith('desktop-file://');
  static bool isDesktopFolder(String? reference) =>
      (reference ?? '').startsWith('desktop-folder://');

  Future<SpreadsheetLinkStatus?> status(String? reference,
      {String? projectId}) async {
    if (!isDesktopFile(reference)) return null;
    try {
      return SpreadsheetLinkStatus.fromJson(
          await _call('link-status', reference: reference, projectId: projectId));
    } catch (_) {
      return null;
    }
  }

  /// Planilhas dentro da pasta do projeto, as mais prováveis primeiro.
  /// Devolve null se a consulta não pôde ser feita.
  Future<List<WorkbookCandidate>?> discover(String? folderReference,
      {String? requestNumber, String? projectId}) async {
    if (!isDesktopFolder(folderReference)) return null;
    try {
      final data = await _call('discover-workbooks',
          reference: folderReference,
          projectId: projectId,
          requestNumber: requestNumber);
      if (data['state'] != 'ok' || data['candidates'] is! List) return null;
      return [
        for (final item in data['candidates'] as List)
          if (WorkbookCandidate.fromJson(item) case final candidate?) candidate
      ];
    } catch (_) {
      return null;
    }
  }

  /// Vincula a candidata escolhida e devolve a nova referência. Erros sobem
  /// ao chamador, porque esta é uma ação explícita do usuário.
  Future<String> link(String folderReference, String candidate) async {
    final data = await _call('link-candidate',
        reference: folderReference, candidate: candidate);
    final reference = data['reference'];
    if (reference is! String || !isDesktopFile(reference)) {
      throw const NativeFilesException('A integração não confirmou o vínculo.');
    }
    return reference;
  }
}
