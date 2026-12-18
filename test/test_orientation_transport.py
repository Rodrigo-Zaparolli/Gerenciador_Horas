"""Browser -> real JS bridge -> authenticated Flask route -> temporary PDFs."""
import base64
import json
import os
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch
from playwright.sync_api import sync_playwright
from local_edesk import files_server, local_files

ROOT = Path(__file__).resolve().parents[1]
ORIGIN = 'https://gerenciador-horas.web.app'

class OrientationTransportTest(unittest.TestCase):
    def test_browser_bridge_writes_and_reads_only_authenticated_accounts_files(self):
        os.environ['PLAYWRIGHT_BROWSERS_PATH'] = str(ROOT / 'python/ms-playwright')
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            synced = root / 'synced'
            synced.mkdir()
            with patch.object(local_files, 'DB_PATH', root / 'links.sqlite3'), patch.object(local_files, 'LEGACY_DB_PATH', root / 'no-legacy.sqlite3'), \
                 patch.object(local_files, 'choose', return_value=str(synced)), \
                 patch.object(files_server, 'verify_token', side_effect=lambda token: {'sub': token.removeprefix('fixture-')}), \
                 patch('local_edesk.account_authorization.enabled', return_value=False), sync_playwright() as driver:
                browser = driver.chromium.launch(headless=True)
                try:
                    page = browser.new_page()
                    page.add_init_script("navigator.permissions.query=async()=>({state:'granted'})")
                    client = files_server.app.test_client()
                    def respond(route):
                        req = route.request
                        if req.url.startswith('http://127.0.0.1:8765/'):
                            response = client.post('/api/local-files', base_url='http://127.0.0.1:8765', data=req.post_data,
                              headers={'Authorization': req.headers.get('authorization', ''), 'Content-Type': 'application/json', 'Origin': ORIGIN})
                            route.fulfill(status=response.status_code, headers=dict(response.headers), body=response.data)
                        else:
                            route.fulfill(content_type='text/html', body='<html><body>Isolated orientation transport fixture</body></html>')
                    page.route('**/*', respond)
                    page.goto(ORIGIN)
                    page.add_script_tag(content=(ROOT / 'web/native_local_files_v2.js').read_text(encoding='utf-8'))
                    def call(action, uid='alice', **kwargs):
                        return json.loads(page.evaluate('args=>nativeLocalFilesRequest(JSON.stringify(args))', {'action': action, 'token': 'fixture-' + uid, **kwargs}))
                    selected = call('orientation-folder', documentData={'sharepointUrl': 'https://example.sharepoint.com/sites/team/shared'})
                    self.assertEqual(selected['status'], 200)
                    identifier = selected['data']['folderId']
                    content = b'%PDF-1.7\n' + b'x' * 45000
                    uploaded = call('orientation-upload', documentData={'folderId': identifier, 'documentId': 'guide',
                      'name': 'Manual.pdf', 'base64': base64.b64encode(content).decode(), 'mimeType': 'application/pdf'})
                    self.assertEqual(uploaded['status'], 200, uploaded)
                    pdf = uploaded['data']
                    self.assertEqual(len(list(synced.rglob('*.pdf'))), 1)
                    read = call('orientation-read', reference=pdf['reference'], documentData={'sha256': pdf['sha256']})
                    self.assertEqual(read['status'], 200)
                    self.assertEqual(base64.b64decode(read['data']['base64']), content)
                    foreign = call('orientation-read', uid='bob', reference=pdf['reference'])
                    self.assertNotEqual(foreign['status'], 200)
                    rejected = client.post('/api/local-files', base_url='http://127.0.0.1:8765', json={'action': 'read', 'unused': 'x' * 45000},
                      headers={'Authorization': 'Bearer fixture-alice', 'Origin': ORIGIN})
                    self.assertEqual(rejected.status_code, 413)
                    self.assertTrue(call('orientation-delete', reference=pdf['reference'], documentData={'sha256': pdf['sha256']})['data']['deleted'])
                    self.assertFalse(list(synced.rglob('*.pdf')))
                finally:
                    browser.close()

if __name__ == '__main__': unittest.main()
