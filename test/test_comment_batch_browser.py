import contextlib
import io
import os
import tempfile
import unittest
from pathlib import Path
from unittest.mock import Mock, patch
from edesk_bot.comment_list_layout import compact_comment_lists
from local_edesk.comment_batch_browser import _worker

class CommentBatchBrowserTests(unittest.TestCase):
 def test_two_jobs_share_browser_and_return_individual_receipts(self):
  with tempfile.TemporaryDirectory() as folder, patch.dict(os.environ):
   environment=dict(os.environ,EDESK_PROFILE_DIR=folder)
   connection=Mock();connection.poll.side_effect=[True,True,False]
   connection.recv.side_effect=[(str(Path(folder)/'fake.py'),'first.json',environment),(str(Path(folder)/'fake.py'),'second.json',environment)]
   playwright=Mock();context=playwright.chromium.launch_persistent_context.return_value
   guards=[Mock(),Mock()];context.new_page.side_effect=guards
   guards[0].is_closed.return_value=False
   calls=[]
   def execute(script,run_name,init_globals):
    calls.append(init_globals['_EDESK_BATCH_BROWSER'][1])
    print('{"commentSaved":true}')
    raise SystemExit(0)
   with patch('playwright.sync_api.sync_playwright') as start,patch('local_edesk.comment_batch_browser.runpy.run_path',side_effect=execute),patch('local_edesk.comment_batch_browser.os.setsid',create=True):
    start.return_value.start.return_value=playwright
    _worker(connection)
   self.assertEqual(calls,[context,context])
   playwright.chromium.launch_persistent_context.assert_called_once()
   self.assertEqual(connection.send.call_count,2)
   for result in connection.send.call_args_list:
    self.assertEqual(result.args[0][0],0)
    self.assertIn('commentSaved',result.args[0][1])
   guards[0].close.assert_called_once()
   context.close.assert_called_once()
 def test_real_worker_process_keeps_context_between_jobs(self):
  from local_edesk.comment_batch_browser import BrowserWorker, BatchProcess
  import json, sys
  with tempfile.TemporaryDirectory() as folder:
   root=Path(folder); package=root/'playwright';package.mkdir()
   (package/'__init__.py').write_text('')
   (package/'sync_api.py').write_text("from types import SimpleNamespace as N\nclass Context:\n def new_page(self): return N(close=lambda:None,is_closed=lambda:False)\n def close(self): pass\ndef sync_playwright():\n return N(start=lambda:N(chromium=N(launch_persistent_context=lambda **kwargs:Context()),stop=lambda:None))\n")
   script=root/'fake.py'
   script.write_text("import json\nprint(json.dumps({'context':id(_EDESK_BATCH_BROWSER[1]),'receipt':True}))\nraise SystemExit(0)\n")
   sys.path.insert(0,str(root))
   worker=None
   try:
    worker=BrowserWorker(('fixture',folder))
    results=[]
    for number in range(2):
     worker.connection.send((str(script),str(number),dict(os.environ,EDESK_PROFILE_DIR=folder)))
     job=BatchProcess(worker); output,errors=job.communicate(timeout=20)
     self.assertEqual(job.returncode,0,errors)
     results.append(json.loads(output))
    self.assertEqual(results[0]['context'],results[1]['context'])
   finally:
    if worker:worker.stop()
    sys.path.remove(str(root))
 def test_worker_is_not_shared_between_accounts_or_profiles(self):
  from local_edesk import comment_batch_browser as module
  first,second=Mock(),Mock()
  first.key=('one','profile-one');first.process.is_alive.return_value=True
  first.process.pid=1;second.process.pid=2
  with patch.object(module,'_current',first),patch.object(module,'BrowserWorker',return_value=second) as create:
   module.start('two','script.py','request.json',{'EDESK_PROFILE_DIR':'profile-two'})
   first.stop.assert_called_once()
   create.assert_called_once_with(('two','profile-two'))
   second.connection.send.assert_called_once()
 def test_list_markup_has_no_destination_list_margins(self):
  source='<p>Next:</p><ul><li>First</li><li>Second</li></ul>'
  result=compact_comment_lists(source)
  self.assertNotIn('<ul',result);self.assertNotIn('<li',result)
  self.assertEqual(result.count('&#8226;'),2)
  self.assertNotIn('<br',result)
 def test_intentional_blank_and_images_preserved(self):
  source='<p>Next:</p><p><br></p><ul><li><strong>First</strong><img src="data:image/png;base64,YQ=="></li></ul>'
  result=compact_comment_lists(source)
  self.assertIn('<p><br></p>',result)
  self.assertIn('<strong>First</strong>',result)
  self.assertIn('data:image/png;base64,YQ==',result)
 def test_numbering_and_nested_lists(self):
  result=compact_comment_lists('<ol><li>One<ul><li>Child</li></ul></li><li>Two</li></ol>')
  self.assertIn('1.&nbsp;&nbsp;One',result)
  self.assertIn('2.&nbsp;&nbsp;Two',result)
  self.assertIn('&#8226;&nbsp;&nbsp;Child',result)
 def test_compact_rows_under_destination_list_css(self):
  from playwright.sync_api import sync_playwright
  content=compact_comment_lists('<div>Next:</div><ul><li>First</li><li>Second</li></ul>')
  with sync_playwright() as pw:
   browser=pw.chromium.launch(headless=True)
   try:
    page=browser.new_page()
    page.set_content('<style>body{font:16px Arial;line-height:23px} ul,li{margin-top:16px!important;margin-bottom:16px!important}</style>'+content)
    first=page.get_by_text('First',exact=False).last.bounding_box()
    second=page.get_by_text('Second',exact=False).last.bounding_box()
    self.assertLessEqual(second['y']-first['y'],24)
   finally:browser.close()
 def test_finish_closes_only_authenticated_owner(self):
  from local_edesk import comment_batch_browser as module
  worker=Mock();worker.key=('owner','profile')
  with patch.object(module,'_current',worker):
   self.assertFalse(module.finish('someone-else'))
   worker.stop.assert_not_called()
   self.assertTrue(module.finish('owner'))
   worker.stop.assert_called_once()
   self.assertIsNone(module._current)
 def test_without_lists_is_unchanged(self):
  source='<p>Hello</p><p><br></p><p>World</p>'
  self.assertEqual(compact_comment_lists(source),source)
if __name__=='__main__': unittest.main()
