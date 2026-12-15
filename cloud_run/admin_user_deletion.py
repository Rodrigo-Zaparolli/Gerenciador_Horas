"""Delete a login only after denying access; retain all project data and audit."""
from cloud_run.account_policy import OWNER_UID, policy_for


def delete_user_account(db, auth, timestamp, actor, uid, confirmation):
    if actor != OWNER_UID or uid in {OWNER_UID, actor}:
        raise PermissionError('Conta administrativa protegida.')
    if not isinstance(uid, str) or not uid or '/' in uid or len(uid) > 128:
        raise ValueError('Usuario invalido.')
    access = db.collection('admin_access').document(uid)
    profile = db.collection('usage_profiles').document(uid)
    audit = db.collection('admin_audit').document('user_delete_' + uid)
    previous = audit.get().to_dict() or {}
    try:
        user = auth.get_user(uid)
        email = user.email or uid
    except auth.UserNotFoundError:
        if previous.get('operation') != 'user_deleted' and previous.get('operation') != 'user_deletion_started':
            raise ValueError('Usuario nao encontrado.')
        email = previous['confirmation']
        user = None
    if not isinstance(confirmation, str) or confirmation.strip().casefold() != email.casefold():
        raise ValueError('Digite o e-mail exato do usuario para confirmar.')
    if previous.get('operation') != 'user_deleted':
        current = policy_for(uid, access.get().to_dict())
        batch = db.batch()
        batch.set(access, {**current, 'enabled': False,
            'revision': current['revision'] + 1, 'updatedAt': timestamp,
            'updatedBy': actor, 'auditId': audit.id})
        batch.set(audit, {'actor': actor, 'target': uid, 'at': timestamp,
            'operation': 'user_deletion_started', 'confirmation': email})
        batch.commit()
        if user is not None:
            auth.update_user(uid, disabled=True)
            auth.revoke_refresh_tokens(uid)
            auth.delete_user(uid)
    # A retry after Auth deletion only completes metadata, never deletes another UID.
    batch = db.batch()
    batch.set(profile, {'deleted': True, 'deletedAt': timestamp, 'deletedBy': actor}, merge=True)
    batch.set(audit, {'operation': 'user_deleted', 'finishedAt': timestamp}, merge=True)
    batch.commit()
    return {'deleted': True, 'uid': uid, 'dataPreserved': True}
