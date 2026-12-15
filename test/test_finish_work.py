"""Offline browser tests; no connection or mutations to E-Desk."""
import io
import os
import sys
from pathlib import Path
import unittest
from contextlib import redirect_stdout
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'edesk_bot'))
from edesk_bot.edesk_finalizar import validate_finish_request, finish_work, work_status


DATA = {'solicitacao': '2266963', 'idTrabalho': '3', 'confirmed': True}


class FinishWorkTest(unittest.TestCase):
    def test_validation_requires_reviewed_exact_ids(self):
        validate_finish_request(DATA)
        for fields in ({'confirmed': False}, {'idTrabalho': ''},
                       {'idTrabalho': 'Ordem 3'}, {'solicitacao': '0'}):
            with self.subTest(fields=fields), self.assertRaises(ValueError):
                validate_finish_request({**DATA, **fields})

    def test_termimar_voltar_and_read_back_exact_work(self):
        from playwright.sync_api import sync_playwright
        os.environ['PLAYWRIGHT_BROWSERS_PATH'] = str(Path(__file__).resolve().parents[1] / 'python/ms-playwright')
        with sync_playwright() as driver, redirect_stdout(io.StringIO()):
            browser = driver.chromium.launch(headless=True)
            try:
                for mode in ('normal', 'already', 'wrong', 'not_saved', 'ambiguous'):
                    with self.subTest(mode=mode):
                        page = browser.new_page()
                        state = {'posts': 0, 'back': 0, 'save': 0}

                        def respond(route):
                            url = route.request.url
                            if '/TrabalhoProximo.aspx' in url:
                                if route.request.method == 'POST':
                                    state['posts'] += 1
                                route.fulfill(body='''Solicitação: 2266963
                                  <a href="/Portal/Solicitacao.aspx">Voltar</a>
                                  <button onclick="throw Error('must not Save')">Salvar</button>''',
                                  content_type='text/html; charset=utf-8')
                            elif '/Solicitacao.aspx' in url:
                                state['back'] += 1
                                route.fulfill(body='Solicitação: 2266963', content_type='text/html; charset=utf-8')
                            else:
                                number = '2269999' if mode == 'wrong' else '2266963'
                                done = mode == 'already' or (state['posts'] and mode != 'not_saved')
                                status = 'Concluído' if done else 'Parada'
                                duplicate = '<tr><td>Situação do Trabalho</td><td>Nova</td></tr>' if mode == 'ambiguous' else ''
                                route.fulfill(body=f'''Solicitação/Trabalho: {number}/3
                                    <table><tr><td>Situação do Trabalho</td><td>{status}</td></tr>{duplicate}</table>
                                    <form method="post" action="/Portal/TrabalhoProximo.aspx">
                                      <button type="submit">Terminar</button></form>''', content_type='text/html; charset=utf-8')

                        page.route('**/*', respond)
                        page.goto('https://mock.invalid/Portal/Trabalho.aspx')
                        if mode in ('normal', 'already'):
                            receipt = finish_work(page, DATA)
                            self.assertTrue(receipt['finished'])
                            self.assertEqual(receipt['workId'], '3')
                            self.assertEqual(receipt['solicitacao'], '2266963')
                            self.assertEqual(state['posts'], 1 if mode == 'normal' else 0)
                            self.assertEqual(state['back'], 1 if mode == 'normal' else 0)
                        else:
                            with self.assertRaises(Exception):
                                finish_work(page, DATA)
                            self.assertEqual(state['posts'], 1 if mode == 'not_saved' else 0)
                        page.close()
            finally:
                browser.close()

    def test_backend_rejects_unconfirmed_and_remote_execution(self):
        with patch.dict(os.environ, {'EDESK_LOCAL_MODE': 'true'}):
            from cloud_run import main
        data = {**DATA, 'edeskCredenciais': {'email': 'test@example.com', 'senha': 'test'}}
        with patch.object(main, 'LOCAL_MODE', True):
            self.assertIsNone(main._validate_automation_request('finalizar', data, True))
            self.assertIsNotNone(main._validate_automation_request('finalizar', data, False))
            self.assertIsNotNone(main._validate_automation_request('finalizar', {**data, 'confirmed': False}, True))
        with patch.object(main, 'LOCAL_MODE', False):
            self.assertIsNotNone(main._validate_automation_request('finalizar', data, True))

    def test_permissions_require_edesk_and_projects_edit(self):
        from local_edesk.account_authorization import denied_for
        for edesk, projects, allowed in [('edit', 'edit', True), ('view', 'edit', False), ('edit', 'view', False)]:
            with patch('local_edesk.account_authorization.enabled', return_value=True), \
                 patch('local_edesk.account_authorization.load_policy', return_value={'modules': {'edesk': edesk, 'projects': projects}}):
                result = denied_for({'sub': 'consultor'}, 'fake-token', '/api/edesk/finalizar', {'enviar': True})
                self.assertEqual(result is None, allowed)


if __name__ == '__main__':
    unittest.main()
