import '../projects/dialogs/spreadsheet_mirror.dart';
import 'email_document.dart';
import 'email_workbook.dart';

/// Parsed workbook data only; manual message edits and attachments stay separate.
class EmailWorkbookMirror {
  static String section(bool professional, bool enterprise) =>
      'email-workbook|$professional|$enterprise';
  static EmailWorkbookData? read(
      String? owner, String project, String reference,
      {required bool professional,
      required bool enterprise,
      String? revision}) {
    final data = SpreadsheetMirror.read(
        owner, project, reference, section(professional, enterprise),
        revision: revision);
    if (data == null) return null;
    try {
      List<EmailContact> contacts(String key) => (data[key] as List)
          .map(
              (c) => EmailContact.fromJson(Map<String, dynamic>.from(c as Map)))
          .toList();
      return EmailWorkbookData(
          Map<String, String>.from(data['fields'] as Map), contacts('contacts'),
          externalRecipients: contacts('external'),
          internalRecipients: contacts('internal'));
    } catch (_) {
      return null;
    }
  }

  static bool save(String? owner, String project, String reference,
          EmailWorkbookData data,
          {required bool professional,
          required bool enterprise,
          String? revision}) =>
      SpreadsheetMirror.save(
          owner,
          project,
          reference,
          section(professional, enterprise),
          {
            'fields': data.fields,
            'contacts': data.contacts.map((c) => c.toJson()).toList(),
            'external': data.externalRecipients.map((c) => c.toJson()).toList(),
            'internal': data.internalRecipients.map((c) => c.toJson()).toList(),
          },
          revision: revision);
}
