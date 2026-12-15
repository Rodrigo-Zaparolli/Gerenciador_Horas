// ignore_for_file: depend_on_referenced_packages
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'account_access_controller.dart';
import 'account_policy.dart';
import 'admin_service.dart';
import 'admin_user_dialog.dart';
import 'ratings/admin_ratings_screen.dart';
import 'services/admin_csv.dart';

class AdminUsersPanel extends StatefulWidget {
  const AdminUsersPanel({super.key, this.service, this.embedded = false});
  final bool embedded;
  final AdminService? service;
  @override
  State<AdminUsersPanel> createState() => _AdminUsersPanelState();
}

class _AdminUsersPanelState extends State<AdminUsersPanel> {
  late final AdminService _service;
  final _search = TextEditingController();
  final List<Map<String, dynamic>> _users = [];
  bool _loading = false;
  String? _error, _cursor;
  String _filter = 'all', _role = 'all';
  String _sort = 'name';
  int _page = 0;
  @override
  void initState() {
    super.initState();
    _service = widget.service ?? AdminService();
    _load();
  }

  @override
  void dispose() {
    _service.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load({bool more = false}) async {
    if (_loading || !AccountAccessController.instance.administrator) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _service.users(cursor: more ? _cursor : null);
      if (!mounted || !AccountAccessController.instance.administrator) return;
      setState(() {
        if (!more) _users.clear();
        for (final item in result['users'] as List) {
          final user = Map<String, dynamic>.from(item as Map);
          if (!_users.any((u) => u['uid'] == user['uid'])) _users.add(user);
        }
        _cursor = result['cursor'] as String?;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  DateTime? _last(Map<String, dynamic> user) =>
      DateTime.tryParse(user['lastActivityAt']?.toString() ?? '')?.toLocal();
  AccountPolicy _policy(Map<String, dynamic> user) =>
      AccountPolicy.fromMap(Map<String, dynamic>.from(user['policy'] as Map),
          uid: user['uid'] as String);
  List<Map<String, dynamic>> get _filtered => _users.where((u) {
        final q = _search.text.toLowerCase();
        final policy = _policy(u);
        final last = _last(u);
        final recent = last != null &&
            DateTime.now().difference(last).inSeconds >= 0 &&
            DateTime.now().difference(last) <= const Duration(minutes: 5);
        return '${u['name']} ${u['email']}'.toLowerCase().contains(q) &&
            (_role == 'all' || policy.role == _role) &&
            (_filter == 'all' ||
                _filter == 'enabled' &&
                    policy.enabled &&
                    u['authDisabled'] != true ||
                _filter == 'disabled' &&
                    (!policy.enabled || u['authDisabled'] == true) ||
                _filter == 'recent' && recent ||
                _filter == 'never' && last == null);
      }).toList();

  Future<void> _profile(Map<String, dynamic> user) async {
    await showDialog<void>(
        context: context,
        builder: (_) => AdminUserDialog(
            user: user,
            service: _service,
            onPolicySaved: (policy) {
              if (mounted) setState(() => user['policy'] = policy.toMap());
            }));
  }

  Widget _stat(String label, int number, IconData icon) => Container(
      width: 225,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainer,
          border: Border.all(color: Theme.of(context).dividerColor),
          borderRadius: BorderRadius.circular(12)),
      child: Row(children: [
        Icon(icon, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 13),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontSize: 11)),
          Text('$number',
              style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold))
        ]))
      ]));

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: AccountAccessController.instance,
      builder: (context, _) {
        if (!AccountAccessController.instance.administrator) {
          return Scaffold(
              appBar: AppBar(title: const Text('Administração')),
              body: const Center(
                  child: Text('Acesso exclusivo de administradores.')));
        }
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        final filtered = _filtered;
        filtered.sort((a, b) => '${a[_sort] ?? ''}'
            .toLowerCase()
            .compareTo('${b[_sort] ?? ''}'.toLowerCase()));
        final maxPage = filtered.isEmpty ? 0 : (filtered.length - 1) ~/ 10;
        if (_page > maxPage) _page = maxPage;
        final visible = filtered.skip(_page * 10).take(10).toList();
        return Scaffold(
            appBar: widget.embedded
                ? null
                : AppBar(title: const Text('Administração'), actions: [
                    TextButton.icon(
                        onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                                builder: (_) => const AdminRatingsScreen())),
                        icon: const Icon(Icons.star_outline),
                        label: const Text('Avaliações')),
                    IconButton(
                        onPressed: _loading ? null : _load,
                        tooltip: 'Atualizar usuários',
                        icon: const Icon(Icons.refresh))
                  ]),
            body: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Usuários e utilização',
                          style: TextStyle(
                              fontSize: 23, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 5),
                      const Text(
                          'Atividade recente não confirma presença online. O histórico começa nesta implantação.',
                          style: TextStyle(fontSize: 12)),
                      const SizedBox(height: 15),
                      if (!widget.embedded)
                        Wrap(spacing: 10, runSpacing: 10, children: [
                          _stat(
                              _cursor == null
                                  ? 'Usuários cadastrados'
                                  : 'Usuários carregados',
                              _users.length,
                              Icons.people_outline),
                          _stat(
                              'Ativos hoje',
                              _users
                                  .where(
                                      (u) => _last(u)?.isBefore(today) == false)
                                  .length,
                              Icons.today),
                          _stat(
                              'Ativos nos últimos 7 dias',
                              _users
                                  .where((u) =>
                                      _last(u)?.isAfter(today
                                          .subtract(const Duration(days: 6))) ==
                                      true)
                                  .length,
                              Icons.date_range),
                          _stat(
                              'Ativos recentemente',
                              _users.where((u) {
                                final last = _last(u);
                                return last != null &&
                                    !last.isAfter(now) &&
                                    now.difference(last) <=
                                        const Duration(minutes: 5);
                              }).length,
                              Icons.schedule),
                        ]),
                      const SizedBox(height: 16),
                      Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            DropdownButton<String>(
                                value: _sort,
                                items: const [
                                  DropdownMenuItem(
                                      value: 'name',
                                      child: Text('Ordenar: nome')),
                                  DropdownMenuItem(
                                      value: 'email',
                                      child: Text('Ordenar: e-mail')),
                                  DropdownMenuItem(
                                      value: 'lastActivityAt',
                                      child: Text('Ordenar: atividade'))
                                ],
                                onChanged: (v) => setState(() {
                                      _sort = v!;
                                      _page = 0;
                                    })),
                            IconButton(
                                tooltip: 'Exportar usuários filtrados',
                                icon: const Icon(Icons.download_outlined),
                                onPressed: filtered.isEmpty
                                    ? null
                                    : () => exportAdminCsv('usuarios.csv', [
                                          [
                                            'Nome',
                                            'E-mail',
                                            'Perfil',
                                            'Acesso',
                                            'Última atividade'
                                          ],
                                          for (final u in filtered)
                                            [
                                              u['name'],
                                              u['email'],
                                              _policy(u).role,
                                              _policy(u).enabled
                                                  ? 'Ativo'
                                                  : 'Desativado',
                                              u['lastActivityAt']
                                            ]
                                        ])),
                            SizedBox(
                                width: 300,
                                child: TextField(
                                    controller: _search,
                                    onChanged: (_) => setState(() {}),
                                    decoration: const InputDecoration(
                                        labelText: 'Nome ou e-mail',
                                        prefixIcon: Icon(Icons.search),
                                        isDense: true))),
                            DropdownButton<String>(
                                value: _filter,
                                onChanged: (v) => setState(() => _filter = v!),
                                items: const [
                                  DropdownMenuItem(
                                      value: 'all',
                                      child: Text('Todos os acessos')),
                                  DropdownMenuItem(
                                      value: 'enabled',
                                      child: Text('Acesso ativo')),
                                  DropdownMenuItem(
                                      value: 'disabled',
                                      child: Text('Desativados')),
                                  DropdownMenuItem(
                                      value: 'recent',
                                      child: Text('Ativos recentemente')),
                                  DropdownMenuItem(
                                      value: 'never',
                                      child: Text('Sem atividade registrada'))
                                ]),
                            DropdownButton<String>(
                                value: _role,
                                onChanged: (v) => setState(() => _role = v!),
                                items: [
                                  const DropdownMenuItem(
                                      value: 'all',
                                      child: Text('Todos os perfis')),
                                  for (final role in [
                                    'Administrador',
                                    'Gestor',
                                    'Consultor'
                                  ])
                                    DropdownMenuItem(
                                        value: role, child: Text(role))
                                ]),
                          ]),
                      if (_error != null)
                        Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Text(_error!,
                                style: TextStyle(
                                    color:
                                        Theme.of(context).colorScheme.error))),
                      if (_loading) const LinearProgressIndicator(),
                      const SizedBox(height: 10),
                      Expanded(
                        child: filtered.isEmpty
                            ? Center(
                                child: Text(_loading
                                    ? 'Carregando usuários…'
                                    : _error == null
                                        ? 'Nenhum usuário encontrado.'
                                        : 'Não foi possível carregar os usuários.'))
                            : LayoutBuilder(
                                builder: (context, box) =>
                                    SingleChildScrollView(
                                        child: SingleChildScrollView(
                                            scrollDirection: Axis.horizontal,
                                            child: ConstrainedBox(
                                                constraints: BoxConstraints(
                                                    minWidth: box.maxWidth),
                                                child: DataTable(
                                                    columns: const [
                                                      DataColumn(
                                                          label:
                                                              Text('Usuário')),
                                                      DataColumn(
                                                          label:
                                                              Text('Perfil')),
                                                      DataColumn(
                                                          label:
                                                              Text('Acesso')),
                                                      DataColumn(
                                                          label: Text(
                                                              'Última atividade')),
                                                      DataColumn(
                                                          label:
                                                              Text('Cadastro')),
                                                      DataColumn(
                                                          label: Text(''))
                                                    ],
                                                    rows: visible
                                                        .map(
                                                            (u) => DataRow(
                                                                    cells: [
                                                                      DataCell(Column(
                                                                          mainAxisAlignment: MainAxisAlignment
                                                                              .center,
                                                                          crossAxisAlignment:
                                                                              CrossAxisAlignment.start,
                                                                          children: [
                                                                            Text(u['name']?.toString().isNotEmpty == true
                                                                                ? u['name'] as String
                                                                                : 'Sem nome'),
                                                                            Text(u['email'] as String,
                                                                                style: const TextStyle(fontSize: 11))
                                                                          ])),
                                                                      DataCell(Text(
                                                                          _policy(u)
                                                                              .role)),
                                                                      DataCell(Text(u['authDisabled'] == true ||
                                                                              !_policy(u).enabled
                                                                          ? 'Desativado'
                                                                          : 'Ativo')),
                                                                      DataCell(Text(_last(u) ==
                                                                              null
                                                                          ? 'Não registrada'
                                                                          : DateFormat('dd/MM/yyyy HH:mm')
                                                                              .format(_last(u)!))),
                                                                      DataCell(Text(
                                                                          _date(
                                                                              u['createdAt']))),
                                                                      DataCell(Row(
                                                                          mainAxisSize:
                                                                              MainAxisSize.min,
                                                                          children: [
                                                                            TextButton.icon(
                                                                                onPressed: () => _profile(u),
                                                                                icon: const Icon(Icons.person_outline, size: 17),
                                                                                label: const Text('Perfil')),
                                                                          ])),
                                                                    ]))
                                                        .toList()))))),
                      ),
                      const SizedBox(height: 8),
                      Row(children: [
                        IconButton(
                            tooltip: 'Página anterior',
                            onPressed: _page == 0
                                ? null
                                : () => setState(() => _page--),
                            icon: const Icon(Icons.chevron_left)),
                        Text('${_page + 1} / ${maxPage + 1}'),
                        IconButton(
                            tooltip: 'Próxima página',
                            onPressed: _page >= maxPage
                                ? null
                                : () => setState(() => _page++),
                            icon: const Icon(Icons.chevron_right)),
                        Expanded(
                            child: Text(
                                '${filtered.length} de ${_users.length} usuários carregados${_cursor != null ? ' · indicadores parciais até carregar as próximas páginas' : ''}',
                                style: const TextStyle(fontSize: 11))),
                        if (_cursor != null)
                          TextButton(
                              onPressed:
                                  _loading ? null : () => _load(more: true),
                              child: const Text('Carregar mais'))
                      ]),
                    ])));
      });
  String _date(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    return date == null ? '—' : DateFormat('dd/MM/yyyy').format(date.toLocal());
  }
}
