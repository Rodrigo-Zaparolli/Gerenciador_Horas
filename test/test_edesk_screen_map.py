"""Mantem edesk_bot/screen_map.py sincronizado com os seletores usados pelos scripts."""
import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'scripts'))
sys.path.insert(0, str(ROOT / 'edesk_bot'))

import edesk_selector_inventory as inventory  # noqa: E402
import screen_map  # noqa: E402

ID = re.compile(r'#[A-Za-z0-9_]+')


def scripts_ids():
    found = set()
    for item in inventory.collect():
        found.update(ID.findall(item['selector']))
    return found


def mapped_ids():
    found = set()
    for selector in screen_map.all_selectors():
        found.update(ID.findall(selector))
    return found


class ScreenMapTests(unittest.TestCase):
    def test_every_id_used_by_the_scripts_is_documented(self):
        missing = scripts_ids() - mapped_ids()
        self.assertFalse(missing, f'ids usados nos scripts e ausentes de screen_map.py: {sorted(missing)}')

    def test_every_mapped_selector_still_exists_in_the_scripts(self):
        sources = ''.join(path.read_text(encoding='utf-8-sig') for path in (ROOT / 'edesk_bot').glob('*.py')
                          if path.name != 'screen_map.py')
        gone = [selector for selector in screen_map.all_selectors() if selector not in sources]
        self.assertFalse(gone, f'seletores do mapa que nao existem mais no codigo: {gone}')

    def test_map_shape(self):
        for name, screen in screen_map.SCREENS.items():
            self.assertTrue(screen['title'] and screen['elements'], name)
        for name in screen_map.SELF_CONTAINED:
            self.assertIn(name, screen_map.SCREENS)


class _Locator:
    def __init__(self, present):
        self.present = present

    def count(self):
        if self.present is None:
            raise RuntimeError('pagina fechada')
        return 1 if self.present else 0


class _Page:
    def __init__(self, present=(), broken=False):
        self.present, self.broken = set(present), broken

    def locator(self, selector):
        return _Locator(None if self.broken else selector in self.present)


class HealthCheckTests(unittest.TestCase):
    def setUp(self):
        import edesk_saude
        self.saude = edesk_saude
        self.grid = set(screen_map.SCREENS['grid']['elements'])

    def test_all_present_is_healthy(self):
        screens = self.saude.check_screens(_Page(self.grid))
        self.assertTrue(self.saude.summarize(screens))
        self.assertEqual(screens['grid']['missing'], [])

    def test_reports_exactly_the_missing_elements(self):
        screens = self.saude.check_screens(_Page(self.grid - {'#cph1_btnLocSol'}))
        self.assertFalse(self.saude.summarize(screens))
        self.assertEqual(screens['grid']['missing'], ['#cph1_btnLocSol'])

    def test_closed_page_counts_everything_as_missing(self):
        screens = self.saude.check_screens(_Page(broken=True))
        self.assertEqual(set(screens['grid']['missing']), self.grid)

    def test_refuses_to_run_unless_read_only(self):
        source = (ROOT / 'edesk_bot' / 'edesk_saude.py').read_text(encoding='utf-8')
        self.assertIn("data.get('enviar') is not False", source)
        self.assertIn('protect_read_only', source)
        self.assertNotIn('.click(', source)
        self.assertNotIn('.fill(', source)


if __name__ == '__main__':
    unittest.main()
