import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:gerenciador_horas/features/dashboard/comentario/comment_date_comparison.dart';
import 'package:gerenciador_horas/features/dashboard/comentario/comment_percentage_comparison.dart';
import 'package:gerenciador_horas/features/dashboard/comentario/comment_reference_correction.dart';

void main() {
  test('compares progress percentage and preserves exact replacement position',
      () {
    const current = 'Olá 👋!\nPercentual: 80%\nObservação: 80%';
    final result = CommentPercentageComparison('Percentual: 75%', current);
    expect(result.comparableFields, 1);
    expect(result.differences.single.previous, '75%');
    expect(result.differences.single.current, '80%');
    final change = result.differences.single;
    expect(
        current.substring(change.start, change.start + change.length), '80%');
  });
  test(
      'decimal separators, whitespace and equivalent precision do not create false warnings',
      () {
    final result = CommentPercentageComparison(
        'Percentual: 75.50%', 'Percentual:\n75,5 %');
    expect(result.comparableFields, 1);
    expect(result.differences, isEmpty);
  });
  test('invalid, negative, duplicate and unrelated percentages are not used',
      () {
    for (final current in [
      'Percentual: -5%',
      'Percentual: 101%',
      'Percentual: 1000%',
      'Desconto: 80%',
      'Percentual: 80%\nPercentual: 90%',
      'Estamos com 80% de avanço'
    ]) {
      final result = CommentPercentageComparison(
          'Percentual: 75%\nDesconto: 50%', current);
      expect(result.comparableFields, 0, reason: current);
      expect(result.differences, isEmpty);
    }
  });
  test('zero and completion are valid progress values', () {
    final result =
        CommentPercentageComparison('Percentual: 0%', 'Percentual: 100%');
    expect(result.differences.single.previous, '0%');
    expect(result.differences.single.current, '100%');
  });
  test(
      'percentage-only correction changes text progress and supports exact undo',
      () {
    final editor = QuillController.basic();
    editor.document
        .insert(0, 'Percentual: 80%\nDesconto: 20%\nObservação: 80%\n');
    final before = editor.document.toDelta().toJson();
    final beforeText = editor.document.toPlainText();
    final previous = SentCommentReference('previous', DateTime(2026, 12, 10),
        {'comentario': 'Percentual: 75%\nDesconto: 10%'});
    final correction = correctCommentFromReference(editor, previous)!;
    expect(correction.percentageCount, 1);
    expect(correction.dateCount, 0);
    expect(editor.document.toPlainText(),
        beforeText.replaceFirst('Percentual: 80%', 'Percentual: 75%'));
    expect(correction.undo(editor), isTrue);
    expect(editor.document.toDelta().toJson(), before);
    editor.dispose();
  });
}
