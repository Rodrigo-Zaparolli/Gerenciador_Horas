import io
import json
import os
from pathlib import Path
import sys
import unittest
from unittest.mock import patch
ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'edesk_bot'))
from edesk_mensal import validate_monthly_request, create_monthly_work, ACTIVITIES, GROUP, TEAM


class MonthlyWorkTest(unittest.TestCase):
    def data(self):
        return {'solicitacao': '2268147', 'activity': 'PS - Atividades Internas',
                'attendant': 'Rodrigo Zaparolli', 'subject': 'Atividades internas',
                'description': 'Apoio à equipe.', 'confirmed': True, 'enviar': True}

    def test_all_twelve_activities_are_supported_and_unconfirmed_requests_rejected(self):
        self.assertEqual(len(ACTIVITIES), 12)
        for activity in ACTIVITIES:
            validate_monthly_request({**self.data(), 'activity': activity})
        for change in [{'confirmed': False}, {'enviar': False}, {'attendant': ''},
                       {'activity': 'Programação'}, {'solicitacao': 'invalid'}]:
            with self.subTest(change=change), self.assertRaises(ValueError):
                validate_monthly_request({**self.data(), **change})

    def test_server_validation_in_clean_process_without_bot_search_path(self):
        import subprocess
        command = "import sys,json;sys.path.insert(0," + repr(str(ROOT)) + ");from edesk_bot.edesk_mensal import validate_monthly_request;validate_monthly_request(json.loads(" + repr(json.dumps(self.data())) + "));print('VALIDATED')"
        result = subprocess.run([sys.executable, '-I', '-c', command], capture_output=True, text=True, timeout=20)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn('VALIDATED', result.stdout)

    def test_cloud_validation_can_import_monthly_module(self):
        from edesk_bot.edesk_mensal import validate_monthly_request as validate
        validate(self.data())

    def test_rejects_non_internal_request_before_insert(self):
        with patch('edesk_mensal.request_identity'), patch('edesk_mensal.read_request_metadata',
            return_value={'requestTitle': 'Implantação cliente'}), patch('edesk_mensal.existing_monthly_work') as check:
            with self.assertRaises(RuntimeError):
                create_monthly_work(None, self.data())
            check.assert_not_called()

    def test_browser_empty_grid_creates_for_attendant_and_reuses_exact_work(self):
        from playwright.sync_api import sync_playwright
        os.environ['PLAYWRIGHT_BROWSERS_PATH'] = str(ROOT / 'python/ms-playwright')
        data = self.data()
        created = []
        def header():
            return '<div>Solicitação: 2268147 - Atividades Internas – Dezembro/2026</div><div>Solicitante: PROMOB SOFTWARES S.A. / Flavia Martinelli</div>'
        def request_html():
            # Blank grid (the video), then a real work; a colleague's work stays distinct.
            rows = '<tr><td>2</td><td>1</td><td>PS - Atividades Internas</td><td>Consultoria Promob</td><td>Flavia Martinelli</td><td>Atividades internas</td></tr>' if created else ''
            if created:
                rows += '<tr><td>7</td><td>3</td><td>PS - Atividades Internas</td><td>Consultoria Promob</td><td>Rodrigo Zaparolli</td><td>Atividades internas</td></tr>'
            table = ('<table id="cph1_gvwTra"><tr><th>ID</th><th>Ordem</th><th>Tipo de Trabalho</th>'
                '<th>Equipe de Trabalho</th><th>Atendente</th><th>Assunto</th></tr>' + rows + '</table>') if created else ''
            return header() + ('<div class="rtsLevel1"><a class="rtsLink">Trabalhos (2)</a></div>'
                '<a href="/Portal/TrabalhoProximo.aspx"><span>Inserir</span></a>'
                '<div id="cph1_rpvTrabalhos"><label for="att">Atendente</label><input id="att" value="Rodrigo Zaparolli">'
                '<select><option value="all">Todas as situações</option></select>'
                '<label><input type="radio" checked>Grid</label><button hidden>Localizar</button><a onclick="window.located=true"><span> Localizar </span></a>' + table + '</div>')
        def form_html():
            fields = [('Grupo de Tipos de Trabalho', GROUP), ('Tipo de Trabalho', data['activity']),
                      ('Equipe de Trabalho', TEAM), ('Atendente', data['attendant']), ('Motivo de Retrabalho', '')]
            return header() + '<form method="POST" onsubmit="return confirm(\'Confirmar?\')">' + ''.join(
                f'<label for="f{i}">{label}</label><input id="f{i}" name="f{i}" value="{value}">'
                for i,(label,value) in enumerate(fields)) + (
                '<label for="subject">Assunto do trabalho</label><input id="subject" name="subject">'
                '<label for="details">Detalhamento do trabalho</label><textarea id="details" name="details"></textarea>'
                '<button hidden>Salvar</button><input type="submit" value="Salvar"></form>')
        with sync_playwright() as p:
            browser = p.chromium.launch(headless=True)
            try:
                page = browser.new_page()
                def route(r):
                    if r.request.method == 'POST':
                        created.append(r.request.post_data)
                        r.fulfill(content_type='text/html; charset=utf-8', body=header())
                    elif 'TrabalhoProximo.aspx' in r.request.url:
                        r.fulfill(content_type='text/html; charset=utf-8', body=form_html())
                    else:
                        r.fulfill(content_type='text/html; charset=utf-8', body=request_html())
                page.route('https://monthly.test/**', route)
                page.goto('https://monthly.test/Portal/Solicitacao.aspx')
                with patch('edesk_mensal.read_request_metadata', return_value={
                    'requestTitle': 'Atividades Internas – Dezembro/2026',
                    'requestClient': 'PROMOB SOFTWARES S.A.', 'requestLeader': 'Flavia Martinelli'}):
                    result = create_monthly_work(page, data)
                    self.assertEqual(result['workId'], '7')
                    self.assertEqual(result['attendant'], 'Rodrigo Zaparolli')
                    self.assertFalse(result['alreadyExists'])
                    self.assertEqual(len(created), 1)
                    result = create_monthly_work(page, data)
                    self.assertTrue(result['alreadyExists'])
                    self.assertEqual(result['workId'], '7')
                    self.assertEqual(len(created), 1, 'Must never save again for the same activity and attendant')
            finally:
                browser.close()

    def test_locate_with_icon_and_delayed_filter_postback(self):
        from edesk_mensal import action_control
        from playwright.sync_api import sync_playwright
        os.environ['PLAYWRIGHT_BROWSERS_PATH'] = str(ROOT / 'python/ms-playwright')
        with sync_playwright() as p:
            browser = p.chromium.launch(headless=True)
            try:
                page = browser.new_page()
                page.set_content("<div id='panel'></div><script>setTimeout(()=>{document.querySelector('#panel').innerHTML='<a onclick=window.clicked=true>\u2315 Localizar</a>'},300)</script>")
                action_control(page, 'Localizar', page.locator('#panel'), timeout=2000).click()
                self.assertTrue(page.evaluate('window.clicked'))
            finally:
                browser.close()

    def test_group_from_previous_flow_is_cleared_before_new_lookup(self):
        from edesk_mensal import clear_previous_group
        from playwright.sync_api import sync_playwright
        os.environ['PLAYWRIGHT_BROWSERS_PATH'] = str(ROOT / 'python/ms-playwright')
        with sync_playwright() as p:
            browser = p.chromium.launch(headless=True)
            try:
                page = browser.new_page()
                page.set_content('<table><tr><td><label for="group">Grupo de Tipos de Trabalho</label>'
                    '<input id="group" value="FLUXO DE IMPLANTAÇÃO PROMOB" readonly>'
                    '<input type="hidden" value="old-key">'
                    '<a onclick="group.value=\'\'"><img title="Limpar"></a></td></tr></table>')
                clear_previous_group(page)
                self.assertEqual(page.locator('#group').input_value(), '')
            finally:
                browser.close()

    def test_receipt_identifies_exact_request_attendant_and_activity(self):
        from edesk_mensal import receipt
        result = receipt(self.data(), '7', {'requestClient': 'PROMOB SOFTWARES S.A.'}, False)
        self.assertEqual(result['attendant'], 'Rodrigo Zaparolli')
        self.assertEqual(result['solicitacao'], '2268147')
        self.assertEqual(result['activity'], 'PS - Atividades Internas')

    def test_visible_native_actions_accept_links_images_and_hidden_duplicates(self):
        from edesk_mensal import action_control
        from playwright.sync_api import sync_playwright
        os.environ['PLAYWRIGHT_BROWSERS_PATH'] = str(ROOT / 'python/ms-playwright')
        variants = [
            '<a onclick="window.clicked=true"><span> Localizar </span></a>',
            '<input type="button" value="Localizar" onclick="window.clicked=true">',
            '<input type="image" alt="Localizar" onclick="window.clicked=true;return false">',
            '<a onclick="window.clicked=true"><img alt="Localizar"></a>',
            '<button aria-label="Localizar" onclick="window.clicked=true">Buscar</button>',
            '<a onclick="window.clicked=true"><span role="button">Localizar</span></a>',
        ]
        with sync_playwright() as p:
            browser = p.chromium.launch(headless=True)
            try:
                page = browser.new_page()
                for html in variants:
                    with self.subTest(html=html):
                        page.set_content('<button>Localizar</button><div id="cph1_rpvTrabalhos">'
                            '<button hidden>Localizar</button>' + html + '</div>')
                        action_control(page, 'Localizar', page.locator('#cph1_rpvTrabalhos')).click()
                        self.assertTrue(page.evaluate('window.clicked'))
                page.set_content('<button>Salvar</button><button>Salvar</button>')
                with self.assertRaises(RuntimeError):
                    action_control(page, 'Salvar')
            finally:
                browser.close()


    def test_insert_is_refused_outside_the_request_page(self):
        from unittest.mock import MagicMock
        page = MagicMock()
        page.url = 'https://monthly.test/Portal/Trabalho.aspx'
        with patch('edesk_mensal.request_identity'), patch('edesk_mensal.read_request_metadata',
                return_value={'requestTitle': 'Atividades Internas - Dezembro/2026'}),              patch('edesk_mensal.existing_monthly_work', return_value=None),              patch('edesk_mensal.action_control') as action:
            with self.assertRaisesRegex(RuntimeError, 'Inserir dentro'):
                create_monthly_work(page, self.data())
            action.assert_not_called()

    def test_rework_reason_is_cleared_using_its_original_lookup_eraser(self):
        from edesk_mensal import clear_previous_group, control
        from playwright.sync_api import sync_playwright
        os.environ['PLAYWRIGHT_BROWSERS_PATH'] = str(ROOT / 'python/ms-playwright')
        with sync_playwright() as p:
            browser = p.chromium.launch(headless=True)
            try:
                page = browser.new_page()
                page.set_content('<table><tr><td><label for="reason">Motivo de Retrabalho</label>'
                    '<input id="reason" value="Anterior" readonly><input type="hidden" value="key">'
                    '<a onclick="reason.value=\'\'"><img title="Limpar"></a></td></tr></table>')
                clear_previous_group(page, 'Motivo de Retrabalho', '')
                self.assertEqual(control(page, 'Motivo de Retrabalho').input_value(), '')
            finally:
                browser.close()


if __name__ == '__main__':
    unittest.main()
