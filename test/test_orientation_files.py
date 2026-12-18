import base64
from contextlib import contextmanager
from pathlib import Path
import shutil
import sqlite3
import tempfile
import threading
from types import SimpleNamespace
import unittest
from unittest.mock import patch
from local_edesk import orientation_files as files
from local_edesk.account_authorization import denied_for

URL = 'https://example.sharepoint.com/sites/team/Shared%20Documents/Forms/AllItems.aspx?id=%2Fsites%2Fteam%2FShared%20Documents%2FPersonal&share=private-token'
PDF = b'%PDF-1.7\nfixture pdf'


class OrientationFilesTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.synced = self.root / 'sync'
        self.synced.mkdir()
        self.local = self.client(self.root / 'bindings.sqlite3', self.synced)

    def client(self, database, selected):
        @contextmanager
        def connection():
            con = sqlite3.connect(database)
            try:
                with con: yield con
            finally: con.close()
        return SimpleNamespace(_connection=connection, picker_lock=threading.Lock(),
            choose=lambda *args: str(selected) if selected else None, _validate=lambda value, kind: Path(value).resolve(strict=True))

    def select(self, uid='alice', local=None, identifier=None):
        return files.execute(local or self.local, uid, {'action': 'orientation-folder', 'documentData': {'sharepointUrl': URL, 'folderId': identifier}})

    def upload(self, config, uid='alice', content=PDF):
        return files.execute(self.local, uid, {'action': 'orientation-upload', 'documentData': {
            'folderId': config['folderId'], 'documentId': 'guide-1', 'name': 'Guia.pdf',
            'mimeType': 'application/pdf', 'base64': base64.b64encode(content).decode()}})

    def read(self, pdf, uid='alice', local=None):
        return files.execute(local or self.local, uid, {'action': 'orientation-read', 'reference': pdf['reference'], 'documentData': {'sha256': pdf['sha256']}})

    def test_two_accounts_same_synced_root_are_isolated_and_bindings_survive_restart(self):
        alice, bob = self.select(), self.select('bob')
        a, b = self.upload(alice), self.upload(bob, 'bob')
        self.assertNotEqual(a['reference'], b['reference'])
        self.assertNotIn(str(self.synced), a['reference'])
        self.assertNotIn('private-token', alice['sharepointUrl'])
        self.assertEqual(base64.b64decode(self.read(a)['base64']), PDF)
        with self.assertRaises(files.OrientationFilesError): self.read(a, 'bob')
        with self.assertRaises(files.OrientationFilesError):
            files.execute(self.local, 'bob', {'action': 'orientation-status', 'documentData': {'folderId': alice['folderId']}})
        restarted = self.client(self.root / 'bindings.sqlite3', self.synced)
        self.assertEqual(base64.b64decode(self.read(a, local=restarted)['base64']), PDF)

    def test_second_pc_requires_explicit_selection_then_reads_same_relative_reference(self):
        config = self.select()
        pdf = self.upload(config)
        synced_pc2 = self.root / 'pc2-sync'
        shutil.copytree(self.synced, synced_pc2)
        pc2 = self.client(self.root / 'pc2.sqlite3', synced_pc2)
        with self.assertRaises(files.OrientationFilesError): self.read(pdf, local=pc2)
        self.select(local=pc2, identifier=config['folderId'])
        self.assertEqual(base64.b64decode(self.read(pdf, local=pc2)['base64']), PDF)

    def test_missing_unsynced_file_does_not_fall_back_or_create_another(self):
        config = self.select()
        pdf = self.upload(config)
        next(self.synced.rglob('*.pdf')).unlink()
        with self.assertRaises(files.OrientationFilesError) as error: self.read(pdf)
        self.assertEqual(error.exception.code, 'orientation_sync_pending')
        self.assertFalse(list(self.synced.rglob('*.pdf')))

    def test_invalid_pdf_and_oversize_never_create_files(self):
        config = self.select()
        for content in [b'not pdf', b'%PDF-' + b'x' * files.MAX_PDF_BYTES]:
            with self.assertRaises(files.OrientationFilesError): self.upload(config, content=content)
        self.assertFalse(list(self.synced.iterdir()))

    def test_traversal_and_foreign_reference_cannot_read_or_delete(self):
        config = self.select()
        pdf = self.upload(config)
        for reference in [pdf['reference'].replace('/alice/', '/bob/'), pdf['reference'] + '?path=outside', pdf['reference'].replace(config['folderId'], '..')]:
            with self.assertRaises(files.OrientationFilesError):
                files.execute(self.local, 'alice', {'action': 'orientation-delete', 'reference': reference})
        self.assertEqual(len(list(self.synced.rglob('*.pdf'))), 1)

    def test_checksum_blocks_modified_file_deletion(self):
        config = self.select()
        pdf = self.upload(config)
        path = next(self.synced.rglob('*.pdf'))
        path.write_bytes(PDF + b' changed outside')
        with self.assertRaises(files.OrientationFilesError):
            files.execute(self.local, 'alice', {'action': 'orientation-delete', 'reference': pdf['reference'], 'documentData': {'sha256': pdf['sha256']}})
        self.assertTrue(path.exists())

    def test_delete_is_account_scoped_and_idempotent(self):
        config = self.select()
        pdf = self.upload(config)
        body = {'action': 'orientation-delete', 'reference': pdf['reference'], 'documentData': {'sha256': pdf['sha256']}}
        self.assertTrue(files.execute(self.local, 'alice', body)['deleted'])
        self.assertTrue(files.execute(self.local, 'alice', body)['deleted'])
        self.assertFalse(list(self.synced.rglob('*.pdf')))

    def test_junction_and_failed_write_are_rejected_without_partial_pdf(self):
        config = self.select()
        self.upload(config)
        before = list(self.synced.rglob('*.pdf'))
        with patch('local_edesk.project_archive._unsafe_reparse', return_value=True), self.assertRaises(files.OrientationFilesError):
            self.upload(config)
        with patch.object(files.os, 'replace', side_effect=PermissionError('fixture disk failure')), self.assertRaises(PermissionError):
            self.upload(config)
        self.assertEqual(list(self.synced.rglob('*.pdf')), before)
        self.assertFalse(list(self.synced.rglob('.upload-*')))

    def test_cancel_and_invalid_url_do_not_authorize_folder(self):
        cancelled = self.client(self.root / 'cancel.sqlite3', None)
        self.assertTrue(self.select(local=cancelled)['cancelled'])
        for url in ['http://example.sharepoint.com/', 'https://example.sharepoint.com.evil.test/', 'https://user:pass@example.sharepoint.com/', 'file:///C:/']:
            with self.assertRaises(files.OrientationFilesError): files.sharepoint_url(url)

    def test_permissions_use_orientations_module_and_respect_delete_policy(self):
        for action, allowed in [('orientation-read', True), ('orientation-status', True), ('orientation-upload', False), ('orientation-delete', False), ('orientation-folder', True)]:
            with patch('local_edesk.account_authorization.enabled', return_value=True), patch('local_edesk.account_authorization.load_policy', return_value={'modules': {'orientations': 'view', 'spreadsheets': 'edit'}}):
                result = denied_for({'sub': 'alice'}, 'fixture', '/api/local-files', {'action': action})
                self.assertEqual(result is None, allowed)
        with patch('local_edesk.account_authorization.enabled', return_value=True), patch('local_edesk.account_authorization.load_policy', return_value={'allowDelete': False}):
            self.assertIsNotNone(denied_for({'sub': 'alice'}, 'fixture', '/api/local-files', {'action': 'orientation-delete'}))


if __name__ == '__main__': unittest.main()
