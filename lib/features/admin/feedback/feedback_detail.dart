import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../account_access_controller.dart';
import '../models/admin_experience.dart';
import '../services/feedback_service.dart';
import 'feedback_labels.dart';

/// Public replies and private management notes deliberately use separate reads.
class FeedbackDetail extends StatefulWidget {
  const FeedbackDetail(
      {super.key,
      required this.service,
      required this.feedback,
      required this.administrator,
      this.initialStatus});
  final FeedbackService service;
  final SystemFeedback feedback;
  final bool administrator;
  final String? initialStatus;
  @override
  State<FeedbackDetail> createState() => _FeedbackDetailState();
}

class _FeedbackDetailState extends State<FeedbackDetail> {
  late SystemFeedback _feedback;
  late String _status, _priority, _category, _uid;
  final _notes = TextEditingController(),
      _reply = TextEditingController(),
      _version = TextEditingController(),
      _related = TextEditingController();
  List<Map<String, dynamic>> _messages = [], _history = [];
  DocumentSnapshot<Map<String, dynamic>>? _messagesNext, _historyNext;
  bool _loading = true, _saving = false, _uncertain = false, _ready = false;
  String? _error;
  bool get _allowed =>
      widget.service.store.currentUid() == _uid &&
      (!widget.administrator || AccountAccessController.instance.administrator);
  @override
  void initState() {
    super.initState();
    _uid = widget.service.store.identity();
    _feedback = widget.feedback;
    _status = widget.initialStatus ?? _feedback.status;
    _priority = _feedback.priority;
    _category = _feedback.category;
    _version.text = _feedback.implementedVersion;
    _load();
  }

  @override
  void dispose() {
    _notes.dispose();
    _reply.dispose();
    _version.dispose();
    _related.dispose();
    super.dispose();
  }

  Future<void> _load(
      {bool moreMessages = false, bool moreHistory = false}) async {
    try {
      final messages = await widget.service
          .messages(_feedback.id, after: moreMessages ? _messagesNext : null);
      if (!mounted || !_allowed) return;
      setState(() {
        _messages = [
          ...(moreMessages ? _messages : <Map<String, dynamic>>[]),
          ...messages.items
        ];
        _messagesNext = messages.next;
      });
      if (widget.administrator) {
        final history = await widget.service
            .history(_feedback.id, after: moreHistory ? _historyNext : null);
        final notes = await widget.service.management(_feedback.id);
        if (!mounted || !_allowed) return;
        setState(() {
          _history = [
            ...(moreHistory ? _history : <Map<String, dynamic>>[]),
            ...history.items
          ];
          _historyNext = history.next;
          if (!_ready) {
            _notes.text = notes['notes']?.toString() ?? '';
            _related.text = (notes['relatedIds'] as List? ?? []).join(', ');
          }
        });
      }
      _ready = true;
    } catch (_) {
      if (mounted)
        setState(() => _error =
            'Não foi possível carregar os detalhes. Feche e tente novamente.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save({bool reply = false}) async {
    if (_saving ||
        _uncertain ||
        _loading ||
        !_ready ||
        !_allowed ||
        !widget.administrator) return;
    if (reply && _reply.text.trim().isEmpty) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (reply) {
        final id =
            widget.service.store.db.collection('system_feedbacks').doc().id;
        await widget.service.reply(_feedback.id, _reply.text, messageId: id);
      } else {
        final f = _feedback;
        await widget.service.update(
            SystemFeedback(
                id: f.id,
                uid: f.uid,
                category: _category,
                title: f.title,
                description: f.description,
                module: f.module,
                version: f.version,
                impact: f.impact,
                status: _status,
                priority: _priority,
                revision: f.revision,
                implementedVersion: _version.text,
                createdAt: f.createdAt,
                updatedAt: f.updatedAt),
            internalNotes: _notes.text,
            relatedIds: _related.text
                .split(',')
                .map((v) => v.trim())
                .where((v) => v.isNotEmpty)
                .toList());
      }
      if (mounted && _allowed) Navigator.pop(context);
    } catch (_) {
      if (mounted)
        setState(() {
          _error =
              'Gravação não confirmada ou revisão alterada. Feche e confira os dados antes de tentar novamente. O texto foi preservado.';
          _uncertain = true;
        });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _select(String label, String value, Map<String, String> labels,
          ValueChanged<String> change) =>
      DropdownButtonFormField<String>(
          initialValue: value,
          isExpanded: true,
          decoration: InputDecoration(labelText: label),
          items: [
            for (final e in labels.entries)
              DropdownMenuItem(value: e.key, child: Text(e.value))
          ],
          onChanged: _saving || _uncertain ? null : (v) => change(v!));
  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: AccountAccessController.instance,
      builder: (context, _) {
        if (!_allowed)
          return const AlertDialog(
              content: Text('A conta mudou. Feche esta tela.'));
        return Dialog(
            alignment: Alignment.centerRight,
            insetPadding: EdgeInsets.zero,
            child: SizedBox(
                width: 620,
                height: MediaQuery.sizeOf(context).height,
                child: Column(children: [
                  Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(children: [
                        const Icon(Icons.chat_bubble_outline),
                        const SizedBox(width: 10),
                        Expanded(
                            child: Text(_feedback.title,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 19))),
                        IconButton(
                            onPressed:
                                _saving ? null : () => Navigator.pop(context),
                            tooltip: 'Fechar detalhes',
                            icon: const Icon(Icons.close))
                      ])),
                  if (_loading || _saving) const LinearProgressIndicator(),
                  Expanded(
                      child: ListView(
                          padding: const EdgeInsets.all(20),
                          children: [
                        Text(
                            '${feedbackCategoryLabels[_feedback.category]} · ${feedbackStatusLabels[_feedback.status]} · versão ${_feedback.version}'),
                        const SizedBox(height: 12),
                        SelectableText(_feedback.description),
                        if (_feedback.impact.isNotEmpty)
                          Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Text('Impacto: ${_feedback.impact}')),
                        if (widget.administrator) ...[
                          const Divider(),
                          _select('Status', _status, feedbackStatusLabels,
                              (v) => _status = v),
                          _select('Prioridade', _priority,
                              feedbackPriorityLabels, (v) => _priority = v),
                          _select('Categoria', _category,
                              feedbackCategoryLabels, (v) => _category = v),
                          TextField(
                              controller: _version,
                              maxLength: 64,
                              readOnly: _saving || _uncertain,
                              decoration: const InputDecoration(
                                  labelText: 'Versão implementada')),
                          TextField(
                              controller: _notes,
                              minLines: 2,
                              maxLines: 5,
                              maxLength: 8000,
                              readOnly: _saving || _uncertain,
                              decoration: const InputDecoration(
                                  labelText:
                                      'Notas internas · somente administrador')),
                          TextField(
                              controller: _related,
                              readOnly: _saving || _uncertain,
                              decoration: const InputDecoration(
                                  labelText:
                                      'IDs relacionados · separados por vírgula',
                                  helperText:
                                      'Vincula sugestões semelhantes sem apagar o histórico.')),
                          FilledButton(
                              onPressed:
                                  _saving || _uncertain || _loading || !_ready
                                      ? null
                                      : _save,
                              child: const Text('Salvar acompanhamento')),
                        ],
                        const Divider(),
                        const Text('Respostas ao usuário',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        for (final message in _messages)
                          ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(Icons.reply),
                              title: SelectableText('${message['body']}'),
                              subtitle: Text(
                                  '${experienceDate(message['createdAt'])?.toLocal() ?? ''}')),
                        if (_messages.isEmpty)
                          const Text('Nenhuma resposta registrada.'),
                        if (_messagesNext != null)
                          TextButton(
                              onPressed: _saving
                                  ? null
                                  : () => _load(moreMessages: true),
                              child: const Text('Mais respostas')),
                        if (widget.administrator) ...[
                          TextField(
                              controller: _reply,
                              minLines: 2,
                              maxLines: 5,
                              maxLength: 8000,
                              readOnly: _saving || _uncertain,
                              decoration: const InputDecoration(
                                  labelText: 'Resposta pública ao autor')),
                          OutlinedButton.icon(
                              onPressed:
                                  _saving || _uncertain || _loading || !_ready
                                      ? null
                                      : () => _save(reply: true),
                              icon: const Icon(Icons.send_outlined),
                              label: const Text('Enviar resposta')),
                          const Divider(),
                          const Text('Histórico administrativo',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                          for (final h in _history)
                            ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                    '${feedbackStatusLabels[h['status']] ?? h['status']} · ${feedbackPriorityLabels[h['priority']] ?? h['priority']}'),
                                subtitle: Text(
                                    'Revisão ${h['revision']} · ${experienceDate(h['updatedAt'])?.toLocal() ?? ''}')),
                          if (_historyNext != null)
                            TextButton(
                                onPressed: _saving
                                    ? null
                                    : () => _load(moreHistory: true),
                                child: const Text('Mais histórico')),
                        ],
                        if (_error != null)
                          SelectableText(_error!,
                              style: TextStyle(
                                  color: Theme.of(context).colorScheme.error)),
                      ])),
                ])));
      });
}
