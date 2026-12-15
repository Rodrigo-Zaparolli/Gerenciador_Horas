import unittest
from unittest.mock import patch
from cloud_run.account_policy import policy_for, validate_policy, MODULES
from local_edesk.account_authorization import denied_for

class AuthorizationTest(unittest.TestCase):
    def check(self, policy, path, body):
        with patch('local_edesk.account_authorization.enabled',return_value=True), patch('local_edesk.account_authorization.load_policy',return_value=policy):
            return denied_for({'sub':'consultor'},'fake-token',path,body)
    def test_disabled_blocks_every_operation(self):
        self.assertIsNotNone(self.check({'enabled':False},'/api/local-files',{'action':'read'}))
        self.assertIsNotNone(self.check({'enabled':False},'/api/edesk/status',{}))
    def test_edesk_consultation_and_send_separate(self):
        policy={'modules':{'edesk':'view'}}
        self.assertIsNone(self.check(policy,'/api/edesk/horas',{'enviar':False}))
        self.assertIsNotNone(self.check(policy,'/api/edesk/horas',{'enviar':True}))
    def test_comments_requires_both_permissions(self):
        p={'modules':{'edesk':'edit','comments':'view'}}
        self.assertIsNotNone(self.check(p,'/api/edesk/comentarios',{'enviar':True}))
        self.assertIsNone(self.check(p,'/api/edesk/comentarios',{'enviar':False}))
    def test_open_request_requires_read_access_to_projects_and_edesk(self):
        p={'modules':{'edesk':'view','projects':'view'}}
        self.assertIsNone(self.check(p,'/api/edesk/open-request',{'enviar':False}))
        p['modules']['projects']='none'
        self.assertIsNotNone(self.check(p,'/api/edesk/open-request',{'enviar':False}))
    def test_excel_read_only(self):
        p={'modules':{'spreadsheets':'view'}}
        self.assertIsNone(self.check(p,'/api/local-files',{'action':'excel-editor-read'}))
        self.assertIsNotNone(self.check(p,'/api/local-files',{'action':'excel-editor-write'}))
    def test_beta_opt_in(self):
        self.assertIsNotNone(self.check({},'/api/beta-voice',{}))
        self.assertIsNone(self.check({'beta':True},'/api/beta-voice',{}))
    def test_safe_defaults(self):
        p=policy_for('consultor')
        self.assertTrue(p['enabled']);self.assertFalse(p['beta'])
        self.assertEqual(set(p['modules']),set(MODULES))
        self.assertTrue(policy_for('q6VATBOiBVO4aOylefc35S9PrzE2',{'enabled':False})['enabled'])
    def test_malformed_policy(self):
        p=policy_for('consultor');p['role']=[]
        with self.assertRaises(ValueError):validate_policy(p)
        p=policy_for('consultor');p['modules']['hours']=[]
        with self.assertRaises(ValueError):validate_policy(p)
    def test_project_dependency(self):
        p=policy_for('consultor');p['modules']['projects']='view'
        with self.assertRaises(ValueError):validate_policy(p)
if __name__=='__main__':unittest.main(verbosity=2)
