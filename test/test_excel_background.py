import unittest
from types import SimpleNamespace
from edesk_bot.excel_preview import disable_printer_communication, use_normal_view


class ExcelBackgroundTests(unittest.TestCase):
    def test_dedicated_instance_avoids_print_communication_and_page_layout(self):
        app = SimpleNamespace(ActivePrinter='user printer')
        windows = [SimpleNamespace(View=3), SimpleNamespace(View=2)]
        class Windows:
            Count = 2
            def __call__(self, index):
                return windows[index - 1]
        disable_printer_communication(app)
        use_normal_view(SimpleNamespace(Windows=Windows()))
        self.assertFalse(app.PrintCommunication)
        self.assertEqual(app.ActivePrinter, 'user printer')
        self.assertEqual([window.View for window in windows], [1, 1])

    def test_unsupported_excel_properties_do_not_prevent_reading(self):
        class Unsupported:
            def __setattr__(self, name, value):
                raise RuntimeError('unsupported property')
        disable_printer_communication(Unsupported())
        use_normal_view(SimpleNamespace())


if __name__ == '__main__':
    unittest.main()
