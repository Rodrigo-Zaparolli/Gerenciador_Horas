import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/data/services/edesk_project_link.dart';
import 'package:gerenciador_horas/data/services/project_link_edit.dart';
import 'project_link_edit_test.dart' show project;

void main() {
  test('preserves encoded request and command while fixing copied separators', () {
    const base = 'https://promob.e-desk.com.br/Portal/Solicitacao.aspx';
    for (final separator in ['&', '&amp;', r'\&']) {
      final uri = edeskProjectLink(
          '$base?GUID=fixture-session${separator}solicitacao=063013072022${separator}cmd=127011135021')!;
      expect(uri.queryParameters, {
        'GUID': 'fixture-session', 'solicitacao': '063013072022',
        'cmd': '127011135021',
      });
    }
  });
  test('manual request link survives serialization and editor draft', () {
    final p = project('2262248', '', '');
    p.edeskRequestUrl = 'https://promob.e-desk.com.br/Portal/Solicitacao.aspx?GUID=encoded';
    expect(ProjectLinkEdit(p).draft.edeskRequestUrl, p.edeskRequestUrl);
    expect(edeskProjectLink(p.edeskRequestUrl), isNotNull);
  });
  test('reject unrelated hosts, credentials, login and malformed links', () {
    for (final link in [null, '', 'javascript:alert(1)',
      'https://evil.test/Portal/Solicitacao.aspx?id=1',
      'https://user@promob.e-desk.com.br/Portal/Solicitacao.aspx?id=1',
      'https://promob.e-desk.com.br/Portal/Login.aspx?id=1',
      'https://promob.e-desk.com.br/Portal/Solicitacao.aspx']) {
      expect(edeskProjectLink(link), isNull);
    }
  });
}
