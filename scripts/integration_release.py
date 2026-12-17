"""One source of package identity; does not install or publish anything."""
import json
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]


def release(root=ROOT):
    data = json.loads((Path(root) / 'integration-release.json').read_text(encoding='utf-8-sig'))
    if (not isinstance(data, dict) or type(data.get('schemaVersion')) is not int or data.get('schemaVersion') != 1
            or not isinstance(data.get('version'), str)
            or not re.fullmatch(r'[1-9][0-9]{0,5}', data['version'])
            or data.get('status') not in {'candidate', 'released'}):
        raise ValueError('Revise integration-release.json: identidade de versao invalida.')
    return data


def package_name(kind, root=ROOT):
    templates = {
        'complete': 'integracao-edesk-completa-windows-v{}.zip',
        'update': 'atualizacao-integracao-completa-{}.zip',
        'opener': 'abertura-local-windows-v{}.zip',
    }
    return templates[kind].format(release(root)['version'])


def destination(kind, output_dir=None, root=ROOT):
    folder = Path(output_dir) if output_dir is not None else Path(root) / 'artifacts' / 'integration' / ('v' + release(root)['version'])
    target = folder / package_name(kind, root)
    if target.exists():
        raise FileExistsError(f'Pacote existente preservado: {target}. Use outro diretorio de saida.')
    folder.mkdir(parents=True, exist_ok=True)
    return target
