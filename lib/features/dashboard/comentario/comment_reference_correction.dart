import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'comment_date_comparison.dart';
import 'comment_percentage_comparison.dart';
import 'comment_native_document.dart';

class CommentReferenceCorrection {
  CommentReferenceCorrection(
      this.before, this.after, this.selection, this.dateCount, this.nameChanged,
      {this.percentageCount = 0});
  final List<dynamic> before, after;
  final TextSelection selection;
  final int dateCount;
  final bool nameChanged;
  final int percentageCount;
  bool undo(QuillController editor) {
    // A delayed action must never erase text typed after the correction.
    if (jsonEncode(editor.document.toDelta().toJson()) != jsonEncode(after)) {
      return false;
    }
    applyNativeCommentDocument(editor, before, selection);
    return true;
  }
}

CommentReferenceCorrection? correctCommentFromReference(
    QuillController editor, SentCommentReference previous) {
  final text = editor.document.toPlainText();
  final dates = CommentDateComparison(previous.text, text).differences;
  final percentages =
      CommentPercentageComparison(previous.text, text).differences;
  final edits = <({int start, int length, String value})>[
    for (final date in [...dates, ...percentages])
      (start: date.start, length: date.length, value: date.previous),
  ];
  final stagePattern = RegExp(
      r'(Etapa\s+atual\s+do\s+projeto[ \t\u00a0]*:[ \t\u00a0]*)([^\r\n\uFFFC]+)',
      caseSensitive: false);
  final stages = stagePattern.allMatches(text).toList();
  final name = previous.stage?.trim();
  var nameChanged = false;
  if (name != null && name.isNotEmpty) {
    if (stages.length == 1 && stages.single.group(2)!.trim() != name) {
      final match = stages.single;
      edits.add((
        start: match.start + match.group(1)!.length,
        length: match.group(2)!.length,
        value: name
      ));
      nameChanged = true;
    } else if (stages.isEmpty) {
      edits
          .add((start: 0, length: 0, value: 'Etapa atual do projeto: $name\n'));
      nameChanged = true;
    }
  }
  if (edits.isEmpty) return null;
  final selection = editor.selection;
  final before = editor.document.toDelta().toJson();
  final copy = QuillController(
      document: Document.fromJson(before), selection: selection);
  edits.sort((a, b) => b.start.compareTo(a.start));
  for (final edit in edits) {
    final style = edit.length > 0
        ? copy.document.collectStyle(edit.start, edit.length)
        : const Style();
    copy.replaceText(edit.start, edit.length, edit.value, null);
    for (final attribute in style.attributes.values) {
      if (attribute.scope == AttributeScope.inline) {
        copy.formatText(edit.start, edit.value.length, attribute);
      }
    }
  }
  final after = copy.document.toDelta().toJson();
  copy.dispose();
  applyNativeCommentDocument(editor, after, selection);
  return CommentReferenceCorrection(before, editor.document.toDelta().toJson(),
      selection, dates.length, nameChanged,
      percentageCount: percentages.length);
}
