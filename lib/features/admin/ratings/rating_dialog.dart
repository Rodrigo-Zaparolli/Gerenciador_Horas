import 'package:flutter/material.dart';
import '../models/admin_experience.dart';
import '../services/experience_store.dart';
import '../services/rating_session_service.dart';
import 'rating_labels.dart';
import '../account_access_controller.dart';

/// Voluntary entry only: never opens automatically or asks repeatedly.
class RatingDialog extends StatefulWidget {
  const RatingDialog({super.key, this.service});
  final RatingSessionService? service;
  @override
  State<RatingDialog> createState() => _RatingDialogState();
}

class _RatingDialogState extends State<RatingDialog> {
  late final RatingSessionService _service;
  late final String _uid;
  final _comment = TextEditingController();
  final _scores = <String, int>{};
  bool _loading = true, _saving = false, _reloadRequired = false;
  int _revision = 0;
  String? _message;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? RatingSessionService(ExperienceStore());
    _uid = _service.store.identity();
    _load();
  }

  Future<void> _load() async {
    try {
      _service.store.check(_uid);
      final rating = await _service.ownRating();
      _service.store.check(_uid);
      if (!mounted) return;
      setState(() {
        _scores
          ..clear()
          ..addAll(rating?.scores ?? {});
        _comment.text = rating?.comment ?? '';
        _revision = rating?.revision ?? 0;
        _reloadRequired = false;
        _message = null;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _reloadRequired = true;
          _message =
              'Não foi possível ler sua avaliação. Reabra esta tela para tentar novamente.';
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    if (_saving || _reloadRequired) return;
    if (_scores.length != ratingLabels.length) {
      setState(() => _message = 'Avalie os sete critérios antes de salvar.');
      return;
    }
    setState(() {
      _saving = true;
      _message = null;
    });
    try {
      _service.store.check(_uid);
      const release =
          String.fromEnvironment('WEB_RELEASE', defaultValue: 'local');
      await _service.saveRating(SystemRating(
          uid: _uid,
          scores: _scores,
          comment: _comment.text,
          version: release.length > 64 ? release.substring(0, 64) : release,
          revision: _revision));
      if (!mounted) return;
      setState(() {
        _revision++;
        _message = 'Avaliação salva. Obrigado pela sua contribuição!';
      });
    } catch (_) {
      // An uncertain acknowledgement must never cause a blind duplicate retry.
      if (mounted) {
        setState(() {
          _reloadRequired = true;
          _message =
              'Não foi possível confirmar o salvamento. Seu texto foi mantido. Copie-o e reabra esta tela para conferir antes de tentar novamente.';
        });
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: AccountAccessController.instance,
      builder: (context, _) {
        if (_service.store.currentUid() != _uid) {
          return const AlertDialog(
              content: Text('A conta mudou. Feche e reabra esta tela.'));
        }
        return _dialog(context);
      });

  Widget _dialog(BuildContext context) => Dialog(
        child: SizedBox(
            width: 620,
            height: MediaQuery.sizeOf(context).height * .85,
            child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Avaliar o sistema',
                          style: TextStyle(
                              fontSize: 23, fontWeight: FontWeight.bold)),
                      const Text(
                          'Participação voluntária. Você pode atualizar sua avaliação. O administrador poderá identificar sua resposta.'),
                      const SizedBox(height: 12),
                      if (!_loading && _revision == 0)
                        const Text('Ainda não avaliado'),
                      Expanded(
                          child: _loading
                              ? const Center(child: CircularProgressIndicator())
                              : ListView(children: [
                                  for (final entry in ratingLabels.entries)
                                    Padding(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 5),
                                        child: Wrap(
                                            alignment:
                                                WrapAlignment.spaceBetween,
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            children: [
                                              SizedBox(
                                                  width: 220,
                                                  child: Text(entry.value)),
                                              Wrap(children: [
                                                for (var n = 1; n <= 5; n++)
                                                  IconButton(
                                                      tooltip:
                                                          '${entry.value}: $n de 5',
                                                      onPressed: _saving ||
                                                              _reloadRequired
                                                          ? null
                                                          : () => setState(() =>
                                                              _scores[entry.key] =
                                                                  n),
                                                      icon: Icon(
                                                          n <=
                                                                  (_scores[entry
                                                                          .key] ??
                                                                      0)
                                                              ? Icons.star
                                                              : Icons
                                                                  .star_border,
                                                          color:
                                                              Theme.of(context)
                                                                  .colorScheme
                                                                  .primary))
                                              ])
                                            ])),
                                  const SizedBox(height: 12),
                                  TextField(
                                      controller: _comment,
                                      enabled: !_saving,
                                      readOnly: _reloadRequired,
                                      minLines: 3,
                                      maxLines: 6,
                                      maxLength: 4000,
                                      decoration: const InputDecoration(
                                          labelText: 'Comentário opcional',
                                          hintText:
                                              'O que podemos melhorar para tornar sua experiência ainda melhor?',
                                          border: OutlineInputBorder())),
                                ])),
                      if (_message != null)
                        Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: SelectableText(_message!)),
                      Wrap(alignment: WrapAlignment.end, spacing: 8, children: [
                        TextButton(
                            onPressed:
                                _saving ? null : () => Navigator.pop(context),
                            child: const Text('Fechar')),
                        const SizedBox(width: 8),
                        FilledButton(
                            onPressed: _loading || _saving || _reloadRequired
                                ? null
                                : _save,
                            child: Text(_saving
                                ? 'Salvando…'
                                : _revision == 0
                                    ? 'Enviar avaliação'
                                    : 'Atualizar avaliação')),
                      ]),
                    ]))),
      );
}
