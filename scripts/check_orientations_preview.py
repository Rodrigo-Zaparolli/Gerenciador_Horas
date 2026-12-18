"""Browser check of the isolated Flutter fixture. Never accesses Firebase."""
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import json
import threading
from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'output/orientations-preview'
OUT.mkdir(parents=True, exist_ok=True)

class QuietHandler(SimpleHTTPRequestHandler):
    def log_message(self, *args):
        pass

server = ThreadingHTTPServer(('127.0.0.1', 0), partial(QuietHandler, directory=str(ROOT / 'build/orientations-preview')))
threading.Thread(target=server.serve_forever, daemon=True).start()
try:
    with sync_playwright() as p:
        browser = p.chromium.launch(executable_path=str(ROOT / 'python/ms-playwright/chromium-1187/chrome-win/chrome.exe'), headless=True)
        page = browser.new_page(viewport={'width': 1440, 'height': 1000}, accept_downloads=True)
        errors = []
        page.on('pageerror', lambda e: errors.append(str(e)))
        url = f'http://127.0.0.1:{server.server_port}/'
        page.goto(url)
        page.locator('flutter-view').wait_for(timeout=60000)
        page.locator('flt-semantics-placeholder').evaluate('e => e.click()')
        page.get_by_role('button', name='Nova orientação').wait_for(timeout=30000)
        page.screenshot(path=str(OUT / 'desktop-dark.png'))
        search = page.get_by_role('textbox').first
        search.fill('CONFIGURACAO')
        page.get_by_text('1 resultados', exact=True).wait_for()
        search.fill('CONFERENCIA')
        page.get_by_text('1 resultados', exact=True).wait_for()
        search.fill('')
        page.get_by_role('tab', name='PDFs (2)').click()
        frame = page.locator('iframe[title="Visualizador de PDF com paginação"]')
        frame.wait_for()
        source = frame.get_attribute('src').split('#')[0]
        assert source.startswith('blob:')
        assert page.evaluate('async url => (await (await fetch(url)).text()).startsWith("%PDF-")', source)
        with page.expect_download() as downloaded:
            page.get_by_role('button', name='Baixar', exact=True).click()
        target = OUT / 'downloaded.pdf'
        downloaded.value.save_as(str(target))
        assert target.read_bytes().startswith(b'%PDF-')
        assert downloaded.value.suggested_filename == 'Manual de implantação.pdf'
        with page.expect_popup() as popup:
            page.get_by_role('button', name='Abrir em nova aba').click()
        assert popup.value.url.startswith('blob:')
        popup.value.close()
        page.wait_for_timeout(1500)  # Let Chromium's native PDF toolbar finish painting.
        page.screenshot(path=str(OUT / 'desktop-pdf.png'))
        page.get_by_role('button', name='Editar', exact=True).click()
        zone = page.locator('div[style*="dashed"]')
        zone.wait_for()
        zone.evaluate('''element => {
            const transfer = new DataTransfer();
            for (const name of ['adicional.pdf', 'outro.pdf']) transfer.items.add(new File(['%PDF-1.7\\nfixture'], name, {type:'application/pdf'}));
            element.dispatchEvent(new DragEvent('drop', {dataTransfer:transfer,bubbles:true,cancelable:true}));
        }''')
        page.get_by_role('button', name='Salvar', exact=True).click()
        page.get_by_role('tab', name='PDFs (4)').wait_for()
        page.get_by_role('button', name='Editar', exact=True).click()
        zone.wait_for()
        zone.evaluate('''element => {
            const transfer = new DataTransfer();
            transfer.items.add(new File([new Uint8Array(10*1024*1024+1)], 'grande.pdf', {type:'application/pdf'}));
            element.dispatchEvent(new DragEvent('drop', {dataTransfer:transfer,bubbles:true,cancelable:true}));
        }''')
        page.get_by_text('"grande.pdf" passa de 10 MB. Reduza o arquivo e tente de novo.', exact=True).wait_for()
        page.keyboard.press('Escape')
        page.get_by_role('button', name='Editar', exact=True).wait_for()
        page.set_viewport_size({'width': 760, 'height': 1000})
        page.screenshot(path=str(OUT / 'narrow-dark.png'), full_page=True)
        page.goto(url + '?theme=light')
        page.locator('flutter-view').wait_for(timeout=60000)
        page.locator('flt-semantics-placeholder').evaluate('e => e.click()')
        page.get_by_role('button', name='Nova orientação').wait_for(timeout=30000)
        page.set_viewport_size({'width': 1440, 'height': 1000})
        page.screenshot(path=str(OUT / 'desktop-light.png'))
        assert not errors, errors
        (OUT / 'result.json').write_text(json.dumps({'ok': True, 'checks': ['search_body_accents', 'search_pdf_name', 'embedded_pdf', 'download', 'new_tab', 'multiple_drop', 'pdf_size_limit', 'escape', 'narrow', 'dark_light'], 'errors': errors}, indent=2))
        browser.close()
        print('ORIENTATIONS_BROWSER_OK: search, PDF viewer/download/new tab, multiple drop, size limit, Escape, narrow and themes; no Firebase writes')
finally:
    server.shutdown()
