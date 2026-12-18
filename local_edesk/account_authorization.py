"""Policy lookup using the already verified user's token; no admin key on PCs."""
import os
import json
import time
import hashlib
import threading
from pathlib import Path
from urllib.parse import quote
from cloud_run.account_policy import policy_for, permits

_cache = {}
_lock = threading.Lock()


def enabled():
    override = os.environ.get('GERENCIADOR_ADMIN_ACCESS_ENABLED')
    if override is not None:
        return override.lower() == 'true'
    try:
        return json.loads((Path(__file__).resolve().parents[1] / 'integration-release.json')
                          .read_text(encoding='utf-8-sig')).get('adminAccessEnabled') is True
    except (OSError, ValueError):
        return False


def _decode(value):
    if 'mapValue' in value:
        return {k: _decode(v) for k, v in value['mapValue'].get('fields', {}).items()}
    for kind in ('booleanValue', 'stringValue', 'integerValue'):
        if kind in value:
            return int(value[kind]) if kind == 'integerValue' else value[kind]
    return None


def load_policy(uid, token):
    import requests
    key = uid, hashlib.sha256(token.encode()).hexdigest()
    with _lock:
        found = _cache.get(key)
        if found and time.monotonic() - found[0] < 15:
            return found[1]
    response = requests.get(
        'https://firestore.googleapis.com/v1/projects/gerenciador-horas/databases/(default)/documents/admin_access/' + quote(uid, safe=''),
        headers={'Authorization': 'Bearer ' + token}, timeout=8)
    if response.status_code == 404:
        data = None  # Legacy accounts keep existing access until restricted.
    else:
        response.raise_for_status()
        data = {k: _decode(v) for k, v in response.json().get('fields', {}).items()}
    with _lock:
        if len(_cache) >= 256:
            _cache.clear()
        _cache[key] = time.monotonic(), data
    return data


def denied_for(user, token, path, body, *, local=True):
    if not enabled():
        return None
    if local:
        data = load_policy(user['sub'], token)
    else:
        from firebase_admin import firestore
        data = firestore.client().collection('admin_access').document(user['sub']).get().to_dict()
    uid = user['sub']
    policy = policy_for(uid, data)
    if not policy['enabled']:
        return 'Seu acesso ao Gerenciador foi desativado pelo administrador.'
    body = body if isinstance(body, dict) else {}
    if path == '/api/beta-voice':
        return None if policy['beta'] else 'Assistente BETA nao liberado para esta conta.'
    if path in {'/api/local-files', '/api/sharepoint/names'}:
        action = body.get('action', '')
        if action.startswith('orientation-'):
            writing = action in {'orientation-upload', 'orientation-delete'}
            if action == 'orientation-delete' and not policy['allowDelete']:
                return 'A exclusão de arquivos não está liberada para esta conta.'
            return None if permits(uid, data, 'orientations', write=writing) else 'Sem permissão para os arquivos de orientações.'
        module = 'projects' if action.startswith('project-move') or action == 'create-folder' else 'spreadsheets'
        writing = action in {'excel-editor-write', 'project-move-commit', 'create-folder', 'link-candidate'}
        return None if permits(uid, data, module, write=writing) else 'Sem permissao para esta operacao de arquivos.'
    if path.startswith('/api/zendesk/'):
        return None if permits(uid, data, 'requests', write=True) and permits(uid, data, 'edesk', write=True) else 'Solicitacoes externas nao liberadas para esta conta.'
    if path.startswith('/api/edesk/'):
        action = path.rsplit('/', 1)[-1]
        writing = body.get('enviar') is True
        if action == 'comment-batch-finish':
            writing = False  # Cleanup never saves or sends a business record.
        if not permits(uid, data, 'edesk', write=writing):
            return 'Sem permissao para consultar ou enviar dados ao E-Desk.'
        modules = {'open-request': 'projects', 'horas': 'hours', 'comentarios': 'comments', 'percentual': 'comments',
                   'fases': 'projects', 'finalizar': 'projects', 'adv': 'requests', 'mensal': 'projects', 'ns-interno': 'requests'}
        module = modules.get(action)
        if module and not permits(uid, data, module, write=writing):
            return 'O modulo desta operacao nao foi liberado para sua conta.'
    return None
