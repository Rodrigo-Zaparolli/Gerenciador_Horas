import sys
import unittest
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'edesk_bot'))
from edesk_horas import aguardar_formulario_horas
from playwright.sync_api import sync_playwright

class HoursFormReadyTest(unittest.TestCase):
    def test_waits_for_postback_and_replacement_controls(self):
        with sync_playwright() as playwright:
            browser = playwright.chromium.launch(channel='msedge', headless=True)
            try:
                page = browser.new_page()
                page.set_content('''<script>
                  window.busy = true;
                  window.Sys = {WebForms:{PageRequestManager:{getInstance:()=>({get_isInAsyncPostBack:()=>window.busy})}}};
                  setTimeout(()=>{
                    for (const id of ['cph1_txtDatTem','cph1_txtHorIni','cph1_txtHorFin','cph1_ddlTipReg','cph1_txtRea']) {
                      const field=document.createElement('input'); field.id=id; document.body.appendChild(field);
                    }
                    window.busy=false;
                  }, 800);
                </script>''')
                aguardar_formulario_horas(page)
                self.assertFalse(page.evaluate('window.busy'))
                page.locator('#cph1_txtHorIni').fill('08:00')
                self.assertEqual(page.locator('#cph1_txtHorIni').input_value(), '08:00')
            finally:
                browser.close()

if __name__ == '__main__': unittest.main()
