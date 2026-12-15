"""Account policy shared by administrative APIs and integration authorization."""
OWNER_UID = 'q6VATBOiBVO4aOylefc35S9PrzE2'
MODULES = ('projects', 'hours', 'comments', 'spreadsheets', 'emails', 'edesk',
           'metrics', 'orientations', 'formats', 'checklists', 'requests', 'completed')
LEVELS = {'none': 0, 'view': 1, 'edit': 2}
ROLES = {'Gestor', 'Consultor'}


def policy_for(uid, data=None):
    data = data if isinstance(data, dict) else {}
    modules = data.get('modules') if isinstance(data.get('modules'), dict) else {}
    owner = uid == OWNER_UID
    return {'enabled': True if owner else data.get('enabled', True) is True,
            'role': 'Administrador' if owner else data.get('role', 'Consultor'),
            'beta': True if owner else data.get('beta', False) is True,
            'allowDelete': True if owner else data.get('allowDelete', True) is True,
            'modules': {name: modules.get(name, 'edit') for name in MODULES},
            'revision': data.get('revision', 0)}


def administrator(uid, data=None):
    policy = policy_for(uid, data)
    return uid == OWNER_UID and policy['enabled']


def permits(uid, data, module, *, write=False):
    policy = policy_for(uid, data)
    if not policy['enabled']:
        return False
    if administrator(uid, data):
        return True
    return LEVELS.get(policy['modules'].get(module), 0) >= (2 if write else 1)


def validate_policy(value):
    if not isinstance(value, dict) or set(value) != {'enabled', 'role', 'beta', 'allowDelete', 'modules', 'revision'}:
        raise ValueError('Informe somente os campos de acesso reconhecidos.')
    if any(type(value[k]) is not bool for k in ('enabled', 'beta', 'allowDelete')):
        raise ValueError('Permissoes de acesso invalidas.')
    if not isinstance(value['role'], str) or value['role'] not in ROLES or type(value['revision']) is not int or value['revision'] < 0:
        raise ValueError('Perfil ou revisao invalida.')
    modules = value['modules']
    if not isinstance(modules, dict) or set(modules) != set(MODULES) or any(not isinstance(v, str) or v not in LEVELS for v in modules.values()):
        raise ValueError('Revise os modulos e niveis de acesso.')
    # These features update linked project metadata in the current schema.
    # Do not promise read-only projects while granting unrestricted root edits.
    if modules['projects'] != 'edit' and any(modules[m] == 'edit' for m in ('hours', 'comments', 'spreadsheets', 'completed')):
        raise ValueError('Editar horas, comentarios, planilhas ou finalizados exige edicao de projetos vinculados.')
    return value
