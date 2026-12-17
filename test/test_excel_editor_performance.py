"""Simulated COM counts: performance improvements must retain verification."""
from contextlib import contextmanager, ExitStack
import json
from pathlib import Path
from types import SimpleNamespace
import tempfile
import threading
import unittest
from unittest.mock import patch
from local_edesk import excel_editor as editor


class ExcelEditorPerformanceTests(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory()
        self.addCleanup(self.directory.cleanup)
        editor._read_cache.clear()
        self.addCleanup(editor._read_cache.clear)
        self.path = Path(self.directory.name) / 'fixture.xlsx'
        self.original = {'A1': 'one', 'A2': 'two', 'A3': 'three'}
        self.path.write_text(json.dumps(self.original), encoding='utf-8')
        self.openings = []
        self.write_modes = []
        self.full_calculations = 0
        self.save_modes = []
        self.reject_write = False
        self.bad_fingerprint = False

    @contextmanager
    def opened(self, path, writable=False):
        values = json.loads(Path(path).read_text(encoding='utf-8'))
        app = SimpleNamespace(Calculation=-4105)
        def calculate():
            self.full_calculations += 1
        app.CalculateFull = calculate
        owner = self
        class Cell:
            HasFormula = False
            def __init__(self, address):
                self.address = address
            @property
            def Value2(self):
                return values[self.address]
            @Value2.setter
            def Value2(self, value):
                owner.write_modes.append(app.Calculation)
                if owner.reject_write:
                    raise ValueError('fixture write failure')
                values[self.address] = value
        def save():
            self.save_modes.append(app.Calculation)
            Path(path).write_text(json.dumps(values), encoding='utf-8')
        book = SimpleNamespace(Worksheets=lambda _: SimpleNamespace(Range=Cell),
                               values=values, writable=writable, Save=save)
        self.openings.append((writable, app))
        yield app, book

    def snapshot(self, book, service_type, sheet_names=None, include_status=False):
        result = {'fields': [{'sheet': 'Entry', 'cell': cell, 'label': cell,
                              'kind': 'text', 'value': value, 'readOnly': False}
                             for cell, value in book.values.items()],
                  'tasks': [], 'formulaFingerprint': 'changed' if self.bad_fingerprint and not book.writable else 'same'}
        if include_status:
            result['statusPreview'] = {'total': .5, 'rows': []}
        return result

    def context(self):
        stack = ExitStack()
        stack.enter_context(patch.object(editor, 'lock', threading.Lock()))
        stack.enter_context(patch.object(editor, 'workbook', self.opened))
        self.snapshot_spy = stack.enter_context(patch.object(editor, 'snapshot', side_effect=self.snapshot))
        self.package_spy = stack.enter_context(patch.object(editor, 'preserve_package'))
        stack.enter_context(patch.object(editor, 'vba', return_value=None))
        self.assets_spy = stack.enter_context(patch.object(editor, 'check_assets'))
        stack.enter_context(patch('local_edesk.backup_policy.prune_workbook_backups', return_value=None))
        return stack

    def body(self):
        return {'action': 'excel-editor-write', 'serviceType': 'Enterprise',
                'revision': editor.revision(self.path),
                'changes': [{'sheet': 'Entry', 'cell': key, 'before': value, 'value': value + ' updated'}
                            for key, value in self.original.items()]}

    def test_batch_recalculates_once_and_keeps_reopen_verification(self):
        with self.context():
            result = editor.edit(self.path, self.body())
            self.assertEqual(self.write_modes, [-4135] * 3)
            self.assertEqual(self.full_calculations, 1)
            self.assertEqual(self.save_modes, [-4105])
            self.assertEqual([writable for writable, _ in self.openings], [True, False])
            self.assertTrue(result['saved'])
            self.assertEqual(result['statusPreviewRevision'], result['revision'])
            self.assertEqual(result['statusPreview']['total'], .5)
            reread = editor.edit(self.path, {'action': 'excel-editor-read', 'serviceType': 'Enterprise'})
            self.assertEqual(len(self.openings), 2)
            self.assertEqual(reread['fields'], result['fields'])
            self.assertNotIn('saved', reread)
            self.package_spy.assert_called_once()
            self.assets_spy.assert_called_once()
            self.assertEqual(json.loads(Path(result['backup']).read_text()), self.original)

    def test_verification_failure_preserves_original_and_does_not_cache_failed_write(self):
        self.bad_fingerprint = True
        before = self.path.read_bytes()
        with self.context(), self.assertRaisesRegex(ValueError, 'original foi preservado'):
            editor.edit(self.path, self.body())
        self.assertEqual(self.path.read_bytes(), before)
        self.assertFalse(editor._read_cache)
        self.assertEqual(len(list(Path(self.directory.name).iterdir())), 1)

    def test_failed_cell_write_restores_calculation_mode_and_preserves_original(self):
        self.reject_write = True
        before = self.path.read_bytes()
        with self.context(), self.assertRaisesRegex(ValueError, 'fixture write failure'):
            editor.edit(self.path, self.body())
        self.assertEqual(self.openings[0][1].Calculation, -4105)
        self.assertEqual(self.path.read_bytes(), before)
        self.assertEqual(self.full_calculations, 0)

    def test_external_revision_change_is_rejected_before_opening_excel(self):
        request = self.body()
        self.path.write_text(json.dumps({'A1': 'external change'}), encoding='utf-8')
        with self.context(), self.assertRaisesRegex(ValueError, 'mudou desde a leitura'):
            editor.edit(self.path, request)
        self.assertFalse(self.openings)
        self.assertIn('external change', self.path.read_text())

    def test_status_reuses_verified_read_and_rejects_external_change(self):
        with self.context():
            read = editor.edit(self.path, {'action': 'excel-editor-read', 'serviceType': 'Enterprise'})
            request = {'action': 'excel-editor-preview', 'serviceType': 'Enterprise',
                       'revision': read['revision'], 'changes': []}
            with patch.object(editor, 'status_preview', side_effect=AssertionError('unnecessary Excel read')):
                result = editor.edit(self.path, request)
            self.assertEqual(result['statusPreview'], read['statusPreview'])
            self.assertEqual(len(self.openings), 1)
            self.path.write_text(json.dumps({'A1': 'changed externally'}))
            with self.assertRaises(ValueError):
                editor.edit(self.path, request)
            self.assertEqual(len(self.openings), 1)


if __name__ == '__main__':
    unittest.main()
