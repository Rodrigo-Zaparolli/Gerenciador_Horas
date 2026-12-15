import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../../../data/services/file_download.dart';

String adminCsv(Iterable<List<Object?>> rows) {
  String cell(Object? value) {
    var text = value?.toString() ?? '';
    // A quoted CSV cell can still be executed as an Excel formula.
    if (RegExp(r'^\s*[=+@\-\t\r]').hasMatch(text)) text = "'$text";
    return '"${text.replaceAll('"', '""')}"';
  }

  return rows.map((r) => r.map(cell).join(';')).join('\r\n');
}

Future<void> exportAdminCsv(String name, Iterable<List<Object?>> rows) async {
  final csv = adminCsv(rows);
  if (kIsWeb) {
    downloadBytes(
        fileName: name,
        bytes: Uint8List.fromList(utf8.encode('\ufeff$csv')),
        mimeType: 'text/csv;charset=utf-8');
  } else {
    await Clipboard.setData(ClipboardData(text: csv));
  }
}
