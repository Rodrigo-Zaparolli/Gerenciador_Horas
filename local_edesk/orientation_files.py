"""Account-scoped PDFs in a user-selected, OneDrive-synced SharePoint folder.

The SharePoint URL is descriptive, never a network credential or authorization.
Native selection authorizes a local mapping on each PC; cloud metadata carries
only a stable destination ID and relative file identity, never a Windows path.
"""
import base64
import hashlib
import os
from pathlib import Path
import re
import threading
from urllib.parse import parse_qs, quote, unquote, urlencode, urlsplit, urlunsplit
import uuid

MAX_PDF_BYTES = 10 * 1024 * 1024
ACTIONS = frozenset({'orientation-folder', 'orientation-status', 'orientation-upload', 'orientation-read', 'orientation-delete'})
LOCK = threading.Lock()


class OrientationFilesError(ValueError):
    def __init__(self, message, code='orientation_file'):
        super().__init__(message)
        self.code = code


def sharepoint_url(value):
    try:
        parsed = urlsplit(value)
        if (parsed.scheme != 'https' or not parsed.hostname or not parsed.hostname.endswith('.sharepoint.com')
                or parsed.username or parsed.password or parsed.port not in (None, 443) or len(value) > 4096):
            raise ValueError()
        folder = parse_qs(parsed.query).get('id', [None])[0]
        # Remove sharing tokens and view/session parameters from saved metadata.
        return urlunsplit(('https', parsed.hostname, parsed.path, urlencode({'id': folder}) if folder else '', ''))
    except (TypeError, ValueError, AttributeError):
        raise OrientationFilesError('Informe o link HTTPS da sua pasta no SharePoint.') from None


def folder_id(value):
    if not isinstance(value, str) or not re.fullmatch('[0-9a-f]{32}', value):
        raise OrientationFilesError('Configure a pasta de PDFs desta conta.', 'orientation_destination_missing')
    return value


def _table(con):
    con.execute('CREATE TABLE IF NOT EXISTS orientation_folders(uid TEXT, folder_id TEXT, path TEXT, sharepoint_url TEXT, PRIMARY KEY(uid,folder_id))')


def _safe_child(root, *parts, create=False):
    from local_edesk.project_archive import _unsafe_reparse
    root = Path(root).resolve(strict=True)
    current = root
    for part in parts:
        if not isinstance(part, str) or not part or part in {'.', '..'} or '/' in part or '\\' in part:
            raise OrientationFilesError('Referência de PDF inválida.')
        current = current / part
        if current.exists() or current.is_symlink():
            if current.is_symlink() or _unsafe_reparse(current.lstat()):
                raise OrientationFilesError('A pasta contém um atalho ou junção. Selecione a pasta sincronizada original.')
        elif create:
            current.mkdir()
        if not current.resolve().is_relative_to(root):
            raise OrientationFilesError('O arquivo não pertence à pasta autorizada.')
    return current


def _root(local, uid, identifier):
    identifier = folder_id(identifier)
    with local._connection() as con:
        _table(con)
        row = con.execute('SELECT path,sharepoint_url FROM orientation_folders WHERE uid=? AND folder_id=?', (uid, identifier)).fetchone()
    if row is None:
        raise OrientationFilesError('Vincule a pasta sincronizada deste SharePoint neste computador, em Pasta dos PDFs.', 'orientation_destination_missing')
    selected = Path(row[0])
    if not selected.is_dir():
        raise OrientationFilesError('A pasta sincronizada está indisponível. Confira o OneDrive e selecione a pasta novamente.', 'orientation_folder_missing')
    return selected.resolve(), row[1]


def _parts(reference, uid):
    try:
        uri = urlsplit(reference)
        parts = [unquote(part) for part in uri.path.strip('/').split('/')]
        if (uri.scheme != 'sharepoint-pdf' or uri.netloc != 'local' or uri.query or uri.fragment
                or len(parts) != 4 or parts[0] != uid or not re.fullmatch('[0-9a-f]{32}', parts[1])
                or not re.fullmatch('[0-9a-f]{64}', parts[2]) or not re.fullmatch(r'[0-9a-f]{32}\.pdf', parts[3])):
            raise ValueError()
        return parts
    except (TypeError, ValueError):
        raise OrientationFilesError('O PDF não pertence a esta conta ou sua referência é inválida.') from None


def execute(local, uid, body):
    action = body['action']
    data = body.get('documentData') or {}
    if not isinstance(data, dict):
        raise OrientationFilesError('Solicitação de PDF inválida.')
    with LOCK:
        if action == 'orientation-folder':
            url = sharepoint_url(data.get('sharepointUrl'))
            identifier = folder_id(data['folderId']) if data.get('folderId') else uuid.uuid4().hex
            if not local.picker_lock.acquire(blocking=False):
                raise OrientationFilesError('Conclua a seleção de pasta que já está aberta.')
            try:
                selected = local.choose('folder', 'Selecione sua pasta do SharePoint sincronizada pelo OneDrive')
                if not selected:
                    return {'cancelled': True}
                path = local._validate(selected, 'folder')
                with local._connection() as con:
                    _table(con)
                    previous = con.execute('SELECT sharepoint_url FROM orientation_folders WHERE uid=? AND folder_id=?', (uid, identifier)).fetchone()
                    if previous and previous[0] != url:
                        raise OrientationFilesError('Esse destino pertence a outro link. Cadastre uma nova pasta sem alterar os PDFs existentes.')
                    con.execute('INSERT INTO orientation_folders(uid,folder_id,path,sharepoint_url) VALUES(?,?,?,?) '
                                'ON CONFLICT(uid,folder_id) DO UPDATE SET path=excluded.path', (uid, identifier, str(path), url))
                return {'folderId': identifier, 'sharepointUrl': url, 'folderName': path.name, 'configured': True}
            finally:
                local.picker_lock.release()
        if action == 'orientation-status':
            root, url = _root(local, uid, data.get('folderId'))
            return {'configured': True, 'folderName': root.name, 'sharepointUrl': url}
        if action == 'orientation-upload':
            identifier = folder_id(data.get('folderId'))
            root, url = _root(local, uid, identifier)
            name, encoded, document = data.get('name'), data.get('base64'), data.get('documentId')
            if (not isinstance(name, str) or not name.lower().endswith('.pdf') or len(name) > 512
                    or not isinstance(document, str) or not 1 <= len(document) <= 200
                    or not isinstance(encoded, str) or len(encoded) > ((MAX_PDF_BYTES + 2) // 3) * 4):
                raise OrientationFilesError('Escolha um PDF de até 10 MB e uma orientação válida.')
            try:
                content = base64.b64decode(encoded, validate=True)
            except ValueError:
                raise OrientationFilesError('O conteúdo do PDF não pôde ser lido.') from None
            if len(content) > MAX_PDF_BYTES or not content.startswith(b'%PDF-') or data.get('mimeType') != 'application/pdf':
                raise OrientationFilesError('Escolha um PDF válido de até 10 MB.')
            account = hashlib.sha256(uid.encode()).hexdigest()[:24]
            document = hashlib.sha256(document.encode()).hexdigest()
            folder = _safe_child(root, 'Orientacoes', account, identifier, document, create=True)
            filename = uuid.uuid4().hex + '.pdf'
            target = _safe_child(folder, filename)
            temporary = _safe_child(folder, '.upload-' + uuid.uuid4().hex)
            try:
                with temporary.open('xb') as stream:
                    stream.write(content)
                    stream.flush()
                    os.fsync(stream.fileno())
                if temporary.read_bytes() != content:
                    raise OrientationFilesError('Não foi possível conferir o PDF gravado. Tente novamente.')
                os.replace(temporary, target)
            finally:
                if temporary.exists() and temporary.resolve().parent == folder.resolve():
                    temporary.unlink()
            reference = 'sharepoint-pdf://local/' + '/'.join(quote(p, safe='') for p in [uid, identifier, document, filename])
            return {'reference': reference, 'size': len(content), 'name': name, 'sharepointUrl': url,
                    'sha256': hashlib.sha256(content).hexdigest(), 'saved': True, 'sync': 'onedrive'}
        owner, identifier, document, filename = _parts(body.get('reference'), uid)
        root, _ = _root(local, uid, identifier)
        account = hashlib.sha256(owner.encode()).hexdigest()[:24]
        target = _safe_child(root, 'Orientacoes', account, identifier, document, filename)
        if action == 'orientation-delete' and not target.exists():
            return {'deleted': True}
        if not target.is_file():
            raise OrientationFilesError('PDF ainda não disponível nesta pasta. Aguarde a sincronização do OneDrive e confira a pasta deste computador.', 'orientation_sync_pending')
        if target.stat().st_size > MAX_PDF_BYTES:
            raise OrientationFilesError('O PDF ultrapassa o limite de 10 MB.')
        content = target.read_bytes()
        digest = hashlib.sha256(content).hexdigest()
        if not content.startswith(b'%PDF-') or data.get('sha256') and data['sha256'] != digest:
            raise OrientationFilesError('O PDF foi alterado fora do sistema. Confira o original antes de continuar.')
        if action == 'orientation-read':
            return {'base64': base64.b64encode(content).decode('ascii'), 'sha256': digest}
        # Only this account's generated PDF, after the UI's save/undo window.
        if target.resolve().is_relative_to(root) and target.suffix == '.pdf':
            target.unlink()
            return {'deleted': True}
        raise OrientationFilesError('Não foi possível remover esse PDF.')
