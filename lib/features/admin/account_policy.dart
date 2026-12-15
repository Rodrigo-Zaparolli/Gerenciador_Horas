const adminOwnerUid = 'q6VATBOiBVO4aOylefc35S9PrzE2';
// Enable together with the new Firestore rules and the secure admin backend.
const adminAccessEnabled = bool.fromEnvironment('ADMIN_ACCESS_ENABLED');
const adminModuleLabels = <String, String>{
  'projects': 'Projetos e trabalhos',
  'hours': 'Horas e apontamentos',
  'comments': 'Comentários',
  'spreadsheets': 'Planilhas e documentos',
  'emails': 'E-mails',
  'edesk': 'E-Desk',
  'metrics': 'Métricas',
  'orientations': 'Orientações',
  'formats': 'Modelos de trabalho',
  'checklists': 'Checklists',
  'requests': 'Solicitações',
  'completed': 'Projetos finalizados',
};

class AccountPolicy {
  AccountPolicy(
      {this.enabled = true,
      this.role = 'Consultor',
      this.beta = false,
      this.allowDelete = true,
      this.revision = 0,
      Map<String, String>? modules})
      : modules = {
          for (final key in adminModuleLabels.keys) key: modules?[key] ?? 'edit'
        };
  final bool enabled, beta, allowDelete;
  final String role;
  final int revision;
  final Map<String, String> modules;
  bool get administrator => enabled && role == 'Administrador';
  bool allows(String module, {bool write = false}) =>
      enabled &&
      (administrator ||
          (write
              ? modules[module] == 'edit'
              : {'view', 'edit'}.contains(modules[module])));
  factory AccountPolicy.fromMap(Map<String, dynamic> data, {String? uid}) {
    if (uid == adminOwnerUid)
      return AccountPolicy(role: 'Administrador', beta: true);
    final values = data['modules'];
    return AccountPolicy(
        enabled: data['enabled'] != false,
        role: data['role']?.toString() ?? 'Consultor',
        beta: data['beta'] == true,
        allowDelete: data['allowDelete'] != false,
        revision: (data['revision'] as num?)?.toInt() ?? 0,
        modules: values is Map
            ? values.map((k, v) => MapEntry(k.toString(), v.toString()))
            : null);
  }
  Map<String, dynamic> toMap() => {
        'enabled': enabled,
        'role': role,
        'beta': beta,
        'allowDelete': allowDelete,
        'modules': modules,
        'revision': revision
      };
}
