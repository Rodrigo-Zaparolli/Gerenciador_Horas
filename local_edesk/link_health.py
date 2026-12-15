"""Estado de um vinculo de planilha e descoberta de planilhas numa pasta de projeto.

Somente leitura e sem Excel: nao abre o arquivo para escrita, nao baixa arquivos
"somente online" do OneDrive e nunca devolve caminhos absolutos.
"""
import os
import re
from datetime import datetime, timezone
from pathlib import Path

WORKBOOK_EXTENSIONS = {'.xlsx', '.xlsm', '.xls'}
MAX_DEPTH = 2
# Windows: OFFLINE, RECALL_ON_OPEN e RECALL_ON_DATA_ACCESS (arquivo so na nuvem).
_CLOUD_ONLY = 0x1000 | 0x40000 | 0x400000
_REPARSE = 0x400


def _iso(timestamp):
    return datetime.fromtimestamp(timestamp, timezone.utc).isoformat()


def excel_lock_owner(path):
    """Quem esta com a planilha aberta, lendo o arquivo '~$nome' que o Excel cria ao lado.

    Devolve None se ninguem a abriu, '' se o arquivo existe mas nao deu para ler o nome.
    """
    path = Path(path)
    for name in (f'~${path.name}', f'~${path.name[2:]}'):
        lock = path.with_name(name)
        try:
            if not lock.is_file():
                continue
            raw = lock.read_bytes()[:65]
        except OSError:
            return ''
        if raw and 0 < raw[0] <= len(raw) - 1:
            return raw[1:1 + raw[0]].decode('cp1252', errors='replace').strip()
        return ''
    return None


def link_state(path):
    """Classifica o arquivo vinculado: ok, in_use, online_only, missing, not_a_file ou unavailable."""
    path = Path(path)
    try:
        info = path.stat()
    except FileNotFoundError:
        return {'state': 'missing'}
    except OSError:
        return {'state': 'unavailable'}
    if not path.is_file():
        return {'state': 'not_a_file'}
    result = {'size': info.st_size, 'modified': _iso(info.st_mtime),
              'readOnly': not os.access(path, os.W_OK)}
    if getattr(info, 'st_file_attributes', 0) & _CLOUD_ONLY:
        # Nao toca no conteudo: abrir baixaria o arquivo e pode demorar ou falhar.
        return {**result, 'state': 'online_only'}
    owner = excel_lock_owner(path)
    if owner is not None:
        return {**result, 'state': 'in_use', 'usedBy': owner}
    return {**result, 'state': 'ok'}


def _request_number(value):
    text = str(value or '').strip()
    return text if re.fullmatch(r'[0-9]{4,10}', text) else None


def _has_number(text, number):
    return bool(re.search(rf'(?<![0-9]){number}(?![0-9])', text))


def discover_workbooks(folder, request_number=None, max_depth=MAX_DEPTH, limit=50):
    """Lista planilhas dentro da pasta do projeto, as mais provaveis primeiro.

    Devolve apenas caminhos relativos a pasta. Ignora ~$ (travas do Excel), itens ocultos,
    a pasta de backups e atalhos/juncoes. A pontuacao favorece o numero da solicitacao no
    nome do arquivo (ou da pasta) e arquivos mais proximos da raiz.
    """
    root = Path(folder)
    number = _request_number(request_number)
    found = []

    def walk(directory, depth):
        try:
            entries = sorted(os.scandir(directory), key=lambda e: e.name.casefold())
        except OSError:
            return
        for entry in entries:
            name = entry.name
            if name.startswith(('.', '~$')):
                continue
            try:
                if entry.is_symlink():
                    continue
                if entry.is_dir(follow_symlinks=False):
                    if depth < max_depth and not getattr(entry.stat(follow_symlinks=False), 'st_file_attributes', 0) & _REPARSE:
                        walk(entry.path, depth + 1)
                    continue
                if not entry.is_file(follow_symlinks=False) or Path(name).suffix.lower() not in WORKBOOK_EXTENSIONS:
                    continue
                info = entry.stat(follow_symlinks=False)
            except OSError:
                continue
            relative = Path(entry.path).relative_to(root)
            score = (3 if Path(name).suffix.lower() == '.xlsm' else 2) - depth
            match = None
            if number and _has_number(name, number):
                score += 10
                match = 'request'
            elif number and any(_has_number(part, number) for part in relative.parts[:-1]):
                score += 4
                match = 'folder'
            found.append({'name': relative.as_posix(), 'size': info.st_size,
                          'modified': _iso(info.st_mtime), 'score': score, 'match': match,
                          '_mtime': info.st_mtime})

    walk(root, 0)
    found.sort(key=lambda item: (-item['score'], -item['_mtime'], item['name'].casefold()))
    for item in found:
        del item['_mtime']
    return {'candidates': found[:limit], 'truncated': len(found) > limit}
