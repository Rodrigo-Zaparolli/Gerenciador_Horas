import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/core/platform/local_user_state.dart';
import 'package:gerenciador_horas/features/projects/dialogs/spreadsheet_mirror.dart';
import 'package:gerenciador_horas/features/dashboard/comentario/services/comment_table_mirror.dart';

void main() {
  setUp(() => LocalUserState.memory = {});
  tearDown(() => LocalUserState.memory = null);
  test('next comment reuses image after queueing; files and projects remain isolated', () async {
    var renders = 0;
    Future<String> read(String project, {String reference = 'file', bool refresh = false}) =>
      CommentTableMirror.load(owner: 'a', project: project, reference: reference,
        range: 'Status!A1:F8', allowed: () => true, refresh: refresh,
        render: () async => 'image${++renders}');
    expect(await read('p'), 'image1');
    expect(await read('p'), 'image1');
    expect(renders, 1);
    expect(await read('other'), 'image2');
    expect(await read('p', reference: 'otherfile'), 'image3');
    expect(await read('p', refresh: true), 'image4');
    SpreadsheetMirror.save('a', 'p', 'file', 'snapshot', {'revision': 'new'});
    expect(await read('p'), 'image5');
  });
  test('account change during render does not persist or return image', () async {
    var allowed = true;
    await expectLater(CommentTableMirror.load(owner: 'a', project: 'p', reference: 'file',
      range: 'A1:D3', allowed: () => allowed, render: () async {
        allowed = false; return 'image';
      }), throwsStateError);
    expect(SpreadsheetMirror.read('a', 'p', 'file', 'comment-table|A1:D3'), isNull);
  });
}
