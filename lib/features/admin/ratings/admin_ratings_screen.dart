import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../account_access_controller.dart';
import '../models/admin_experience.dart';
import 'rating_labels.dart';
import 'rating_repository.dart';
import 'rating_evolution.dart';
import 'rating_analytics.dart';
import '../services/admin_csv.dart';

String ratingDate(DateTime? date) {
  if (date == null) return 'Data não registrada';
  final d = date.toLocal();
  return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
}

class AdminRatingsScreen extends StatefulWidget {
  const AdminRatingsScreen({super.key, this.repository, this.embedded = false});
  final bool embedded;
  final RatingRepository? repository;
  @override
  State<AdminRatingsScreen> createState() => _AdminRatingsScreenState();
}

class _AdminRatingsScreenState extends State<AdminRatingsScreen> {
  late final RatingRepository _repository;
  final _version = TextEditingController();
  final _items = <SystemRating>[];
  final _names = <String, String>{};
  RatingSummary? _summary;
  DocumentSnapshot<Map<String, dynamic>>? _next;
  RatingFilter _filter = const RatingFilter();
  int _days = 0;
  int? _stars;
  bool _busy = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? RatingRepository();
    _load();
  }

  @override
  void dispose() {
    _version.dispose();
    super.dispose();
  }

  Future<void> _load({bool more = false}) async {
    if (_busy || !AccountAccessController.instance.administrator) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (!more) {
        _items.clear();
        _names.clear();
        _summary = null;
        _next = null;
        _filter = RatingFilter(
            since: _days == 0
                ? null
                : DateTime.now().toUtc().subtract(Duration(days: _days)),
            stars: _stars,
            version: _version.text);
      }
      final page = await _repository.list(_filter, after: more ? _next : null);
      final names = await _repository.identities(page.items.map((r) => r.uid));
      final summary = more ? _summary : await _repository.summary(_filter);
      if (!mounted || !AccountAccessController.instance.administrator) return;
      setState(() {
        if (!more) {
          _items.clear();
          _names.clear();
        }
        _items.addAll(page.items);
        _names.addAll(names);
        _next = page.next;
        _summary = summary;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _error =
            'Não foi possível consultar as avaliações. Confira a conexão, as permissões e os índices antes de tentar novamente.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _history(SystemRating rating) => showDialog<void>(
      context: context,
      builder: (_) => RatingHistoryDialog(
          repository: _repository,
          uid: rating.uid,
          name: _names[rating.uid] ?? rating.uid));

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: AccountAccessController.instance,
      builder: (context, _) {
        if (!AccountAccessController.instance.administrator) {
          return const Scaffold(
              body: Center(child: Text('Acesso exclusivo do administrador.')));
        }
        final summary = _summary;
        return Scaffold(
            appBar: widget.embedded
                ? null
                : AppBar(title: const Text('Avaliações do sistema')),
            body: ListView(padding: const EdgeInsets.all(20), children: [
              const Text(
                  'Uma resposta atual por usuário. Alterações anteriores ficam no histórico individual.'),
              const SizedBox(height: 12),
              Wrap(
                  spacing: 14,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    DropdownButton<int>(
                        value: _days,
                        items: [
                          for (final days in [0, 7, 30, 90])
                            DropdownMenuItem(
                                value: days,
                                child: Text(days == 0
                                    ? 'Todo o período'
                                    : 'Últimos $days dias'))
                        ],
                        onChanged:
                            _busy ? null : (v) => setState(() => _days = v!)),
                    DropdownButton<int>(
                        value: _stars ?? 0,
                        items: [
                          for (var n = 0; n <= 5; n++)
                            DropdownMenuItem(
                                value: n,
                                child: Text(
                                    n == 0 ? 'Todas as notas' : '$n estrelas'))
                        ],
                        onChanged: _busy
                            ? null
                            : (v) =>
                                setState(() => _stars = v == 0 ? null : v)),
                    SizedBox(
                        width: 220,
                        child: TextField(
                            controller: _version,
                            enabled: !_busy,
                            decoration: const InputDecoration(
                                labelText: 'Versão exata',
                                border: OutlineInputBorder()))),
                    FilledButton(
                        onPressed: _busy ? null : _load,
                        child: const Text('Aplicar filtros')),
                    TextButton.icon(
                        onPressed: _busy || _items.isEmpty
                            ? null
                            : () => exportAdminCsv('avaliacoes.csv', [
                                  [
                                    'Usuário',
                                    'Versão',
                                    'Data',
                                    ...ratingLabels.values,
                                    'Comentário'
                                  ],
                                  for (final r in _items)
                                    [
                                      _names[r.uid] ?? r.uid,
                                      r.version,
                                      r.updatedAt?.toIso8601String(),
                                      ...ratingLabels.keys
                                          .map((k) => r.scores[k]),
                                      r.comment
                                    ]
                                ]),
                        icon: const Icon(Icons.download_outlined),
                        label: const Text('Exportar respostas carregadas')),
                  ]),
              if (_busy) const LinearProgressIndicator(),
              if (_error != null)
                Padding(
                    padding: const EdgeInsets.all(12), child: Text(_error!)),
              if (summary != null) ...[
                const SizedBox(height: 14),
                const SizedBox(height: 16),
                Text(
                    'Avaliações: ${summary.count} · Satisfação geral: ${summary.means['overall']?.toStringAsFixed(1) ?? 'Não avaliado'} / 5',
                    style: Theme.of(context).textTheme.titleLarge),
                Text(
                    'Participação no recorte: ${summary.participation?.toStringAsFixed(1) ?? 'Indisponível'}% entre ${summary.identifiedUsers} usuários identificados pelo monitoramento.'),
                const SizedBox(height: 12),
                Wrap(spacing: 12, runSpacing: 8, children: [
                  for (final entry in ratingLabels.entries)
                    Chip(
                        label: Text(
                            '${entry.value}: ${summary.means[entry.key]?.toStringAsFixed(1) ?? 'Não avaliado'}'))
                ]),
                Wrap(spacing: 12, children: [
                  for (var n = 1; n <= 5; n++)
                    Text('$n ★: ${summary.distribution[n] ?? 0}')
                ]),
              ],
              const Divider(height: 28),
              if (summary != null) RatingAnalytics(summary: summary),
              const SizedBox(height: 14),
              const Text('Respostas recentes',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              if (!_busy && _error == null && _items.isEmpty)
                const Padding(
                    padding: EdgeInsets.all(20),
                    child: Text('Nenhuma avaliação neste recorte.')),
              for (final rating in _items)
                Card(
                    child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_names[rating.uid] ?? rating.uid,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold)),
                              Text(
                                  '${rating.scores['overall']} / 5 · ${ratingClassification(rating.scores['overall']!)} · ${ratingDate(rating.updatedAt)} · Versão ${rating.version}'),
                              if (rating.comment.isNotEmpty)
                                SelectableText(rating.comment),
                              TextButton(
                                  onPressed: () => _history(rating),
                                  child:
                                      const Text('Ver histórico da avaliação')),
                            ]))),
              if (_next != null)
                TextButton(
                    onPressed: _busy ? null : () => _load(more: true),
                    child: const Text('Carregar mais respostas')),
            ]));
      });
}

class RatingHistoryDialog extends StatefulWidget {
  const RatingHistoryDialog(
      {super.key,
      required this.repository,
      required this.uid,
      required this.name});
  final RatingRepository repository;
  final String uid, name;
  @override
  State<RatingHistoryDialog> createState() => _RatingHistoryDialogState();
}

class _RatingHistoryDialogState extends State<RatingHistoryDialog> {
  final _items = <SystemRating>[];
  DocumentSnapshot<Map<String, dynamic>>? _next;
  bool _busy = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_busy || !AccountAccessController.instance.administrator) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final page = await widget.repository.history(widget.uid, after: _next);
      if (!mounted || !AccountAccessController.instance.administrator) return;
      setState(() {
        _items.addAll(page.items);
        _next = page.next;
      });
    } catch (_) {
      if (mounted) setState(() => _error = 'Não foi possível ler o histórico.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: AccountAccessController.instance,
      builder: (context, _) => AlertDialog(
              title: const Text('Histórico da avaliação'),
              content: SizedBox(
                  width: 650,
                  height: 440,
                  child: !AccountAccessController.instance.administrator
                      ? const Text('Acesso não autorizado.')
                      : ListView(children: [
                          Text(widget.name),
                          if (!_busy && _error == null && _items.isEmpty)
                            const Text('Não avaliado'),
                          if (_items.isNotEmpty)
                            RatingEvolution(ratings: _items),
                          for (final rating in _items)
                            Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                          'Revisão ${rating.revision} · ${ratingDate(rating.updatedAt)} · ${rating.version}',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.bold)),
                                      for (final entry in ratingLabels.entries)
                                        Text(
                                            '${entry.value}: ${rating.scores[entry.key]} / 5'),
                                      if (rating.comment.isNotEmpty)
                                        SelectableText(rating.comment),
                                    ])),
                          if (_busy) const LinearProgressIndicator(),
                          if (_error != null) Text(_error!),
                          if (_next != null || _error != null)
                            TextButton(
                                onPressed: _busy ? null : _load,
                                child: const Text('Carregar histórico')),
                        ])),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Fechar'))
              ]));
}
