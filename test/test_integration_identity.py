import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch
from local_edesk.integration_identity import installed_identity

class IntegrationIdentityTests(unittest.TestCase):
    def test_running_identity_is_not_reread_from_replaced_metadata(self):
        before = installed_identity()
        with patch('local_edesk.integration_identity._read_identity', side_effect=AssertionError('must use startup identity')):
            self.assertEqual(installed_identity(), before)
    def test_installed_label_and_technical_version_are_independent(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            file = root / 'integration-release.json'
            file.write_text(json.dumps({'version': '1', 'generation': 1, 'displayVersion': 'V01', 'appDisplayVersion': 'V02'}))
            self.assertEqual(installed_identity(root), {'integrationPackageVersion': 'beta-pilot-1', 'integrationPackageNumber': '1', 'integrationPackageGeneration': 1, 'integrationDisplayVersion': 'V01'})
            file.write_text(json.dumps({'version': '102'}))
            self.assertEqual(installed_identity(root), {'integrationPackageVersion': 'beta-pilot-102', 'integrationPackageNumber': '102', 'integrationPackageGeneration': 0})
            file.write_text('{}')
            self.assertEqual(installed_identity(root), {})

if __name__ == '__main__': unittest.main()
