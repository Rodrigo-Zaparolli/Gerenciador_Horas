import '../../../data/services/project_update_service.dart';
import '../../../domain/models/comment_category.dart';

String normalizeCommentField(String text) {
  const accents = 'áàâãäéèêëíìîïóòôõöúùûüç';
  const plain = 'aaaaaeeeeiiiiooooouuuuc';
  var result = text.toLowerCase();
  for (var i = 0; i < accents.length; i++) {
    result = result.replaceAll(accents[i], plain[i]);
  }
  return result.replaceAll(RegExp('[^a-z0-9]+'), ' ').trim();
}

String? commentReferenceStage(String text) =>
    RegExp(r'Etapa\s+atual\s+do\s+projeto\s*:\s*([^\r\n]+)',
            caseSensitive: false)
        .firstMatch(text)
        ?.group(1)
        ?.trim();

class SentCommentReference {
  SentCommentReference(this.id, this.sentAt, this.data);
  final String id;
  final DateTime sentAt;
  final Map<String, dynamic> data;
  bool get isVacationNotice => isVacationComment(data);
  String get text => data['comentario']?.toString() ?? '';
  String? get stage =>
      commentReferenceStage(text) ?? data['etapaComentario']?.toString();
  static List<SentCommentReference> confirmed(
      Iterable<Map<String, dynamic>> rows) {
    final result = <SentCommentReference>[];
    for (final row in rows) {
      if (row['status']?.toString().trim().toLowerCase() != 'enviado') continue;
      DateTime? date;
      for (final field in [
        'enviadoEm',
        'dataHora',
        'criadoEm',
        'updatedAt',
        'data'
      ]) {
        date ??= ProjectUpdateService.parseDate(row[field]);
      }
      if (date != null) {
        result
            .add(SentCommentReference(row['id']?.toString() ?? '', date, row));
      }
    }
    result.sort((a, b) {
      final order = b.sentAt.compareTo(a.sentAt);
      return order == 0 ? a.id.compareTo(b.id) : order;
    });
    return result;
  }
}

class CommentDateDifference {
  const CommentDateDifference(this.label, this.previous, this.current,
      {this.start = -1, this.length = 0});
  final String label, previous, current;
  final int start, length;
}

class CommentDateComparison {
  CommentDateComparison(String previous, String current) {
    final oldFields = _fields(previous), newFields = _fields(current);
    for (final entry in newFields.entries) {
      final before = oldFields[entry.key];
      if (before == null || before.dates.length != entry.value.dates.length) {
        continue;
      }
      comparableFields++;
      for (var i = 0; i < before.dates.length; i++) {
        if (before.dates[i] != entry.value.dates[i]) {
          differences.add(CommentDateDifference(
              entry.value.label, before.dates[i], entry.value.dates[i],
              start: entry.value.positions[i], length: entry.value.lengths[i]));
        }
      }
    }
  }
  int comparableFields = 0;
  final List<CommentDateDifference> differences = [];
  static final datePattern =
      RegExp(r'\b(?:\d{2}/\d{2}/\d{4}|\d{4}-\d{2}-\d{2})\b');
  static String? validDate(String text) {
    final parts = text.contains('/')
        ? text.split('/').reversed.toList()
        : text.split('-');
    final y = int.parse(parts[0]),
        m = int.parse(parts[1]),
        d = int.parse(parts[2]);
    final date = DateTime.utc(y, m, d);
    if (date.year != y || date.month != m || date.day != d) return null;
    return '${d.toString().padLeft(2, '0')}/${m.toString().padLeft(2, '0')}/${y.toString().padLeft(4, '0')}';
  }

  static Map<
      String,
      ({
        String label,
        List<String> dates,
        List<int> positions,
        List<int> lengths
      })> _fields(String text) {
    final result = <String,
        ({
      String label,
      List<String> dates,
      List<int> positions,
      List<int> lengths
    })>{};
    final duplicate = <String>{};
    String previousLine = '';
    for (final lineMatch in RegExp(r'[^\r\n]+').allMatches(text)) {
      final line = lineMatch.group(0)!;
      final matches = datePattern.allMatches(line).toList();
      if (matches.isEmpty) {
        previousLine = line.trim();
        continue;
      }
      var label = line
          .substring(0, matches.first.start)
          .replaceAll('\uFFFC', '')
          .trim();
      if (label.isEmpty) label = previousLine;
      label = label.replaceAll(RegExp(r'^[\s•*\-–]+|[\s:\-–]+$'), '').trim();
      final key = normalizeCommentField(label);
      previousLine = '';
      if (key.length < 3 || duplicate.contains(key)) continue;
      final dates = matches.map((m) => validDate(m.group(0)!)).toList();
      if (dates.any((d) => d == null)) continue;
      if (result.containsKey(key)) {
        result.remove(key);
        duplicate.add(key);
        continue;
      }
      result[key] = (
        label: label,
        dates: dates.cast<String>(),
        positions: matches.map((m) => lineMatch.start + m.start).toList(),
        lengths: matches.map((m) => m.end - m.start).toList()
      );
    }
    return result;
  }
}
