import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../data/services/edesk_credentials_service.dart';
import '../../data/services/edesk_creation_request.dart';
import '../../data/services/edesk_integration.dart';
import '../../data/services/received_work_store.dart';
import '../../domain/models/project_model.dart';
import 'monthly_work.dart';

/// Creates remotely first; local retries never repeat the remote write.
class MonthlyWorkDialog extends StatefulWidget {
  const MonthlyWorkDialog(
      {super.key,
      this.request = '',
      this.sender,
      this.importProject,
      this.ownerProvider,
      this.initialAttendant});
  final String request;
  final String? initialAttendant;
  final String? Function()? ownerProvider;
  final Future<Map<String, dynamic>> Function(Map<String, dynamic>)? sender;
  final Future<int> Function(ProjectModel)? importProject;
  static Future<bool?> show(BuildContext context, String request) =>
      showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (_) => MonthlyWorkDialog(request: request));
  @override
  State<MonthlyWorkDialog> createState() => _MonthlyWorkDialogState();
}

class _MonthlyWorkDialogState extends State<MonthlyWorkDialog> {
  final form = GlobalKey<FormState>();
  late final request = TextEditingController(text: widget.request);
  late final attendant = TextEditingController(
      text: widget.initialAttendant ??
          FirebaseAuth.instance.currentUser?.displayName ??
          '');
  final subject = TextEditingController(text: 'PS - Atividades Internas');
  final description = TextEditingController(
      text: monthlyWorkActivities['PS - Atividades Internas']);
  String activity = 'PS - Atividades Internas';
  String hourType = 'Hs Não Cobradas';
  String? owner() =>
      widget.ownerProvider?.call() ?? FirebaseAuth.instance.currentUser?.uid;
  late final String? uid = owner();
  bool busy = false, posted = false, uncertain = false, finished = false;
  String? message;
  Map<String, dynamic>? receipt;
  bool get sameOwner => uid != null && uid == owner();

  @override
  void dispose() {
    for (final c in [request, attendant, subject, description]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<Map<String, dynamic>> create(Map<String, dynamic> data) async {
    final health =
        await EdeskIntegrationApi.call('/healthz', authenticated: false);
    if (health['monthlyWorkCreate'] != true) {
      throw StateError(
          'Atualize e reinicie a integração local com o recurso Trabalho mensal. Nada foi enviado.');
    }
    final credentials = await EdeskCredentialsService().ler();
    if (!sameOwner) throw StateError('Sua conta mudou. Reabra o cadastro.');
    if (credentials == null) {
      throw StateError('Configure seu acesso ao E-Desk.');
    }
    posted = true;
    final result = await EdeskIntegrationApi.call('/api/edesk/mensal',
        timeout: const Duration(minutes: 6),
        body: {
          'request': {
            ...edeskCreationRequest(data),
            'edeskCredenciais': credentials
          },
          'enviar': true,
        });
    if (result['confirmed'] != true) {
      throw StateError(
          result['message']?.toString() ?? 'Criação não confirmada.');
    }
    return Map<String, dynamic>.from(
        jsonDecode(result['responseBody'] as String) as Map);
  }

  Future<void> send() async {
    if (busy ||
        finished ||
        uncertain ||
        !sameOwner ||
        !form.currentState!.validate()) {
      return;
    }
    setState(() {
      busy = true;
      message = null;
      posted = false;
    });
    try {
      if (receipt == null) {
        final data = {
          'solicitacao': request.text.trim(),
          'activity': activity,
          'attendant': attendant.text.trim(),
          'subject': subject.text.trim(),
          'description': description.text.trim(),
          'confirmed': true,
          'enviar': true
        };
        if (widget.sender != null) posted = true;
        final result = await (widget.sender ?? create)(data);
        if (!mounted || !sameOwner) return;
        if (result['ok'] != true ||
            result['operation'] != 'mensal' ||
            result['solicitacao']?.toString() != request.text.trim() ||
            result['activity'] != activity ||
            result['attendant'] != attendant.text.trim() ||
            !RegExp(r'^\d+$').hasMatch(result['workId']?.toString() ?? '')) {
          throw StateError(
              'Não foi possível confirmar o número e o atendente do trabalho. Confira o E-Desk.');
        }
        receipt = result;
      }
      if (!sameOwner) throw StateError('Sua conta mudou. Reabra o cadastro.');
      final result = receipt!;
      final now = DateTime.now();
      final work = result['workId'].toString();
      final project = ProjectModel(
          id: request.text.trim(),
          id2: '',
          client:
              result['requestClient']?.toString() ?? 'PROMOB SOFTWARES S.A.',
          serviceType: 'Atividades Internas',
          stage: activity,
          task: '',
          status: 'INI_PRO',
          startDate: DateTime(now.year, now.month, 1),
          estimatedHours: '00:00',
          leader: result['requestLeader']?.toString() ?? attendant.text.trim(),
          hourType: hourType,
          subTasks: [
            TaskModel(
                subId: work,
                stage: activity,
                status: 'TRAB',
                startDate: now,
                estimatedHours: '00:00',
                hourType: hourType,
                edeskSolicitacao: request.text.trim(),
                edeskIdTrabalho: work)
          ]);
      final count = await (widget.importProject ??
          (p) => ReceivedWorkStore().import(p))(project);
      if (!mounted || !sameOwner) return;
      setState(() {
        finished = true;
        final localMessage = count == 0
            ? 'Já está cadastrado no sistema.'
            : 'Cadastrado no sistema.';
        message =
            'Trabalho ${project.id}/$work confirmado no E-Desk. $localMessage';
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          uncertain = posted && receipt == null;
          final recovery = uncertain
              ? '\nConfira o E-Desk antes de tentar novamente. O envio não será repetido automaticamente.'
              : receipt != null
                  ? '\nO trabalho já está confirmado no E-Desk. Tente apenas cadastrar no sistema.'
                  : '';
          message = '$error$recovery';
        });
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String? requiredText(String? text) =>
      text?.trim().isNotEmpty == true ? null : 'Preencha este campo.';

  @override
  Widget build(BuildContext context) {
    final locked = busy || finished || uncertain || receipt != null;
    Widget field(String label, TextEditingController controller,
            {int lines = 1, int limit = 200}) =>
        Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: TextFormField(
                controller: controller,
                enabled: !locked,
                readOnly: identical(controller, attendant),
                minLines: lines,
                maxLines: lines,
                maxLength: limit,
                decoration: InputDecoration(labelText: label, counterText: ''),
                validator: requiredText));
    return PopScope(
        canPop: !busy,
        child: AlertDialog(
          title: const Row(children: [
            Icon(Icons.work_outline),
            SizedBox(width: 12),
            Expanded(child: Text('Criar trabalho mensal'))
          ]),
          content: SizedBox(
              width: 650,
              child: SingleChildScrollView(
                  child: Form(
                      key: form,
                      child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                                'Na solicitação interna do mês, escolha a atividade. O trabalho será criado no E-Desk e cadastrado no sistema.'),
                            const SizedBox(height: 16),
                            LayoutBuilder(builder: (context, constraints) {
                              final requestField = TextFormField(
                                  controller: request,
                                  enabled: !locked,
                                  decoration: const InputDecoration(
                                      labelText: 'ID da solicitação mensal'),
                                  validator: (v) => RegExp(r'^\d{1,12}$')
                                          .hasMatch(v?.trim() ?? '')
                                      ? null
                                      : 'Informe o ID.');
                              final attendantField = field(
                                  'Atendente no E-Desk', attendant,
                                  limit: 150);
                              if (constraints.maxWidth < 520) {
                                return Column(children: [
                                  requestField,
                                  const SizedBox(height: 12),
                                  attendantField
                                ]);
                              }
                              return Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(child: requestField),
                                    const SizedBox(width: 16),
                                    Expanded(child: attendantField),
                                  ]);
                            }),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<String>(
                                key: const ValueKey('monthly-work-type'),
                                initialValue: activity,
                                isExpanded: true,
                                menuMaxHeight: 440,
                                itemHeight: 64,
                                decoration: const InputDecoration(
                                    labelText: 'Tipo de Trabalho (PS)',
                                    helperText:
                                        'Escolha uma das 12 atividades do fluxo.'),
                                selectedItemBuilder: (_) =>
                                    monthlyWorkActivities.keys
                                        .map((key) => Align(
                                            alignment: Alignment.centerLeft,
                                            child: Text(key, maxLines: 2)))
                                        .toList(),
                                items: monthlyWorkActivities.keys
                                    .map((key) => DropdownMenuItem(
                                        value: key,
                                        child: Text(key, maxLines: 2)))
                                    .toList(),
                                onChanged: locked
                                    ? null
                                    : (value) => setState(() {
                                          activity = value!;
                                          subject.text = activity;
                                          description.text =
                                              monthlyWorkActivities[activity]!;
                                        })),
                            const SizedBox(height: 8),
                            Text(monthlyWorkActivities[activity]!),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .colorScheme
                                    .surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: const Wrap(
                                  spacing: 20,
                                  runSpacing: 8,
                                  children: [
                                    Text(
                                        'Grupo: FLUXO INVESTIMENTO ATENDIMENTO'),
                                    Text('Equipe: Consultoria Promob'),
                                    Text('Motivo de Retrabalho: em branco'),
                                  ]),
                            ),
                            const SizedBox(height: 12),
                            Align(
                                alignment: Alignment.centerRight,
                                child: PopupMenuButton<String>(
                                    enabled: !locked,
                                    tooltip: 'Sugestões de assunto',
                                    onSelected: (value) =>
                                        setState(() => subject.text = value),
                                    itemBuilder: (_) => [
                                          activity,
                                          '$activity - ${DateTime.now().month.toString().padLeft(2, '0')}/${DateTime.now().year}'
                                        ]
                                            .map((text) => PopupMenuItem(
                                                value: text, child: Text(text)))
                                            .toList(),
                                    child: const Padding(
                                        padding: EdgeInsets.all(8),
                                        child: Text('Escolher assunto')))),
                            field('Assunto do trabalho', subject),
                            Align(
                                alignment: Alignment.centerRight,
                                child: PopupMenuButton<String>(
                                    enabled: !locked,
                                    tooltip: 'Sugestões de detalhamento',
                                    onSelected: (value) => setState(
                                        () => description.text = value),
                                    itemBuilder: (_) => [
                                          monthlyWorkActivities[activity]!,
                                          'Atividades realizadas: \n- ${monthlyWorkActivities[activity]!}'
                                        ]
                                            .map((text) => PopupMenuItem(
                                                value: text, child: Text(text)))
                                            .toList(),
                                    child: const Padding(
                                        padding: EdgeInsets.all(8),
                                        child: Text('Escolher detalhamento')))),
                            field('Detalhamento do trabalho', description,
                                lines: 3, limit: 10000),
                            DropdownButtonFormField<String>(
                                initialValue: hourType,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                    labelText: 'Tipo de horas no sistema'),
                                items: const [
                                  'Hs Cobradas',
                                  'Hs Investimento',
                                  'Hs Não Cobradas',
                                  'Hs Internas',
                                  'Outras',
                                  'Hs Não Informadas'
                                ]
                                    .map((s) => DropdownMenuItem(
                                        value: s, child: Text(s)))
                                    .toList(),
                                onChanged: locked
                                    ? null
                                    : (v) => setState(() => hourType = v!)),
                            if (busy)
                              const Padding(
                                  padding: EdgeInsets.only(top: 12),
                                  child: LinearProgressIndicator()),
                            if (message != null)
                              Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: SelectableText(message!)),
                          ])))),
          actions: [
            TextButton(
                onPressed: busy ? null : () => Navigator.pop(context, finished),
                child: const Text('Fechar')),
            if (!finished)
              FilledButton(
                  onPressed: busy || uncertain || !sameOwner ? null : send,
                  child: Text(receipt != null
                      ? 'Cadastrar no sistema'
                      : 'Criar e cadastrar')),
          ],
        ));
  }
}
