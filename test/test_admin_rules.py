"""Integration tests against an isolated Firestore emulator, never production."""
import os
import uuid
from pathlib import Path
import base64
import json
import time
import unittest
import requests

PROJECT = 'demo-gerenciador-admin'
BASE = 'http://127.0.0.1:8180/v1/projects/' + PROJECT + '/databases/(default)/documents'
OWNER = 'q6VATBOiBVO4aOylefc35S9PrzE2'
MODULES = ['projects','hours','comments','spreadsheets','emails','edesk','metrics','orientations','formats','checklists','requests','completed']

def token(uid):
    def enc(v): return base64.urlsafe_b64encode(json.dumps(v).encode()).decode().rstrip('=')
    return enc({'alg':'none','typ':'JWT'}) + '.' + enc({
        'sub':uid, 'user_id':uid, 'aud':PROJECT, 'iss':'https://securetoken.google.com/' + PROJECT,
        'iat':int(time.time()), 'exp':int(time.time())+3600, 'auth_time':int(time.time()),
        'email':uid+'@example.test', 'firebase':{'sign_in_provider':'password'}}) + '.'

def value(v):
    if isinstance(v, bool): return {'booleanValue':v}
    if isinstance(v, int): return {'integerValue':str(v)}
    if isinstance(v, dict): return {'mapValue':{'fields':fields(v)}}
    return {'stringValue':v}
def fields(v): return {k:value(x) for k,x in v.items()}
def headers(uid): return {'Authorization':'Bearer ' + ('owner' if uid == '__seed__' else token(uid))}
def patch(path,data,uid='__seed__'):
    return requests.patch(BASE+'/'+path,json={'fields':fields(data)},headers=headers(uid),timeout=10)
def get(path,uid):
    return requests.get(BASE+'/'+path,headers=headers(uid),timeout=10)
def policy(**changes):
    return {'enabled':True,'role':'Consultor','beta':False,'allowDelete':True,
            'modules':{m:'edit' for m in MODULES},'revision':0,**changes}

@unittest.skipUnless(os.environ.get('ADMIN_RULES_EMULATOR') == '1', 'Requires isolated Firestore emulator')
class RulesTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        assert PROJECT.startswith('demo-') and BASE.startswith('http://127.0.0.1:8180/')
        r=requests.put('http://127.0.0.1:8180/emulator/v1/projects/'+PROJECT+':securityRules',json={'rules':{'files':[{'name':'firestore.rules','content':Path('firestore.rules').read_text(encoding='utf-8')}]}})
        r.raise_for_status()

    def setUp(self):
        patch('admin_access/consultor',policy())
        patch('admin_access/secondary',policy(role='Administrador'))
        patch('users/consultor/projects/p',{'name':'test'})
        patch('users/consultor/projects/p/time_logs/l',{'hours':1})
        patch('usage_profiles/consultor',{'name':'Consultor','email':'consultor@example.test'})
    def test_legacy_own_and_cross_user(self):
        self.assertEqual(patch('users/legacy/projects/p',{'name':'own'},'legacy').status_code,200)
        self.assertEqual(get('users/consultor/projects/p','legacy').status_code,403)
    def test_user_cannot_escalate(self):
        self.assertEqual(patch('admin_access/consultor',policy(role='Administrador'),'consultor').status_code,403)
        self.assertEqual(get('usage_profiles','consultor').status_code,403)
        self.assertEqual(get('admin_access/secondary','consultor').status_code,403)
    def test_admin_list(self):
        self.assertEqual(get('usage_profiles',OWNER).status_code,200)
        self.assertEqual(get('usage_profiles','secondary').status_code,403)
    def test_disabled_account(self):
        patch('admin_access/consultor',policy(enabled=False))
        self.assertEqual(get('users/consultor/projects/p','consultor').status_code,403)
        self.assertEqual(get('admin_access/consultor','consultor').status_code,200)
        self.assertEqual(patch('users/consultor/projects/p',{'name':'blocked'},'consultor').status_code,403)
    def test_module_read_only(self):
        p=policy();p['modules']['projects']='view';patch('admin_access/consultor',p)
        self.assertEqual(get('users/consultor/projects/p','consultor').status_code,200)
        self.assertEqual(patch('users/consultor/projects/p',{'name':'blocked'},'consultor').status_code,403)
    def test_nested_hours_not_bypassed(self):
        p=policy();p['modules']['hours']='view';patch('admin_access/consultor',p)
        self.assertEqual(get('users/consultor/projects/p/time_logs/l','consultor').status_code,200)
        self.assertEqual(patch('users/consultor/projects/p/time_logs/l',{'hours':2},'consultor').status_code,403)
    def test_no_access_orientation(self):
        p=policy();p['modules']['orientations']='none';patch('admin_access/consultor',p)
        patch('users/consultor/orientacoes/o',{'name':'test'})
        self.assertEqual(get('users/consultor/orientacoes/o','consultor').status_code,403)
        self.assertEqual(patch('users/consultor/orientacoes/o',{'name':'new'},'consultor').status_code,403)
    def test_delete_block(self):
        patch('admin_access/consultor',policy(allowDelete=False))
        r=requests.delete(BASE+'/users/consultor/projects/p',headers=headers('consultor'),timeout=10)
        self.assertEqual(r.status_code,403)
    def test_admin_cannot_read_projects_of_others(self):
        self.assertEqual(get('users/consultor/projects/p',OWNER).status_code,403)
    def test_atomic_policy_and_audit(self):
        uid='consultor';audit=uuid.uuid4().hex;p=policy(revision=1)
        p.update(updatedBy=OWNER,auditId=audit)
        writes=[{'update':{'name':BASE.split('/v1/')[1]+'/admin_access/'+uid,'fields':fields(p)},
                 'updateTransforms':[{'fieldPath':'updatedAt','setToServerValue':'REQUEST_TIME'}]},
                {'update':{'name':BASE.split('/v1/')[1]+'/admin_audit/'+audit,
                 'fields':fields({'actor':OWNER,'target':uid,'revision':1,'operation':'access_updated'})},
                 'updateTransforms':[{'fieldPath':'at','setToServerValue':'REQUEST_TIME'}]}]
        r=requests.post(BASE+':commit',json={'writes':writes},headers=headers(OWNER),timeout=10)
        self.assertEqual(r.status_code,200,r.text)
        # Stale revision and an audit-free write must both be rejected.
        self.assertEqual(requests.post(BASE+':commit',json={'writes':writes},headers=headers(OWNER),timeout=10).status_code,403)
        self.assertEqual(patch('admin_access/consultor',policy(revision=2),OWNER).status_code,403)
    def test_protected_admin(self):
        self.assertEqual(patch('admin_access/'+OWNER,policy(enabled=False),'secondary').status_code,403)
        self.assertEqual(patch('admin_access/secondary',policy(enabled=False),'secondary').status_code,403)
    def test_event_server_timestamp_and_source(self):
        name=BASE.split('/v1/')[1]+'/usage_profiles/consultor/events/'+uuid.uuid4().hex
        w={'update':{'name':name,'fields':fields({'module':'hours','action':'hours_saved','outcome':'success','source':'app'})},
           'updateTransforms':[{'fieldPath':'at','setToServerValue':'REQUEST_TIME'}]}
        r=requests.post(BASE+':commit',json={'writes':[w]},headers=headers('consultor'),timeout=10)
        self.assertEqual(r.status_code,200,r.text)
        self.assertEqual(get('usage_profiles/consultor/events',OWNER).status_code,200)
        w['update']['fields']['source']=value('server')
        self.assertEqual(requests.post(BASE+':commit',json={'writes':[w]},headers=headers('consultor'),timeout=10).status_code,403)
        self.assertEqual(get('usage_profiles/consultor/events','legacy').status_code,403)
if __name__ == '__main__': unittest.main(verbosity=2)
