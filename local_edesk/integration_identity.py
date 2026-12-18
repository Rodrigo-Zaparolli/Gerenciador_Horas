"""Installed package identity; never substitutes the remote/latest version."""
import json
from pathlib import Path
import re


def _read_identity(root=None):
    try:
        base = Path(root) if root is not None else Path(__file__).resolve().parents[1]
        metadata = json.loads((base / 'integration-release.json').read_text(encoding='utf-8-sig'))
        version, display = metadata['version'], metadata.get('displayVersion')
        if not isinstance(version, str) or not re.fullmatch(r'[1-9][0-9]{0,5}', version):
            return {}
        result = {'integrationPackageVersion': 'beta-pilot-' + version, 'integrationPackageNumber': version}
        generation = metadata.get('generation', 0)
        if type(generation) is int and generation >= 0:
            result['integrationPackageGeneration'] = generation
        if isinstance(display, str) and re.fullmatch(r'V[0-9]{2,6}(R[0-9]{1,3})?', display):
            result['integrationDisplayVersion'] = display
        return result
    except (OSError, ValueError, KeyError, TypeError):
        return {}


_RUNNING_IDENTITY = _read_identity()


def installed_identity(root=None):
    # A replaced metadata file is not evidence that the running code updated.
    return dict(_RUNNING_IDENTITY) if root is None else _read_identity(root)
