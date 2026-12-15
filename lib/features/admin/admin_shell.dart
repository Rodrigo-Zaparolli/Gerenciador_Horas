import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../data/services/file_download.dart';
import '../../shared/widgets/cabecalho.dart';
import 'account_access_controller.dart';
import 'admin_service.dart';
import 'admin_users_panel.dart';
import 'widgets/admin_overview.dart';
import 'ratings/admin_ratings_screen.dart';
import 'feedback/feedback_panel.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key, this.service});
  final AdminService? service;
  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  int _tab = 0, _days = 7, _refresh = 0;
  final _exportRows = <List<Object?>>[];
  Future<void> _export() async {
    if (!AccountAccessController.instance.administrator || _exportRows.isEmpty)
      return;
    String cell(Object? value) {
      var text = value?.toString() ?? '';
      if (RegExp(r'^\s*[=+@\-\t\r]').hasMatch(text)) text = "'$text";
      return '"${text.replaceAll('"', '""')}"';
    }

    final csv = _exportRows.map((r) => r.map(cell).join(';')).join('\r\n');
    if (kIsWeb) {
      downloadBytes(
          fileName: 'administracao.csv',
          bytes: Uint8List.fromList(utf8.encode('\ufeff$csv')),
          mimeType: 'text/csv;charset=utf-8');
    } else {
      await Clipboard.setData(ClipboardData(text: csv));
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Relatório copiado.')));
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: AccountAccessController.instance,
      builder: (context, _) {
        if (!AccountAccessController.instance.administrator) {
          return const Scaffold(
              body:
                  Center(child: Text('Acesso exclusivo de administradores.')));
        }
        return Scaffold(
            appBar: widget.service != null
                ? AppBar(title: const Text('Administração'))
                : Cabecalho(
                    selectedIndex: -1,
                    onSelectTab: (index) => Navigator.pop(context, index),
                    searchQuery: '',
                    onSearchChanged: (_) {},
                    userName: FirebaseAuth.instance.currentUser?.displayName ??
                        'Administrador'),
            body: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(children: [
                  Row(children: [
                    IconButton(
                        onPressed: () => Navigator.maybePop(context),
                        tooltip: 'Voltar',
                        icon: const Icon(Icons.arrow_back)),
                    const Icon(Icons.admin_panel_settings_outlined, size: 34),
                    const SizedBox(width: 12),
                    const Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text('Administração',
                              style: TextStyle(
                                  fontSize: 26, fontWeight: FontWeight.bold)),
                          Text('Usuários, utilização, avaliações e melhorias',
                              style: TextStyle(fontSize: 12))
                        ])),
                    if (_tab == 0)
                      DropdownButton<int>(
                          value: _days,
                          items: [
                            for (final n in [7, 30, 90])
                              DropdownMenuItem(
                                  value: n, child: Text('Últimos $n dias'))
                          ],
                          onChanged: (n) => setState(() {
                                _exportRows.clear();
                                _days = n!;
                              })),
                    IconButton(
                        tooltip: 'Atualizar painel',
                        onPressed: () => setState(() {
                              _exportRows.clear();
                              _refresh++;
                            }),
                        icon: const Icon(Icons.refresh)),
                    if (_tab == 0)
                      IconButton(
                          tooltip: 'Exportar relatório CSV',
                          onPressed: _exportRows.isEmpty ? null : _export,
                          icon: const Icon(Icons.download_outlined))
                  ]),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SegmentedButton<int>(
                          segments: const [
                            ButtonSegment(
                                value: 0,
                                icon: Icon(Icons.dashboard_outlined),
                                label: Text('Visão geral')),
                            ButtonSegment(
                                value: 1,
                                icon: Icon(Icons.people_outline),
                                label: Text('Usuários e atividades')),
                            ButtonSegment(
                                value: 2,
                                icon: Icon(Icons.star_outline),
                                label: Text('Avaliações')),
                            ButtonSegment(
                                value: 3,
                                icon: Icon(Icons.chat_bubble_outline),
                                label: Text('Feedbacks e melhorias'))
                          ],
                          selected: {
                            _tab
                          },
                          onSelectionChanged: (v) =>
                              setState(() => _tab = v.first))),
                  const SizedBox(height: 14),
                  Expanded(
                      child: switch (_tab) {
                    0 => AdminOverview(
                        key: ValueKey('overview-$_days-$_refresh'),
                        days: _days,
                        service: widget.service,
                        onUsers: () => setState(() => _tab = 1),
                        onFeedback: () => setState(() => _tab = 3),
                        onExport: (rows) {
                          setState(() => _exportRows
                            ..clear()
                            ..addAll(rows));
                        }),
                    1 => AdminUsersPanel(
                        key: ValueKey('users-$_refresh'),
                        service: widget.service,
                        embedded: true),
                    2 => AdminRatingsScreen(
                        key: ValueKey('ratings-$_refresh'), embedded: true),
                    _ => FeedbackPanel(
                        key: ValueKey('feedback-$_refresh'),
                        administrator: true),
                  })
                ])));
      });
}
