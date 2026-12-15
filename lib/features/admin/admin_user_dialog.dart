import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'account_policy.dart';
import 'admin_service.dart';
import 'admin_activity_panel.dart';
import 'ratings/admin_ratings_screen.dart';
import 'ratings/rating_repository.dart';
import 'account_access_controller.dart';

class AdminUserDialog extends StatefulWidget {
  const AdminUserDialog(
      {super.key,
      required this.user,
      required this.service,
      required this.onPolicySaved});
  final Map<String, dynamic> user;
  final AdminService service;
  final ValueChanged<AccountPolicy> onPolicySaved;
  @override
  State<AdminUserDialog> createState() => _AdminUserDialogState();
}

class _AdminUserDialogState extends State<AdminUserDialog> {
  late AccountPolicy _policy;
  late Map<String, String> _modules;
  late bool _enabled, _beta, _delete;
  late String _role;
  bool _saving = false, _dirty = false;
  String? _error;
  String get _uid => widget.user['uid'] as String;
  bool get _protected =>
      _uid == adminOwnerUid || _uid == FirebaseAuth.instance.currentUser?.uid;
  @override
  void initState() {
    super.initState();
    _assign(AccountPolicy.fromMap(
        Map<String, dynamic>.from(widget.user['policy'] as Map),
        uid: _uid));
  }

  void _assign(AccountPolicy policy) {
    _policy = policy;
    _modules = Map.of(policy.modules);
    _enabled = policy.enabled;
    _beta = policy.beta;
    _delete = policy.allowDelete;
    _role = policy.role;
    _dirty = false;
  }

  void _change(VoidCallback change) => setState(() {
        change();
        _dirty = true;
      });

  Future<void> _save() async {
    if (_saving || _protected) return;
    final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
                title: const Text('Aplicar permissões?'),
                content: Text(
                    'As alterações valerão para ${widget.user['name'] ?? widget.user['email']}. '
                    'As regras do banco e as próximas operações da integração usarão essas permissões.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancelar')),
                  FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Aplicar'))
                ]));
    if (confirm != true || !mounted) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final next = AccountPolicy(
          enabled: _enabled,
          role: _role,
          beta: _beta,
          allowDelete: _delete,
          modules: _modules,
          revision: _policy.revision);
      final response = await widget.service.save(_uid, next.toMap());
      final saved = AccountPolicy.fromMap(
          Map<String, dynamic>.from(response['policy'] as Map),
          uid: _uid);
      if (!mounted) return;
      setState(() => _assign(saved));
      widget.onPolicySaved(saved);
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Permissões salvas no servidor.')));
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _close() async {
    if (_saving) return;
    if (_dirty) {
      final discard = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
                  title: const Text('Descartar alterações?'),
                  content: const Text('As permissões ainda não foram salvas.'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Continuar editando')),
                    FilledButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Descartar'))
                  ]));
      if (discard != true || !mounted) return;
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => PopScope(
      canPop: !_dirty && !_saving,
      child: Dialog(
          alignment: Alignment.centerRight,
          insetPadding: EdgeInsets.zero,
          child: SizedBox(
              width: 640,
              height: MediaQuery.sizeOf(context).height,
              child: DefaultTabController(
                  length: 3,
                  child: Column(children: [
                    Padding(
                        padding: const EdgeInsets.fromLTRB(22, 12, 8, 8),
                        child: Row(children: [
                          const Expanded(
                              child: Text('Perfil do usuário',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold))),
                          if (AccountAccessController.instance.administrator)
                            IconButton(
                                tooltip: 'Avaliação do usuário',
                                onPressed: () => showDialog<void>(
                                    context: context,
                                    builder: (_) => RatingHistoryDialog(
                                        repository: RatingRepository(),
                                        uid: _uid,
                                        name: widget.user['name']?.toString() ??
                                            _uid)),
                                icon: const Icon(Icons.star_outline)),
                          IconButton(
                              onPressed: _saving ? null : _close,
                              tooltip: 'Fechar',
                              icon: const Icon(Icons.close))
                        ])),
                    const Divider(height: 1),
                    Padding(
                        padding: const EdgeInsets.all(20),
                        child: Row(children: [
                          const CircleAvatar(child: Icon(Icons.person_outline)),
                          const SizedBox(width: 12),
                          Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                Text(
                                    widget.user['name']
                                                ?.toString()
                                                .isNotEmpty ==
                                            true
                                        ? widget.user['name'] as String
                                        : 'Sem nome',
                                    style: const TextStyle(
                                        fontSize: 19,
                                        fontWeight: FontWeight.bold)),
                                Text(widget.user['email'] as String,
                                    style: const TextStyle(fontSize: 12))
                              ])),
                          Chip(
                              label: Text(_role,
                                  style: const TextStyle(fontSize: 10)))
                        ])),
                    const TabBar(tabs: [
                      Tab(text: 'Visão geral'),
                      Tab(text: 'Acessos e recursos'),
                      Tab(text: 'Atividade')
                    ]),
                    Expanded(
                        child: TabBarView(children: [
                      ListView(padding: const EdgeInsets.all(20), children: [
                        ListTile(
                            title: const Text('Acesso ao Gerenciador'),
                            subtitle:
                                Text(_policy.enabled ? 'Ativo' : 'Desativado')),
                        ListTile(
                            title: const Text('Última atividade'),
                            subtitle: Text(
                                widget.user['lastActivityAt']?.toString() ??
                                    'Ainda não registrada')),
                        ListTile(
                            title: const Text('Último login no Firebase'),
                            subtitle: Text(
                                widget.user['lastLoginAt']?.toString() ??
                                    'Não registrado')),
                        if (widget.user['authDisabled'] == true)
                          const ListTile(
                              leading: Icon(Icons.warning_amber),
                              title: Text(
                                  'Esta conta também está desativada no Firebase Authentication.')),
                        const Padding(
                            padding: EdgeInsets.all(16),
                            child: Text(
                                'Atividade recente não comprova presença online ou horas trabalhadas. '
                                'O histórico detalhado existe somente a partir desta implementação.')),
                      ]),
                      ListView(padding: const EdgeInsets.all(20), children: [
                        if (_protected)
                          const Padding(
                              padding: EdgeInsets.only(bottom: 14),
                              child: Text(
                                  'Sua própria conta e o administrador inicial estão protegidos contra restrição por este painel.')),
                        SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Permitir acesso ao Gerenciador'),
                            value: _enabled,
                            onChanged: _protected || _saving
                                ? null
                                : (v) => _change(() => _enabled = v)),
                        DropdownButtonFormField<String>(
                            initialValue: _role,
                            decoration:
                                const InputDecoration(labelText: 'Perfil'),
                            items: [
                              for (final role in [
                                'Administrador',
                                'Gestor',
                                'Consultor'
                              ])
                                DropdownMenuItem(value: role, child: Text(role))
                            ],
                            onChanged: _protected || _saving
                                ? null
                                : (v) => _change(() => _role = v!)),
                        const SizedBox(height: 12),
                        for (final entry in adminModuleLabels.entries)
                          Padding(
                              padding: const EdgeInsets.symmetric(vertical: 5),
                              child: Row(children: [
                                Expanded(
                                    child: Text(entry.value,
                                        style: const TextStyle(fontSize: 12))),
                                const SizedBox(width: 12),
                                SizedBox(
                                    width: 170,
                                    child: DropdownButtonFormField<String>(
                                        initialValue: _modules[entry.key],
                                        key: ValueKey(
                                            '${entry.key}/${_modules[entry.key]}/${_policy.revision}'),
                                        isExpanded: true,
                                        items: [
                                          const DropdownMenuItem(
                                              value: 'none',
                                              child: Text('Sem acesso')),
                                          DropdownMenuItem(
                                              value: 'view',
                                              child: Text(entry.key == 'edesk'
                                                  ? 'Somente consultas'
                                                  : 'Somente leitura')),
                                          DropdownMenuItem(
                                              value: 'edit',
                                              child: Text(entry.key == 'edesk'
                                                  ? 'Permitir envios'
                                                  : 'Usar e editar'))
                                        ],
                                        onChanged: _protected ||
                                                _saving ||
                                                !_enabled ||
                                                _role == 'Administrador'
                                            ? null
                                            : (v) => _change(() =>
                                                _modules[entry.key] = v!))),
                              ])),
                        SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Permitir exclusões'),
                            value: _delete,
                            onChanged: _protected || _saving || !_enabled
                                ? null
                                : (v) => _change(() => _delete = v)),
                        SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Liberar assistente BETA'),
                            value: _beta,
                            onChanged: _protected || _saving || !_enabled
                                ? null
                                : (v) => _change(() => _beta = v)),
                        const Text(
                            'Editar horas, comentários, planilhas ou finalizados também exige edição dos projetos vinculados no modelo de dados atual. '
                            'Gestor não recebe acesso aos dados de outros consultores. O painel administrativo permanece exclusivo da conta de Rodrigo.',
                            style: TextStyle(fontSize: 11)),
                        if (_error != null)
                          Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Text(_error!,
                                  style: TextStyle(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .error))),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                            onPressed: _dirty && !_saving && !_protected
                                ? _save
                                : null,
                            icon: const Icon(Icons.save_outlined),
                            label: Text(
                                _saving ? 'Salvando…' : 'Salvar permissões')),
                      ]),
                      AdminActivityPanel(uid: _uid, service: widget.service),
                    ])),
                    const Divider(height: 1),
                    Padding(
                        padding: const EdgeInsets.all(10),
                        child: TextButton(
                            onPressed: _saving ? null : _close,
                            child: const Text('Fechar'))),
                  ])))));
}
