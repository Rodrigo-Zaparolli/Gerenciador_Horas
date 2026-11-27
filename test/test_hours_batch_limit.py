import os,sys,tempfile,unittest
from pathlib import Path
from unittest.mock import patch
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'edesk_bot'))
from edesk_horas import hours_failure_context
from local_edesk import journal
class HoursBatchLimitTest(unittest.TestCase):
 def test_five_works_including_longer_than_three_hours_are_accepted(self):
  works=[{'solicitacao':str(2268000+i),'idTrabalho':'2','horas':[{'data':'25/11/2026','inicio':'08:00','fim':'12:30','descricao':'Fixture','tarefa':'Fixture'}]} for i in range(5)]
  with tempfile.TemporaryDirectory() as folder,patch.dict(os.environ,{'EDESK_JOURNAL_PATH':str(Path(folder)/'history.sqlite3')}):
   data,keys,skipped=journal.prepare('fixture',{'trabalhos':works})
   self.assertEqual(len(data['trabalhos']),5);self.assertEqual(len(keys),5);self.assertEqual(skipped,0)
 def test_error_identifies_fourth_work_without_exposing_raw_failure(self):
  receipt=hours_failure_context('Abrir trabalho',4,5,'2268004','2')
  self.assertIn('4 de 5',receipt['message']);self.assertEqual(receipt['requestId'],'2268004')
if __name__=='__main__':unittest.main()
