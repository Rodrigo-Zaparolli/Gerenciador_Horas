import os
import sys
from pathlib import Path
import unittest
from unittest.mock import Mock, patch

os.environ['EDESK_LOCAL_MODE'] = 'true'
os.environ.setdefault('GERENCIADOR_ADMIN_ACCESS_ENABLED', 'false')  # testes nunca consultam o Firestore real
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'edesk_bot'))
from local_edesk import request_browser


class RequestBrowserTest(unittest.TestCase):
    def test_rejects_writes_and_invalid_numbers(self):
        for data in [None, {}, {'solicitacao': 'x', 'enviar': False},
                     {'solicitacao': '2262412', 'enviar': True}]:
            with self.subTest(data=data), self.assertRaises(ValueError):
                request_browser.validate_request(data)

    def test_searches_current_session_by_id_and_keeps_browser_open(self):
        context, grid, destination = Mock(), Mock(), Mock()
        context.new_page.return_value = grid
        data = {'solicitacao': '2262412', 'enviar': False,
                'url': 'https://invalid.test/expired',
                'edeskCredenciais': {'email': 'example', 'senha': 'fixture'}}
        with patch('edesk_comentario.aguardar_login'), \
             patch('edesk_comentario.obter_credenciais_edesk', return_value={}), \
             patch('edesk_horas.obter_guid_da_url', return_value='current-session'), \
             patch('edesk_horas.acessar_minha_grid') as visit_grid, \
             patch('edesk_horas.localizar_solicitacao', return_value=(grid, 'row', None)) as find, \
             patch('edesk_horas.abrir_trabalho', return_value=destination) as open_request, \
             patch('edesk_conferencia.read_request_title', return_value=[]) as verify:
            result = request_browser.navigate(context, data)
        self.assertTrue(result['confirmed'])
        self.assertEqual(result['solicitacao'], '2262412')
        self.assertEqual(grid.goto.call_args.args[0], 'https://promob.e-desk.com.br/')
        visit_grid.assert_called_once_with(grid, 'current-session')
        find.assert_called_once_with(grid, context, '2262412')
        self.assertTrue(open_request.call_args.kwargs['somente_solicitacao'])
        verify.assert_called_with(destination, '2262412')
        destination.bring_to_front.assert_called_once()
        context.close.assert_not_called()
        context.unroute.assert_called_once()

    def test_failed_verification_does_not_report_success(self):
        context, grid = Mock(), Mock()
        context.new_page.return_value = grid
        with patch('edesk_comentario.aguardar_login'), \
             patch('edesk_comentario.obter_credenciais_edesk', return_value={}), \
             patch('edesk_horas.obter_guid_da_url', return_value='session'), \
             patch('edesk_horas.acessar_minha_grid'), \
             patch('edesk_horas.localizar_solicitacao', return_value=(grid, 'row', None)), \
             patch('edesk_horas.abrir_trabalho', return_value=Mock()), \
             patch('edesk_conferencia.read_request_title', side_effect=RuntimeError('wrong request')):
            with self.assertRaises(RuntimeError):
                request_browser.navigate(context, {'solicitacao': '2262412', 'enviar': False})
        context.unroute.assert_called_once()


class RequestBrowserRouteTest(unittest.TestCase):
    def setUp(self):
        from cloud_run.main import app
        self.client = app.test_client()
        self.client.environ_base['HTTP_ORIGIN'] = 'https://gerenciador-horas.web.app'
        self.body = {'enviar': False, 'request': {'solicitacao': '2262412',
            'edeskCredenciais': {'email': 'example', 'senha': 'fixture'}}}

    def test_requires_authentication(self):
        self.assertEqual(self.client.post('/api/edesk/open-request', json=self.body).status_code, 401)

    def test_response_and_lock_release(self):
        from cloud_run.main import automation_lock
        with patch('cloud_run.main._authenticated_user', return_value=({'sub': 'fixture'}, None)), \
             patch('cloud_run.main._local_browser_profile', return_value='fixture-profile'), \
             patch('local_edesk.request_browser.execute', return_value={'confirmed': True, 'solicitacao': '2262412'}) as execute:
            self.assertEqual(self.client.post('/api/edesk/open-request', json=self.body).status_code, 200)
        self.assertFalse(automation_lock.locked())
        self.assertFalse(execute.call_args.args[2]['enviar'])

    def test_send_rejected_and_worker_not_called(self):
        self.body['enviar'] = True
        with patch('cloud_run.main._authenticated_user', return_value=({'sub': 'fixture'}, None)), \
             patch('local_edesk.request_browser.execute') as execute:
            self.assertEqual(self.client.post('/api/edesk/open-request', json=self.body).status_code, 400)
        execute.assert_not_called()

    def test_busy_does_not_launch_another_browser(self):
        from cloud_run.main import automation_lock
        automation_lock.acquire()
        try:
            with patch('cloud_run.main._authenticated_user', return_value=({'sub': 'fixture'}, None)), \
                 patch('local_edesk.request_browser.execute') as execute:
                self.assertEqual(self.client.post('/api/edesk/open-request', json=self.body).status_code, 409)
            execute.assert_not_called()
        finally:
            automation_lock.release()

    def test_failure_releases_lock_without_exposing_session_details(self):
        from cloud_run.main import automation_lock
        with patch('cloud_run.main._authenticated_user', return_value=({'sub': 'fixture'}, None)), \
             patch('cloud_run.main._local_browser_profile', return_value='fixture-profile'), \
             patch('local_edesk.request_browser.execute', side_effect=RuntimeError('private-session-url')):
            response = self.client.post('/api/edesk/open-request', json=self.body)
        self.assertEqual(response.status_code, 502)
        self.assertNotIn('private-session-url', response.get_data(as_text=True))
        self.assertFalse(automation_lock.locked())


if __name__ == '__main__':
    unittest.main()
