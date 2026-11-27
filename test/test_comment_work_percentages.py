import unittest
from edesk_bot.comment_work_percentages import parse_work_percentages, update_work_percentages
class WorkPercentagesTest(unittest.TestCase):
 def test_individual_receipts_stop_after_failure(self):
  targets=parse_work_percentages({'percentuaisTrabalhos':[{'idTrabalho':str(i),'percentualRealizado':i*10} for i in range(1,4)]})
  calls=[]; receipts=[]
  def update(work,value):
   calls.append(work)
   if work=='2': raise RuntimeError('unconfirmed')
  with self.assertRaises(RuntimeError): update_work_percentages(targets,update,receipts)
  self.assertEqual(calls,['1','2'])
  self.assertEqual([r['confirmed'] for r in receipts],[True,False,False])
  self.assertEqual([r['attempted'] for r in receipts],[True,True,False])
 def test_duplicate_and_invalid_targets_rejected(self):
  for values in [[('1',10),('1',20)],[('x',10)],[('1',101)],[('1',None)]]:
   with self.assertRaises(ValueError): parse_work_percentages({'percentuaisTrabalhos':[{'idTrabalho':i,'percentualRealizado':v} for i,v in values]})
 def test_zero_and_hundred_are_valid(self):
  self.assertEqual(len(parse_work_percentages({'percentuaisTrabalhos':[{'idTrabalho':'1','percentualRealizado':0},{'idTrabalho':'2','percentualRealizado':100}]})),2)
if __name__=='__main__': unittest.main()
