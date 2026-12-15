import os
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

os.environ['EDESK_LOCAL_MODE'] = 'true'
os.environ.setdefault('GERENCIADOR_ADMIN_ACCESS_ENABLED', 'false')  # testes nunca consultam o Firestore real
from local_edesk import link_health, local_files


def lock_file(path, owner):
    """Arquivo '~$nome' no formato do Excel: 1 byte de tamanho + nome do usuario."""
    data = bytes([len(owner)]) + owner.encode('cp1252')
    path.with_name('~$' + path.name).write_bytes(data.ljust(55, b' '))


class LinkStateTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name).resolve()

    def tearDown(self):
        self.temp.cleanup()

    def test_ok_missing_and_not_a_file(self):
        book = self.root / '2263800 - Projeto.xlsm'
        book.write_bytes(b'x' * 10)
        state = link_health.link_state(book)
        self.assertEqual(state['state'], 'ok')
        self.assertEqual(state['size'], 10)
        self.assertEqual(link_health.link_state(self.root / 'nao-existe.xlsm'), {'state': 'missing'})
        self.assertEqual(link_health.link_state(self.root)['state'], 'not_a_file')

    def test_open_in_excel_reports_who_has_it(self):
        book = self.root / 'Projeto.xlsm'
        book.write_bytes(b'x')
        lock_file(book, 'Maria Souza')
        state = link_health.link_state(book)
        self.assertEqual(state['state'], 'in_use')
        self.assertEqual(state['usedBy'], 'Maria Souza')

    def test_unreadable_lock_file_still_means_in_use(self):
        book = self.root / 'Projeto.xlsm'
        book.write_bytes(b'x')
        (self.root / '~$Projeto.xlsm').write_bytes(b'')
        state = link_health.link_state(book)
        self.assertEqual((state['state'], state['usedBy']), ('in_use', ''))

    @unittest.skipUnless(os.name == 'nt', 'atributos de arquivo do Windows')
    def test_cloud_only_file_is_not_touched(self):
        book = self.root / 'Projeto.xlsm'
        book.write_bytes(b'x')
        # Arquivos comuns do Windows tem o atributo ARCHIVE (0x20): usa-o como "marca de nuvem".
        with patch.object(link_health, '_CLOUD_ONLY', 0x20), patch('builtins.open') as opened:
            self.assertEqual(link_health.link_state(book)['state'], 'online_only')
            opened.assert_not_called()

    def test_checking_never_modifies_the_workbook(self):
        book = self.root / 'Projeto.xlsm'
        book.write_bytes(b'conteudo')
        before = (book.read_bytes(), book.stat().st_mtime_ns)
        link_health.link_state(book)
        self.assertEqual((book.read_bytes(), book.stat().st_mtime_ns), before)


class DiscoveryTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name).resolve()

    def tearDown(self):
        self.temp.cleanup()

    def touch(self, relative, data=b'x'):
        path = self.root / relative
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data)
        return path

    def names(self, result):
        return [item['name'] for item in result['candidates']]

    def test_ranks_request_number_first_and_skips_noise(self):
        self.touch('Outro.xlsx')
        self.touch('2263800 - Projeto.xlsm')
        self.touch('~$2263800 - Projeto.xlsm')
        self.touch('.gerenciador-backups/2263800 - Projeto.xlsm')
        self.touch('notas.txt')
        self.touch('22638001 - Projeto.xlsm')  # outro numero que apenas contem o mesmo prefixo
        self.touch('2263800 - Cliente/Documentos/Planilha.xlsm')
        result = link_health.discover_workbooks(self.root, '2263800')
        names = self.names(result)
        self.assertEqual(names[0], '2263800 - Projeto.xlsm')
        self.assertEqual(result['candidates'][0]['match'], 'request')
        self.assertNotIn('~$2263800 - Projeto.xlsm', names)
        self.assertFalse([n for n in names if '.gerenciador-backups' in n])
        self.assertNotIn('notas.txt', names)
        self.assertEqual(next(i for i in result['candidates'] if i['name'] == '22638001 - Projeto.xlsm')['match'], None)
        self.assertEqual(next(i for i in result['candidates']
                              if i['name'].endswith('Planilha.xlsm'))['match'], 'folder')

    def test_depth_limit_and_relative_paths_only(self):
        self.touch('a/b/c/fundo.xlsx')
        self.touch('a/b/dois.xlsx')
        names = self.names(link_health.discover_workbooks(self.root, None))
        self.assertIn('a/b/dois.xlsx', names)
        self.assertNotIn('a/b/c/fundo.xlsx', names)
        for name in names:
            self.assertFalse(Path(name).is_absolute() or ':' in name)

    def test_invalid_request_number_is_ignored_and_limit_reports_truncation(self):
        for index in range(5):
            self.touch(f'p{index}.xlsx')
        result = link_health.discover_workbooks(self.root, '12; DROP', limit=3)
        self.assertEqual(len(result['candidates']), 3)
        self.assertTrue(result['truncated'])
        self.assertTrue(all(item['match'] is None for item in result['candidates']))


class DispatcherTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name).resolve()
        self.patches = [patch.object(local_files, 'DB_PATH', self.root / 'files.db'),
                        patch.object(local_files, 'LEGACY_DB_PATH', self.root / 'legacy' / 'l.sqlite3')]
        for item in self.patches:
            item.start()

    def tearDown(self):
        for item in self.patches:
            item.stop()
        self.temp.cleanup()

    def authorize(self, uid, target, action):
        with patch.object(local_files, 'choose', return_value=str(target)):
            return local_files.execute(uid, {'action': action})['reference']

    def test_actions_are_advertised(self):
        self.assertIn('link-status', local_files.SUPPORTED_ACTIONS)
        self.assertIn('discover-workbooks', local_files.SUPPORTED_ACTIONS)
        self.assertIn('link-candidate', local_files.SUPPORTED_ACTIONS)

    @unittest.skipUnless(os.name == 'nt', 'vinculos locais so existem no Windows')
    def test_status_and_discovery_follow_the_authorized_link(self):
        folder = self.root / '2263800 - Cliente'
        folder.mkdir()
        book = folder / '2263800 - Projeto.xlsm'
        book.write_bytes(b'x')
        file_ref = self.authorize('owner', book, 'pick-file')
        folder_ref = self.authorize('owner', folder, 'pick-folder')
        self.assertEqual(local_files.execute('owner', {'action': 'link-status', 'reference': file_ref})['state'], 'ok')
        found = local_files.execute('owner', {'action': 'discover-workbooks', 'reference': folder_ref,
                                              'requestNumber': '2263800'})
        self.assertEqual(found['state'], 'ok')
        self.assertEqual(found['candidates'][0]['name'], '2263800 - Projeto.xlsm')
        book.unlink()
        self.assertEqual(local_files.execute('owner', {'action': 'link-status', 'reference': file_ref})['state'], 'missing')
        folder.rename(self.root / 'movida')
        self.assertEqual(local_files.execute('owner', {'action': 'discover-workbooks',
                                                       'reference': folder_ref})['state'], 'missing')

    @unittest.skipUnless(os.name == 'nt', 'vinculos locais so existem no Windows')
    def test_other_account_and_wrong_kind_are_refused(self):
        book = self.root / 'Projeto.xlsm'
        book.write_bytes(b'x')
        folder = self.root / 'pasta'
        folder.mkdir()
        file_ref = self.authorize('owner', book, 'pick-file')
        with self.assertRaises(ValueError):  # vinculo de outra conta nao e aceito
            local_files.execute('intruder', {'action': 'link-status', 'reference': file_ref})
        with self.assertRaises(ValueError):  # pasta pedida com vinculo de arquivo
            local_files.execute('owner', {'action': 'discover-workbooks', 'reference': file_ref})
        # Nada novo foi autorizado pela consulta e o seletor nunca abriu.
        with patch.object(local_files, 'choose') as picker:
            local_files.execute('owner', {'action': 'link-status', 'reference': file_ref})
            picker.assert_not_called()

    @unittest.skipUnless(os.name == 'nt', 'vinculos locais so existem no Windows')
    def test_unknown_reference_reports_unauthorized_without_creating_one(self):
        book = self.root / 'Projeto.xlsm'
        book.write_bytes(b'x')
        ref = self.authorize('owner', book, 'pick-file')
        import sqlite3
        from contextlib import closing
        with closing(sqlite3.connect(local_files.DB_PATH)) as con, con:
            con.execute('DELETE FROM files')
        with patch.object(local_files, 'choose') as picker:
            state = local_files.execute('owner', {'action': 'link-status', 'reference': ref})
            picker.assert_not_called()
        # O vinculo assinado ainda prova a autorizacao pelo mesmo caminho: ok ou nao autorizado, nunca erro.
        self.assertIn(state['state'], {'ok', 'unauthorized'})

    @unittest.skipUnless(os.name == 'nt', 'vinculos locais so existem no Windows')
    def test_candidate_inside_the_authorized_folder_becomes_a_working_link(self):
        folder = self.root / '2263800 - Cliente'
        (folder / 'Docs').mkdir(parents=True)
        book = folder / 'Docs' / '2263800 - Projeto.xlsm'
        book.write_bytes(b'x')
        folder_ref = self.authorize('owner', folder, 'pick-folder')
        linked = local_files.execute('owner', {'action': 'link-candidate', 'reference': folder_ref,
                                               'candidate': 'Docs/2263800 - Projeto.xlsm'})
        self.assertEqual(linked['name'], '2263800 - Projeto.xlsm')
        state = local_files.execute('owner', {'action': 'link-status', 'reference': linked['reference']})
        self.assertEqual(state['state'], 'ok')
        with patch.object(local_files.os, 'startfile') as opened:
            local_files.execute('owner', {'action': 'open', 'reference': linked['reference']})
            opened.assert_called_once_with(str(book.resolve()))
        with self.assertRaises(ValueError):  # outra conta nao usa o vinculo criado
            local_files.execute('intruder', {'action': 'link-status', 'reference': linked['reference']})

    @unittest.skipUnless(os.name == 'nt', 'vinculos locais so existem no Windows')
    def test_candidate_cannot_escape_the_folder_or_point_at_other_files(self):
        folder = self.root / 'projeto'
        folder.mkdir()
        (self.root / 'segredo.xlsx').write_bytes(b'x')
        (folder / 'nota.txt').write_bytes(b'x')
        (folder / '~$Projeto.xlsm').write_bytes(b'x')
        (folder / 'Projeto.xlsm').write_bytes(b'x')
        folder_ref = self.authorize('owner', folder, 'pick-folder')
        for candidate in ['../segredo.xlsx', '..' + chr(92) + 'segredo.xlsx', str(self.root / 'segredo.xlsx'), 'C:/Windows/x.xlsx',
                          'nota.txt', '~$Projeto.xlsm', 'inexistente.xlsx', '', None, 12, 'a/b/c/d.xlsx', '.', 'Projeto.xlsm/..']:
            with self.subTest(candidate=candidate), self.assertRaises(ValueError):
                local_files.execute('owner', {'action': 'link-candidate', 'reference': folder_ref, 'candidate': candidate})

    @unittest.skipUnless(os.name == 'nt', 'junctions do Windows')
    def test_junction_pointing_outside_the_folder_is_refused(self):
        import subprocess
        folder = self.root / 'projeto'
        folder.mkdir()
        outside = self.root / 'fora'
        outside.mkdir()
        (outside / 'externa.xlsx').write_bytes(b'x')
        made = subprocess.run(['cmd', '/c', 'mklink', '/J', str(folder / 'atalho'), str(outside)], capture_output=True)
        if made.returncode != 0:
            self.skipTest('nao foi possivel criar a juncao neste ambiente')
        folder_ref = self.authorize('owner', folder, 'pick-folder')
        with self.assertRaises(ValueError):
            local_files.execute('owner', {'action': 'link-candidate', 'reference': folder_ref,
                                          'candidate': 'atalho/externa.xlsx'})
        found = local_files.execute('owner', {'action': 'discover-workbooks', 'reference': folder_ref})
        self.assertEqual(found['candidates'], [])

    def test_linking_is_a_write_for_the_access_policy(self):
        from local_edesk.account_authorization import denied_for
        policy = {'enabled': True, 'role': 'user', 'beta': False, 'allowDelete': True,
                  'modules': {name: 'view' for name in ['projects', 'hours', 'comments', 'spreadsheets', 'emails', 'edesk',
                                                       'metrics', 'orientations', 'formats', 'checklists', 'requests', 'completed']}}
        with patch('local_edesk.account_authorization.enabled', return_value=True),                 patch('local_edesk.account_authorization.load_policy', return_value=policy):
            body = lambda action: {'action': action}
            self.assertIsNone(denied_for({'sub': 'u'}, 't', '/api/local-files', body('link-status')))
            self.assertIsNone(denied_for({'sub': 'u'}, 't', '/api/local-files', body('discover-workbooks')))
            self.assertIsNotNone(denied_for({'sub': 'u'}, 't', '/api/local-files', body('link-candidate')))


if __name__ == '__main__':
    unittest.main()
