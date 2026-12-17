import 'comment_date_comparison.dart';

/// Only progress fields are compared: discounts, margins and prose are not
/// percentages of project completion and must never be overwritten.
class CommentPercentageComparison {
  CommentPercentageComparison(String previous, String current) {
    final oldFields = _fields(previous), newFields = _fields(current);
    for (final entry in newFields.entries) {
      final before = oldFields[entry.key];
      if (before == null) continue;
      comparableFields++;
      if (before.value != entry.value.value) {
        differences.add(CommentDateDifference(
            entry.value.label, before.value, entry.value.value,
            start: entry.value.start, length: entry.value.length));
      }
    }
  }
  int comparableFields = 0;
  final List<CommentDateDifference> differences = [];
  static final pattern = RegExp(r'\b\d{1,3}(?:[,.]\d+)?[ \t\u00a0]*%');
  static String? normalized(String text) {
    final value = double.tryParse(text
        .replaceAll('%', '')
        .replaceAll(RegExp(r'\s'), '')
        .replaceAll(',', '.'));
    if (value == null || !value.isFinite || value < 0 || value > 100) {
      return null;
    }
    return '${value == value.roundToDouble() ? value.toInt() : value.toString().replaceAll('.', ',')}%';
  }

  static Map<String, ({String label, String value, int start, int length})>
      _fields(String text) {
    final result =
        <String, ({String label, String value, int start, int length})>{};
    final duplicate = <String>{};
    var previousLine = '';
    for (final lineMatch in RegExp(r'[^\r\n]+').allMatches(text)) {
      final line = lineMatch.group(0)!;
      final matches = pattern.allMatches(line).toList();
      if (matches.isEmpty) {
        previousLine = line.replaceAll('\uFFFC', '').trim();
        continue;
      }
      if (matches.length != 1) {
        previousLine = '';
        continue;
      }
      final match = matches.single;
      var label =
          line.substring(0, match.start).replaceAll('\uFFFC', '').trim();
      if (label.isEmpty) label = previousLine;
      previousLine = '';
      if (label.endsWith('-')) continue;
      label = label.replaceAll(RegExp(r'^[\s•*]+|[\s:]+$'), '').trim();
      final key = normalizeCommentField(label);
      if (!const {
        'percentual',
        'percentual realizado',
        'percentual da etapa',
        'percentual de conclusao',
        'percentual do projeto',
        'percentual de realizacao'
      }.contains(key)) {
        continue;
      }
      final value = normalized(match.group(0)!);
      if (value == null || duplicate.contains(key)) continue;
      if (result.containsKey(key)) {
        result.remove(key);
        duplicate.add(key);
        continue;
      }
      result[key] = (
        label: label,
        value: value,
        start: lineMatch.start + match.start,
        length: match.end - match.start
      );
    }
    return result;
  }
}
