import sys
import unittest
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import Mock, patch
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'edesk_bot'))
import config


class AuthSessionRecoveryTests(unittest.TestCase):
    def page(self, host='promobid.promob.com', rejected=True):
        return SimpleNamespace(is_closed=lambda: False, url='https://'+host+'/',
            evaluate=Mock(return_value=rejected), context=Mock(), goto=Mock())

    def test_closed_window_aborts_without_waiting_or_clearing(self):
        page=self.page();page.is_closed=lambda:True
        with self.assertRaises(config.AuthenticationSessionError) as failure:
            config.check_authentication_page(page)
        self.assertEqual(failure.exception.code,'auth_window_closed')
        page.context.clear_cookies.assert_not_called()

    def test_rejected_identity_recovers_once_and_preserves_other_domains(self):
        page=self.page()
        with patch.object(config,'save_session_cookies') as save:
            self.assertTrue(config.check_authentication_page(page))
        domain=page.context.clear_cookies.call_args.kwargs['domain']
        for host in ['promobid.promob.com','.identity.promob.com']:
            self.assertIsNotNone(domain.fullmatch(host))
        for host in ['gerenciador-horas.web.app','promob.e-desk.com.br','evilpromobid.promob.com']:
            self.assertIsNone(domain.fullmatch(host))
        save.assert_called_once_with(page.context)
        page.goto.assert_called_once_with(config.EDESK_URL,wait_until='domcontentloaded',timeout=60000)
        with self.assertRaises(config.AuthenticationSessionError) as failure:
            config.check_authentication_page(page,True)
        self.assertEqual(failure.exception.code,'auth_session_rejected')
        self.assertEqual(page.goto.call_count,1)

    def test_valid_identity_and_other_sites_are_untouched(self):
        for page in [self.page(rejected=False),self.page(host='promob.e-desk.com.br')]:
            self.assertFalse(config.check_authentication_page(page))
            page.context.clear_cookies.assert_not_called()
            page.goto.assert_not_called()

if __name__=='__main__':unittest.main()
