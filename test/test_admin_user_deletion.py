import unittest
from types import SimpleNamespace
from unittest.mock import Mock
from cloud_run.admin_user_deletion import delete_user_account
from cloud_run.account_policy import OWNER_UID

class DeletionTest(unittest.TestCase):
    def setup_case(self):
        records={}
        class Ref:
            def __init__(self,path): self.path=path;self.id=path.split('/')[-1]
            def get(self): return SimpleNamespace(to_dict=lambda:records.get(self.path))
        class Batch:
            def __init__(self): self.writes=[]
            def set(self,ref,data,merge=False): self.writes.append((ref.path,data,merge))
            def commit(self):
                for path,data,merge in self.writes:
                    records[path]={**records.get(path,{}),**data} if merge else data
        db=SimpleNamespace(collection=lambda name:SimpleNamespace(document=lambda uid:Ref(name+'/'+uid)),batch=Batch)
        class Missing(Exception): pass
        auth=Mock();auth.UserNotFoundError=Missing;auth.get_user.return_value=SimpleNamespace(email='test@example.invalid')
        return db,auth,records
    def test_owner_protected_and_other_actors_rejected(self):
        db,auth,records=self.setup_case()
        for actor,uid in [(OWNER_UID,OWNER_UID),('consultor','target')]:
            with self.assertRaises(PermissionError):delete_user_account(db,auth,'now',actor,uid,'test@example.invalid')
        auth.delete_user.assert_not_called();self.assertFalse(records)
    def test_wrong_email_never_changes_account(self):
        db,auth,records=self.setup_case()
        with self.assertRaises(ValueError):delete_user_account(db,auth,'now',OWNER_UID,'target','wrong')
        auth.delete_user.assert_not_called();self.assertFalse(records)
    def test_deletion_preserves_business_data_and_blocks_access(self):
        db,auth,records=self.setup_case();records['users/target/projects/p']={'hours':8}
        result=delete_user_account(db,auth,'now',OWNER_UID,'target','test@example.invalid')
        self.assertTrue(result['deleted']);self.assertFalse(records['admin_access/target']['enabled'])
        self.assertTrue(records['usage_profiles/target']['deleted']);self.assertEqual(records['users/target/projects/p'],{'hours':8})
        auth.delete_user.assert_called_once_with('target');auth.revoke_refresh_tokens.assert_called_once_with('target')
    def test_retry_after_auth_deletion_only_finishes_metadata(self):
        db,auth,records=self.setup_case();records['admin_audit/user_delete_target']={'operation':'user_deletion_started','confirmation':'test@example.invalid'}
        auth.get_user.side_effect=auth.UserNotFoundError()
        self.assertTrue(delete_user_account(db,auth,'now',OWNER_UID,'target','test@example.invalid')['deleted'])
        auth.delete_user.assert_not_called()
    def test_failed_auth_deletion_is_not_reported_as_success(self):
        db,auth,records=self.setup_case();auth.delete_user.side_effect=RuntimeError('offline')
        with self.assertRaises(RuntimeError):delete_user_account(db,auth,'now',OWNER_UID,'target','test@example.invalid')
        self.assertFalse(records['admin_access/target']['enabled']);self.assertNotIn('usage_profiles/target',records)
