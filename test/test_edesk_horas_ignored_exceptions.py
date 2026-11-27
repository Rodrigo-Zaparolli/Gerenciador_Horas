import sys
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'edesk_bot'))
import edesk_horas
from edesk_horas import log_ignorado, localizar_elemento_visivel, fechar_solicitacoes_duplicadas


class BrokenElement:
    def is_visible(self):
        raise RuntimeError('elemento destruido')


class BrokenLocator:
    def count(self):
        return 2

    def nth(self, _):
        return BrokenElement()


class BrokenPage:
    frames = []

    def locator(self, _):
        return BrokenLocator()


class IgnoredExceptionsTest(unittest.TestCase):
    def setUp(self):
        edesk_horas._EXCECOES_IGNORADAS.clear()

    def test_log_ignorado_logs_once_per_context_and_error(self):
        with mock.patch.object(edesk_horas, 'log') as log:
            for _ in range(5):
                log_ignorado('funcao_a', ValueError('x'))
            log_ignorado('funcao_a', ValueError('outro'))
            log_ignorado('funcao_b', ValueError('x'))
        self.assertEqual(log.call_count, 3)
        self.assertIn('funcao_a', log.call_args_list[0].args[0])
        self.assertIn('ValueError: x', log.call_args_list[0].args[0])

    def test_swallowed_error_is_logged_and_behavior_unchanged(self):
        with mock.patch.object(edesk_horas, 'log') as log:
            resultado = localizar_elemento_visivel(BrokenPage(), ['#a', '#b'])
        self.assertIsNone(resultado)
        mensagens = [c.args[0] for c in log.call_args_list]
        self.assertEqual(len(mensagens), 1)  # deduplicado entre elementos e seletores
        self.assertIn('elemento destruido', mensagens[0])

    def test_failure_inside_handler_does_not_break_flow(self):
        class Page:
            url = 'https://x/Portal/Solicitacao.aspx?a=1'
            def is_closed(self): raise RuntimeError('fechada')
        sel, dup, grid = Page(), Page(), Page()
        with mock.patch.object(edesk_horas, 'log'):
            fechar_solicitacoes_duplicadas(
                mock.Mock(pages=[sel, dup]), sel, grid, set())


if __name__ == '__main__':
    unittest.main()
