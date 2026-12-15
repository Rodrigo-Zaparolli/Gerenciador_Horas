import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/admin_experience.dart';
import '../services/experience_store.dart';

class ExperienceNotifications extends StatefulWidget {
  const ExperienceNotifications({super.key});
  @override
  State<ExperienceNotifications> createState() =>
      _ExperienceNotificationsState();
}

class _ExperienceNotificationsState extends State<ExperienceNotifications> {
  final _store = ExperienceStore();
  late final String _uid;
  final _items = <ExperienceNotification>[];
  DocumentSnapshot<Map<String, dynamic>>? _next;
  bool _busy = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _uid = _store.identity();
    _load();
  }

  Future<void> _load() async {
    if (_busy || _store.currentUid() != _uid) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final page = await _store.notifications(after: _next);
      if (!mounted || _store.currentUid() != _uid) return;
      setState(() {
        _items.addAll(page.items);
        _next = page.next;
      });
    } catch (_) {
      if (mounted)
        setState(() => _error = 'Não foi possível carregar as notificações.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _read(ExperienceNotification item) async {
    if (_busy || item.read || _store.currentUid() != _uid) return;
    setState(() => _busy = true);
    try {
      await _store.acknowledge(item.id);
      if (!mounted || _store.currentUid() != _uid) return;
      setState(() {
        final i = _items.indexOf(item);
        _items[i] = ExperienceNotification(
            id: item.id,
            kind: item.kind,
            referenceId: item.referenceId,
            title: item.title,
            read: true,
            createdAt: item.createdAt);
      });
    } catch (_) {
      if (mounted) setState(() => _error = 'Leitura não confirmada.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
          title: const Text('Notificações'),
          content: SizedBox(
              width: 500,
              height: 350,
              child: _store.currentUid() != _uid
                  ? const Text('A conta mudou. Reabra a tela.')
                  : ListView(children: [
                      if (_busy) const LinearProgressIndicator(),
                      if (_error != null) Text(_error!),
                      if (!_busy && _items.isEmpty && _error == null)
                        const Text('Nenhuma notificação.'),
                      for (final item in _items)
                        ListTile(
                            leading: Icon(item.read
                                ? Icons.mark_email_read_outlined
                                : Icons.mark_email_unread_outlined),
                            title: Text(item.title),
                            subtitle: Text(
                                item.createdAt?.toLocal().toString() ??
                                    'Data não registrada'),
                            onTap: _busy ? null : () => _read(item)),
                      if (_next != null)
                        TextButton(
                            onPressed: _busy ? null : _load,
                            child: const Text('Carregar mais')),
                    ])),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Fechar'))
          ]);
}
