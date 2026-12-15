import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../account_access_controller.dart';
import '../models/admin_experience.dart';
import '../services/experience_store.dart';
import '../services/feedback_service.dart';
import 'feedback_form.dart';
import 'feedback_labels.dart';
import 'feedback_detail.dart';
import '../services/admin_csv.dart';
import 'experience_notifications.dart';

class FeedbackPanel extends StatefulWidget {
  const FeedbackPanel({super.key, this.administrator = false, this.service});
  final bool administrator;
  final FeedbackService? service;
  @override
  State<FeedbackPanel> createState() => _FeedbackPanelState();
}

class _FeedbackPanelState extends State<FeedbackPanel> {
  late final FeedbackService _service;
  late final String _uid;
  final _items = <SystemFeedback>[];
  final _search = TextEditingController();
  DocumentSnapshot<Map<String, dynamic>>? _next;
  bool _busy = false, _board = false;
  String _status = 'all';
  int _formRevision = 0;
  String? _error;
  bool get _allowed =>
      _service.store.currentUid() == _uid &&
      (!widget.administrator || AccountAccessController.instance.administrator);
  @override
  void initState() {
    super.initState();
    _service = widget.service ?? FeedbackService(ExperienceStore());
    _uid = _service.store.identity();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load({bool more = false}) async {
    if (_busy || !_allowed) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final page = widget.administrator
          ? await _service.feedbacks(after: more ? _next : null)
          : await _service.ownFeedbacks(after: more ? _next : null);
      if (!mounted || !_allowed) return;
      setState(() {
        if (!more) _items.clear();
        for (final f in page.items) {
          if (!_items.any((e) => e.id == f.id)) _items.add(f);
        }
        _next = page.next;
      });
    } catch (_) {
      if (mounted)
        setState(() => _error =
            'Não foi possível carregar os feedbacks. Confira a conexão e as permissões.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _detail(SystemFeedback item, {String? status}) async {
    await showDialog<void>(
        barrierDismissible: false,
        context: context,
        builder: (_) => FeedbackDetail(
            service: _service,
            feedback: item,
            administrator: widget.administrator,
            initialStatus: status));
    if (mounted && _allowed) await _load();
  }

  Future<void> _create() async {
    final result = await showDialog<bool>(
        barrierDismissible: false,
        context: context,
        builder: (_) => FeedbackForm(service: _service));
    if (result == true && mounted) await _load();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: AccountAccessController.instance,
      builder: (context, _) {
        if (!_allowed)
          return const Center(
              child: Text('A conta ou a permissão mudou. Reabra esta tela.'));
        final filtered = _items
            .where((e) =>
                (_status == 'all' || e.status == _status) &&
                '${e.title} ${e.description} ${e.uid}'
                    .toLowerCase()
                    .contains(_search.text.toLowerCase()))
            .toList();
        Widget card(SystemFeedback f) => Card(
            child: ListTile(
                onTap: () => _detail(f),
                leading: const Icon(Icons.chat_bubble_outline),
                title:
                    Text(f.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                subtitle: Text(
                    '${feedbackCategoryLabels[f.category]} · ${feedbackStatusLabels[f.status]}\n${feedbackPriorityLabels[f.priority]} · ${f.createdAt?.toLocal().toString().split('.').first ?? 'Data não registrada'}'),
                trailing: const Icon(Icons.chevron_right)));
        final listing = Column(children: [
          Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                IconButton(
                    tooltip: 'Notificações',
                    icon: const Icon(Icons.notifications_none),
                    onPressed: () => showDialog<void>(
                        context: context,
                        builder: (_) => const ExperienceNotifications())),
                if (widget.administrator)
                  IconButton(
                      tooltip: 'Exportar feedbacks filtrados',
                      icon: const Icon(Icons.download_outlined),
                      onPressed: filtered.isEmpty
                          ? null
                          : () => exportAdminCsv('feedbacks.csv', [
                                [
                                  'Título',
                                  'Categoria',
                                  'Status',
                                  'Prioridade',
                                  'Autor',
                                  'Versão'
                                ],
                                for (final f in filtered)
                                  [
                                    f.title,
                                    feedbackCategoryLabels[f.category],
                                    feedbackStatusLabels[f.status],
                                    feedbackPriorityLabels[f.priority],
                                    f.uid,
                                    f.version
                                  ]
                              ])),
                SizedBox(
                    width: 310,
                    child: TextField(
                        controller: _search,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                            isDense: true,
                            prefixIcon: Icon(Icons.search),
                            hintText: 'Pesquisar feedback…'))),
                DropdownButton<String>(
                    value: _status,
                    items: [
                      const DropdownMenuItem(
                          value: 'all', child: Text('Todos os status')),
                      for (final e in feedbackStatusLabels.entries)
                        DropdownMenuItem(value: e.key, child: Text(e.value))
                    ],
                    onChanged: (v) => setState(() => _status = v!)),
                if (widget.administrator)
                  SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(value: false, label: Text('Lista')),
                        ButtonSegment(value: true, label: Text('Kanban'))
                      ],
                      selected: {
                        _board
                      },
                      onSelectionChanged: (v) =>
                          setState(() => _board = v.first)),
                if (widget.administrator)
                  FilledButton.icon(
                      onPressed: _busy ? null : _create,
                      icon: const Icon(Icons.add),
                      label: const Text('Enviar opinião')),
                IconButton(
                    onPressed: _busy ? null : _load,
                    tooltip: 'Atualizar feedbacks',
                    icon: const Icon(Icons.refresh)),
              ]),
          const SizedBox(height: 12),
          if (_busy) const LinearProgressIndicator(),
          if (_error != null)
            Text(_error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
          Expanded(
              child: _board
                  ? SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final lane in feedbackStatusLabels.entries)
                              SizedBox(
                                  width: 285,
                                  child: DragTarget<SystemFeedback>(
                                      onWillAcceptWithDetails: (d) =>
                                          !_busy && d.data.status != lane.key,
                                      onAcceptWithDetails: (d) =>
                                          _detail(d.data, status: lane.key),
                                      builder: (context, candidates,
                                              rejected) =>
                                          Container(
                                              margin: const EdgeInsets.only(
                                                  right: 10),
                                              padding: const EdgeInsets.all(8),
                                              decoration: BoxDecoration(
                                                  color: candidates.isEmpty
                                                      ? Theme.of(context)
                                                          .colorScheme
                                                          .surfaceContainer
                                                      : Theme.of(context)
                                                          .colorScheme
                                                          .primaryContainer,
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          12)),
                                              child: Column(children: [
                                                Padding(
                                                    padding:
                                                        const EdgeInsets.all(
                                                            10),
                                                    child: Text(
                                                        '${lane.value} (${filtered.where((f) => f.status == lane.key).length})',
                                                        style: const TextStyle(
                                                            fontWeight:
                                                                FontWeight
                                                                    .bold))),
                                                Expanded(
                                                    child: ListView(children: [
                                                  for (final f
                                                      in filtered.where((e) =>
                                                          e.status == lane.key))
                                                    LongPressDraggable<
                                                            SystemFeedback>(
                                                        data: f,
                                                        feedback: Material(
                                                            elevation: 8,
                                                            child: SizedBox(
                                                                width: 265,
                                                                child:
                                                                    card(f))),
                                                        child: card(f))
                                                ]))
                                              ]))))
                          ]))
                  : filtered.isEmpty
                      ? const Center(child: Text('Nenhum feedback encontrado.'))
                      : ListView(children: filtered.map(card).toList())),
          Row(children: [
            Expanded(
                child: Text(
                    '${filtered.length} de ${_items.length} carregados${_next != null ? ' · resultado parcial' : ''}',
                    style: const TextStyle(fontSize: 11))),
            if (_next != null)
              TextButton(
                  onPressed: _busy ? null : () => _load(more: true),
                  child: const Text('Carregar mais'))
          ]),
        ]);
        if (widget.administrator) return listing;
        return LayoutBuilder(builder: (context, constraints) {
          final form = FeedbackForm(
            key: ValueKey(_formRevision),
            service: _service,
            embedded: true,
            onSubmitted: () {
              setState(() => _formRevision++);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text(
                      'Sua mensagem foi enviada. Obrigado pela contribuição!')));
              _load();
            },
          );
          if (constraints.maxWidth >= 850) {
            return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(width: 400, child: form),
                  const SizedBox(width: 16),
                  Expanded(child: listing),
                ]);
          }
          return ListView(children: [
            SizedBox(height: 570, child: form),
            const SizedBox(height: 16),
            SizedBox(height: 450, child: listing),
          ]);
        });
      });
}
