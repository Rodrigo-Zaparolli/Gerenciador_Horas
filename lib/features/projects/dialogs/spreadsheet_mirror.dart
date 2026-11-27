import 'dart:convert';
import '../../../core/platform/local_user_state.dart';

/// Last confirmed data on this device. Draft edits never replace this copy.
/// File identity and worksheet configuration are part of the cache key.
class SpreadsheetMirror {
  static void remove(
          String? owner, String project, String reference, String section) =>
      LocalUserState.remove(owner, _key(project, reference, section));
  static String _key(String project, String reference, String section) =>
      'spreadsheet.mirror.${jsonEncode([project, reference, section])}';

  static Map<String, dynamic>? read(
      String? owner, String project, String reference, String section,
      {String? revision}) {
    if (owner == null || owner.isEmpty || reference.isEmpty) return null;
    final entry = LocalUserState.read(owner, _key(project, reference, section));
    if (entry?['schema'] != 1 ||
        entry?['data'] is! Map ||
        DateTime.tryParse('${entry?['storedAt']}') == null ||
        revision != null && entry?['revision'] != revision) {
      return null;
    }
    return Map<String, dynamic>.from(entry!['data'] as Map);
  }

  static bool save(String? owner, String project, String reference,
      String section, Map<String, dynamic> data,
      {String? revision}) {
    if (owner == null || owner.isEmpty || reference.isEmpty) return false;
    return LocalUserState.write(owner, _key(project, reference, section), {
      'schema': 1,
      'storedAt': DateTime.now().toIso8601String(),
      'revision': revision,
      'data': data,
    });
  }
}
