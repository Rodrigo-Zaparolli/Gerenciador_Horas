import unittest
from unittest.mock import Mock, patch
from edesk_bot.excel_preview import guardar_clipboard_anterior


class ClipboardBackupTest(unittest.TestCase):
    @patch('edesk_bot.excel_preview.time.sleep')
    def test_busy_clipboard_recovers_without_losing_backup(self, sleep):
        original = object()
        com = Mock()
        com.OleGetClipboard.side_effect = [RuntimeError('busy'), original]
        self.assertEqual(guardar_clipboard_anterior(com), (original, True))
        self.assertEqual(com.OleGetClipboard.call_count, 2)

    @patch('edesk_bot.excel_preview.time.sleep')
    def test_persistent_ole_failure_does_not_abort_rendering(self, sleep):
        com = Mock()
        com.OleGetClipboard.side_effect = RuntimeError('OLE unavailable')
        self.assertEqual(guardar_clipboard_anterior(com), (None, False))
        self.assertEqual(com.OleGetClipboard.call_count, 3)

    @patch('edesk_bot.excel_preview.time.sleep')
    def test_empty_backup_is_not_marked_as_restorable(self, sleep):
        com = Mock()
        com.OleGetClipboard.return_value = None
        self.assertEqual(guardar_clipboard_anterior(com), (None, False))


if __name__ == '__main__':
    unittest.main()
