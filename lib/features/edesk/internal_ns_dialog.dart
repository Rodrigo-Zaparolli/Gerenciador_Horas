import 'dart:math';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../data/services/edesk_integration.dart';
import '../../data/services/edesk_credentials_service.dart';
import '../../data/services/edesk_creation_request.dart';

const internalNsEntryUrl = edeskEntryUrl;

Map<String, dynamic> internalNsRequest(
        {required String operationId,
        required String subject,
        required String description}) =>
    edeskCreationRequest({
      'operationId': operationId,
      'confirmed': true,
      'subject': subject.trim(),
      'description': description.trim(),
    });

class InternalNsDialog extends StatefulWidget {
  const InternalNsDialog(
      {super.key, this.sender, this.authorized, this.documentation = false});
  final bool documentation;
  final Future<Map<String, dynamic>> Function(Map<String, dynamic>)? sender;
  final bool Function()? authorized;
  static Future<void> show(BuildContext context,
          {bool documentation = false}) =>
      showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (_) => InternalNsDialog(documentation: documentation));
  @override
  State<InternalNsDialog> createState() => _InternalNsDialogState();
}

class _InternalNsDialogState extends State<InternalNsDialog> {
  final form = GlobalKey<FormState>();
  final subject = TextEditingController(text: 'NS para uso interno');
  final description = TextEditingController();
  final group = TextEditingController(text: 'Documentação');
  final service = TextEditingController(text: 'Documentação de Suporte');
  final process = TextEditingController(text: 'Documentação Plugin');
  final classification = TextEditingController();
  final urgency = TextEditingController(text: 'Normal');
  bool attach = false;
  List<PlatformFile> attachments = [];
  bool get editable => !busy && !finished && !uncertain;

  @override
  void initState() {
    super.initState();
    if (widget.documentation) {
      subject.text = 'Documentação Plugin XXXXXX';
      description.text =
          'Favor seguir a documentação padrão dos plugins routers WEB\n'
          '    Extensão do arquivo: XXX\n'
          '        Características:\n'
          '            Furos Rasgos Usinagem Contorno Externo Troca de Ferramentas Nesting';
    }
  }

  late final owner =
      Firebase.apps.isEmpty ? null : FirebaseAuth.instance.currentUser?.uid;
  late final operation = List.generate(16,
          (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'))
      .join();
  bool busy = false, finished = false, uncertain = false, postStarted = false;
  String? message;
  bool get authorized =>
      widget.authorized?.call() ??
      (owner != null && FirebaseAuth.instance.currentUser?.uid == owner);
  @override
  void dispose() {
    subject.dispose();
    description.dispose();
    for (final controller in [
      group,
      service,
      process,
      classification,
      urgency
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<Map<String, dynamic>> create(Map<String, dynamic> data) async {
    if (data['url'] != internalNsEntryUrl) {
      throw StateError(
          'O endereço de abertura do E-Desk não foi preparado. Feche e abra o formulário novamente. Nenhuma solicitação foi enviada.');
    }
    final health =
        await EdeskIntegrationApi.call('/healthz', authenticated: false);
    if (widget.documentation && health['pluginDocumentationCreate'] != true) {
      throw StateError(
          'Atualize a integração local para solicitar documentação de plugin. Nenhum cadastro foi enviado.');
    }
    if (health['internalNsCreate'] != true) {
      throw StateError(
          'Atualize e reinicie a integração local para solicitar NS de uso interno. Nenhuma solicitação foi enviada.');
    }
    final credentials = await EdeskCredentialsService().ler();
    if (!authorized) {
      throw StateError('A conta mudou. Abra o formulário novamente.');
    }
    if (credentials == null) {
      throw StateError(
          'Configure o acesso ao E-Desk antes de criar a solicitação.');
    }
    postStarted = true;
    return EdeskIntegrationApi.call('/api/edesk/ns-interno',
        timeout: const Duration(minutes: 15),
        body: {
          'request': {...data, 'edeskCredenciais': credentials},
          'enviar': true
        });
  }

  Future<void> send() async {
    if (busy ||
        finished ||
        uncertain ||
        !authorized ||
        !form.currentState!.validate()) {
      return;
    }
    if (widget.documentation && attach) {
      setState(() => message = attachments.isEmpty
          ? 'Selecione o arquivo que deseja anexar.'
          : 'O envio de anexos aguarda a configuração da tela seguinte do E-Desk. Nenhuma solicitação foi criada.');
      return;
    }
    setState(() {
      busy = true;
      message = null;
      postStarted = false;
    });
    try {
      if (widget.sender != null) postStarted = true;
      final request = internalNsRequest(
          operationId: operation,
          subject: subject.text,
          description: description.text);
      if (widget.documentation) {
        request.addAll({
          'kind': 'plugin-documentation',
          'group': group.text.trim(),
          'service': service.text.trim(),
          'process': process.text.trim(),
          'classification': classification.text.trim(),
          'urgency': urgency.text.trim()
        });
      }
      final result = await (widget.sender ?? create)(request);
      if (!mounted || !authorized) return;
      if (result['confirmed'] != true) {
        throw StateError(result['message']?.toString() ??
            'Resultado não confirmado. Confira o E-Desk antes de repetir.');
      }
      setState(() {
        finished = true;
        message = result['message']?.toString() ??
            'Solicitação confirmada no E-Desk.';
      });
    } catch (error) {
      if (mounted && authorized) {
        setState(() {
          uncertain = postStarted;
          message =
              '$error${uncertain ? '\nConfira a solicitação no E-Desk antes de tentar novamente.' : ''}';
        });
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
      canPop: !busy,
      child: AlertDialog(
        title: Text(widget.documentation
            ? 'Documentação de plugin'
            : 'Solicitar NS de uso interno'),
        content: SizedBox(
            width: 660,
            child: SingleChildScrollView(
                child: Form(
                    key: form,
                    child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text('Nova solicitação no E-Desk',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 12),
                          if (!widget.documentation)
                            const Text(
                                'Grupo de Serviço: Sales OPS\nServiço: Serviços Internos\nProcesso: Uso Interno - Novo NS'),
                          if (widget.documentation)
                            ...[
                              ('Grupo de Serviço', group),
                              ('Serviço', service),
                              ('Processo', process),
                              ('Classificação', classification),
                              ('Urgência', urgency),
                            ].map((field) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: TextFormField(
                                    controller: field.$2,
                                    enabled: editable,
                                    maxLength: 200,
                                    decoration: InputDecoration(
                                        labelText: field.$1, counterText: ''),
                                    validator: (value) =>
                                        field.$2 != classification &&
                                                (value?.trim().isEmpty ?? true)
                                            ? 'Preencha ${field.$1}.'
                                            : null))),
                          const SizedBox(height: 12),
                          Text(widget.documentation
                              ? 'Revise os campos antes de criar a solicitação no E-Desk.'
                              : 'Revise o pedido. Esta solicitação é para uso interno e não será cadastrada como um projeto de cliente.'),
                          const SizedBox(height: 16),
                          TextFormField(
                              controller: subject,
                              enabled: !busy && !finished && !uncertain,
                              maxLength: 200,
                              decoration:
                                  const InputDecoration(labelText: 'Assunto'),
                              validator: (v) => v == null || v.trim().isEmpty
                                  ? 'Informe o assunto.'
                                  : null),
                          const SizedBox(height: 8),
                          TextFormField(
                              controller: description,
                              enabled: !busy && !finished && !uncertain,
                              minLines: 5,
                              maxLines: 12,
                              maxLength: 10000,
                              decoration: const InputDecoration(
                                  labelText: 'Detalhamento',
                                  hintText:
                                      'Solicito NS Plugin [nome do plugin] para uso interno.'),
                              validator: (v) => v == null || v.trim().isEmpty
                                  ? 'Informe o detalhamento.'
                                  : null),
                          if (widget.documentation) ...[
                            CheckboxListTile(
                                contentPadding: EdgeInsets.zero,
                                title: const Text(
                                    'Quero anexar um arquivo ao gravar esta solicitação.'),
                                value: attach,
                                onChanged: editable
                                    ? (value) =>
                                        setState(() => attach = value == true)
                                    : null),
                            if (attach) ...[
                              OutlinedButton.icon(
                                  onPressed: editable
                                      ? () async {
                                          final result = await FilePicker
                                              .platform
                                              .pickFiles(
                                                  allowMultiple: true,
                                                  withData: false);
                                          if (mounted &&
                                              result != null &&
                                              editable) {
                                            setState(() =>
                                                attachments = result.files);
                                          }
                                        }
                                      : null,
                                  icon: const Icon(Icons.attach_file),
                                  label: const Text('Selecionar arquivo')),
                              for (final file in attachments) Text(file.name),
                              const Text(
                                  'Envio de anexos em preparação; não será criada solicitação com anexo incompleto.'),
                            ],
                          ],
                          if (busy) const LinearProgressIndicator(),
                          if (message != null)
                            Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: SelectableText(message!,
                                    style: TextStyle(
                                        color: finished
                                            ? Theme.of(context)
                                                .colorScheme
                                                .primary
                                            : Theme.of(context)
                                                .colorScheme
                                                .error))),
                        ])))),
        actions: [
          TextButton(
              onPressed: busy ? null : () => Navigator.pop(context),
              child: const Text('Fechar')),
          FilledButton.icon(
              onPressed:
                  busy || finished || uncertain || !authorized ? null : send,
              icon: const Icon(Icons.add_task),
              label: Text(busy
                  ? 'Criando e conferindo…'
                  : 'Criar solicitação no E-Desk'))
        ],
      ));
}
