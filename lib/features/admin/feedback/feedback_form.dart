import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../account_policy.dart';
import '../account_access_controller.dart';
import '../models/admin_experience.dart';
import '../services/feedback_service.dart';
import 'feedback_labels.dart';

class FeedbackForm extends StatefulWidget {
  const FeedbackForm(
      {super.key,
      required this.service,
      this.embedded = false,
      this.onSubmitted});
  final FeedbackService service;
  final bool embedded;
  final VoidCallback? onSubmitted;
  @override
  State<FeedbackForm> createState() => _FeedbackFormState();
}

class _FeedbackFormState extends State<FeedbackForm> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController(),
      _description = TextEditingController(),
      _impact = TextEditingController();
  late final String _uid, _id;
  String _category = 'suggestion', _module = 'system';
  String? _error;
  bool _saving = false, _uncertain = false;
  @override
  void initState() {
    super.initState();
    _uid = widget.service.store.identity();
    _id = widget.service.newId();
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _impact.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || _uncertain || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      widget.service.store.check(_uid);
      final version = await PackageInfo.fromPlatform();
      await widget.service.submit(SystemFeedback(
          id: _id,
          uid: _uid,
          category: _category,
          title: _title.text,
          description: _description.text,
          module: _module,
          impact: _impact.text,
          version: version.version.isEmpty ? 'unknown' : version.version));
      widget.service.store.check(_uid);
      if (mounted) {
        if (widget.embedded) {
          widget.onSubmitted?.call();
        } else {
          Navigator.pop(context, true);
        }
      }
    } catch (_) {
      if (mounted)
        setState(() {
          _error =
              'Envio não confirmado. Feche e confira a lista antes de reenviar. Seu texto continua aqui.';
          _uncertain = true;
        });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: AccountAccessController.instance,
      builder: (context, _) {
        if (widget.service.store.currentUid() != _uid) {
          return AlertDialog(
              content: const Text('A conta mudou. Reabra o formulário.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Fechar'))
              ]);
        }
        return PopScope(canPop: !_saving, child: _content(context));
      });
  Widget _content(BuildContext context) {
    final dialog = AlertDialog(
        title: const Text('Sua opinião importa'),
        content: SizedBox(
            width: 560,
            child: SingleChildScrollView(
                child: Form(
                    key: _form,
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const Text(
                          'Conte uma sugestão, dificuldade ou melhoria. Não inclua senhas ou dados confidenciais.'),
                      DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: _category,
                          decoration:
                              const InputDecoration(labelText: 'Categoria'),
                          items: [
                            for (final e in feedbackCategoryLabels.entries)
                              DropdownMenuItem(
                                  value: e.key, child: Text(e.value))
                          ],
                          onChanged: _saving ? null : (v) => _category = v!),
                      DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: _module,
                          decoration:
                              const InputDecoration(labelText: 'Módulo'),
                          items: [
                            const DropdownMenuItem(
                                value: 'system', child: Text('Sistema')),
                            for (final e in adminModuleLabels.entries)
                              DropdownMenuItem(
                                  value: e.key, child: Text(e.value))
                          ],
                          onChanged: _saving ? null : (v) => _module = v!),
                      TextFormField(
                          controller: _title,
                          maxLength: 160,
                          readOnly: _saving || _uncertain,
                          decoration:
                              const InputDecoration(labelText: 'Título'),
                          validator: (v) => v?.trim().isEmpty != false
                              ? 'Informe um título.'
                              : null),
                      TextFormField(
                          controller: _description,
                          minLines: 4,
                          maxLines: 8,
                          maxLength: 8000,
                          readOnly: _saving || _uncertain,
                          decoration:
                              const InputDecoration(labelText: 'Descrição'),
                          validator: (v) => v?.trim().isEmpty != false
                              ? 'Descreva sua solicitação.'
                              : null),
                      TextFormField(
                          controller: _impact,
                          maxLength: 1000,
                          readOnly: _saving || _uncertain,
                          decoration: const InputDecoration(
                              labelText: 'Impacto no seu trabalho (opcional)')),
                      if (_error != null)
                        SelectableText(_error!,
                            style: TextStyle(
                                color: Theme.of(context).colorScheme.error)),
                    ])))),
        actions: [
          if (!widget.embedded)
            TextButton(
                onPressed: _saving ? null : () => Navigator.pop(context),
                child: const Text('Fechar')),
          FilledButton(
              onPressed: _saving || _uncertain ? null : _save,
              child: Text(_saving ? 'Enviando…' : 'Enviar opinião'))
        ]);
    if (!widget.embedded) return dialog;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Escreva sua sugestão ou feedback',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          Expanded(child: dialog.content!),
          const SizedBox(height: 12),
          ...dialog.actions!,
        ]),
      ),
    );
  }
}
