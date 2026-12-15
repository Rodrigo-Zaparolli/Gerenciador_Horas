"""Cloud-only user administration. Firebase Admin credentials never reach Flutter."""
from datetime import datetime, timezone
import uuid
from flask import jsonify, request
from cloud_run.account_policy import OWNER_UID, administrator, policy_for, validate_policy


def _iso(value):
    if value is None:
        return None
    if isinstance(value, (float, int)):
        value = datetime.fromtimestamp(value / 1000, timezone.utc)
    return value.isoformat()


def register(app, authenticated_user, local_mode):
    def identity(admin=False):
        if local_mode:
            return None, None, (jsonify(message='Administracao exige o backend seguro na nuvem.'), 503)
        actor, error = authenticated_user()
        if error is not None:
            return None, None, error
        from firebase_admin import firestore
        db = firestore.client()
        config = db.collection('admin_access').document(actor['sub']).get().to_dict()
        if admin and not administrator(actor['sub'], config):
            return None, None, (jsonify(message='Acesso exclusivo de administradores.'), 403)
        return actor, db, None

    @app.get('/api/admin/users')
    def admin_users():
        actor, db, error = identity(admin=True)
        if error is not None:
            return error
        from firebase_admin import auth
        token = request.args.get('cursor') or None
        if token and len(token) > 4096:
            return jsonify(message='Pagina invalida.'), 400
        page = auth.list_users(page_token=token, max_results=100)
        refs = [ref for user in page.users for ref in
                (db.collection('admin_access').document(user.uid),
                 db.collection('usage_profiles').document(user.uid))]
        records = {snap.reference.path: snap.to_dict() or {} for snap in db.get_all(refs)} if refs else {}
        result = []
        for user in page.users:
            policy = policy_for(user.uid, records.get('admin_access/' + user.uid))
            usage = records.get('usage_profiles/' + user.uid, {})
            result.append({'uid': user.uid, 'name': user.display_name or '', 'email': user.email or '',
                'createdAt': _iso(user.user_metadata.creation_timestamp),
                'lastLoginAt': _iso(user.user_metadata.last_sign_in_timestamp),
                'lastActivityAt': _iso(usage.get('lastAt')), 'lastModule': usage.get('module'),
                'authDisabled': bool(user.disabled), 'policy': policy})
        return jsonify(users=result, cursor=page.next_page_token,
                       observedAt=datetime.now(timezone.utc).isoformat())

    @app.post('/api/admin/users/<uid>/access')
    def admin_access(uid):
        actor, db, error = identity(admin=True)
        if error is not None:
            return error
        if '/' in uid or len(uid) > 128 or not uid:
            return jsonify(message='Usuario invalido.'), 400
        if uid in {OWNER_UID, actor['sub']}:
            return jsonify(message='O administrador nao pode restringir a propria conta nem o responsavel inicial.'), 409
        try:
            value = validate_policy(request.get_json(silent=True))
        except ValueError as exc:
            return jsonify(message=str(exc)), 400
        from firebase_admin import auth, firestore
        try:
            auth.get_user(uid)
        except auth.UserNotFoundError:
            return jsonify(message='Usuario nao encontrado.'), 404
        reference = db.collection('admin_access').document(uid)
        audit = db.collection('admin_audit').document(uuid.uuid4().hex)

        @firestore.transactional
        def save(transaction):
            current = policy_for(uid, reference.get(transaction=transaction).to_dict())
            if current['revision'] != value['revision']:
                return None
            saved = {**value, 'revision': value['revision'] + 1,
                     'updatedAt': firestore.SERVER_TIMESTAMP, 'updatedBy': actor['sub']}
            transaction.set(reference, saved)
            transaction.set(audit, {'actor': actor['sub'], 'target': uid,
                'before': current, 'after': {**value, 'revision': saved['revision']},
                'at': firestore.SERVER_TIMESTAMP, 'operation': 'access_updated'})
            return policy_for(uid, saved)

        saved = save(db.transaction())
        if saved is None:
            return jsonify(message='As permissoes mudaram. Recarregue antes de salvar.'), 409
        # Firestore and integration policy enforce enabled=false. We do not
        # delete accounts, alter passwords or silently revoke Firebase sessions.
        return jsonify(policy=saved)

    @app.post('/api/admin/users/<uid>/delete')
    def admin_delete(uid):
        actor, db, error = identity(admin=True)
        if error is not None:
            return error
        value = request.get_json(silent=True) or {}
        if not isinstance(value, dict) or value.get('confirmed') is not True:
            return jsonify(message='Confirme a exclusao do usuario.'), 400
        from firebase_admin import auth, firestore
        from cloud_run.admin_user_deletion import delete_user_account
        try:
            result = delete_user_account(db, auth, firestore.SERVER_TIMESTAMP,
                actor['sub'], uid, value.get('confirmation'))
        except PermissionError as exc:
            return jsonify(message=str(exc)), 403
        except ValueError as exc:
            return jsonify(message=str(exc)), 400
        except Exception:
            app.logger.exception('Administrative account deletion failed')
            return jsonify(message='Exclusao nao confirmada. Recarregue a lista antes de tentar novamente.'), 503
        return jsonify(result)

    @app.get('/api/admin/users/<uid>/activity')
    def admin_activity(uid):
        actor, db, error = identity(admin=True)
        if error is not None:
            return error
        if '/' in uid or len(uid) > 128 or not uid:
            return jsonify(message='Usuario invalido.'), 400
        try:
            start = datetime.fromisoformat(request.args['from'].replace('Z', '+00:00'))
            end = datetime.fromisoformat(request.args['to'].replace('Z', '+00:00'))
            if start.tzinfo is None or end.tzinfo is None or end < start or (end - start).days > 366:
                raise ValueError()
        except (KeyError, ValueError, TypeError):
            return jsonify(message='Selecione um periodo valido de ate 366 dias.'), 400
        from google.cloud.firestore_v1.base_query import FieldFilter
        from firebase_admin import firestore
        events = db.collection('usage_profiles').document(uid).collection('events')
        query = events.where(filter=FieldFilter('at', '>=', start)).where(
            filter=FieldFilter('at', '<=', end)).order_by('at', direction=firestore.Query.DESCENDING)
        cursor = request.args.get('cursor')
        if cursor:
            if '/' in cursor or len(cursor) > 128:
                return jsonify(message='Pagina invalida.'), 400
            snap = events.document(cursor).get()
            stamp = (snap.to_dict() or {}).get('at')
            if not stamp or not start <= stamp <= end:
                return jsonify(message='Pagina expirada. Recarregue o historico.'), 400
            query = query.start_after(snap)
        docs = list(query.limit(101).stream())
        items = [{**doc.to_dict(), 'id': doc.id, 'at': _iso(doc.to_dict().get('at'))} for doc in docs[:100]]
        return jsonify(events=items, cursor=docs[99].id if len(docs) > 100 else None)
