import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../data/services/hours_delivery_state.dart';
import '../../data/services/hours_delivery_account.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../data/services/edesk_credentials_service.dart';
import '../../data/services/edesk_integration.dart';

/// A single reviewed work is finalized; the request and other works stay open.
class FinishWorkDialog extends StatefulWidget {
  const FinishWorkDialog(
      {super.key,
      required this.requestId,
      required this.workId,
      required this.stage,
      this.sender,
      this.authorized,
      this.pendingHours});
  final String requestId, workId, stage;
  final Future<Map<String, dynamic>> Function()? sender;
  final bool Function()? authorized;
  final Future<List<String>> Function()? pendingHours;

  @override
  State<FinishWorkDialog> createState() => _FinishWorkDialogState();
}

class _FinishWorkDialogState extends State<FinishWorkDialog> {
  bool busy = false, attempted = false, success = false;
  String? message;
  late final owner = FirebaseAuth.instance.currentUser?.uid;
  bool get authorized =>
      widget.authorized?.call() ??
      (owner != null && FirebaseAuth.instance.currentUser?.uid == owner);

  Future<List<String>> checkPendingHours() async {
    if (owner == null) throw StateError('Entre novamente no sistema.');
    await HoursDeliveryAccount.refresh(owner!);
    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(owner)
        .collection('projects')
        .doc(widget.requestId)
        .collection('time_logs')
        .get(const GetOptions(source: Source.server))
        .timeout(const Duration(seconds: 20));
    if (!authorized) throw StateError('Sua conta mudou. Reabra o trabalho.');
    final target = '${widget.requestId}_${widget.workId}';
    final receipts = HoursDeliveryState.read(owner);
    final pending = <String>[];
    for (final doc in snapshot.docs) {
      final data = doc.data();
      if (data['targetId'] != target) continue;
      final rawDate = data['date'];
      final date = rawDate is Timestamp
          ? rawDate.toDate()
          : DateTime.tryParse('$rawDate');
      final day = date == null
          ? '$rawDate'
          : '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
      final start = '${data['startTime'] ?? ''}',
          end = '${data['endTime'] ?? ''}';
      final receipt =
          receipts[HoursDeliveryState.identity(target, day, start, end)];
      if (receipt is Map && receipt['state'] == 'confirmed') continue;
      pending.add('$day - $start a $end');
    }
    return pending;
  }

  Future<Map<String, dynamic>> finish() async {
    final base = await EdeskIntegrationApi.currentUrl();
    final health = await EdeskIntegrationApi.call('/healthz',
        authenticated: false, baseUrl: base);
    if (health['workFinish'] != true) {
      throw StateError(
          'Atualize e reinicie a integração local v94 para finalizar trabalhos.');
    }
    final credentials = await EdeskCredentialsService().ler();
    if (!authorized) throw StateError('Sua conta mudou. Reabra o trabalho.');
    if (credentials == null)
      throw StateError('Configure o acesso ao E-Desk no seu perfil.');
    attempted = true;
    return EdeskIntegrationApi.call('/api/edesk/finalizar',
        baseUrl: base,
        timeout: const Duration(minutes: 4),
        body: {
          'enviar': true,
          'request': {
            'solicitacao': widget.requestId,
            'idTrabalho': widget.workId,
            'confirmed': true,
            'edeskCredenciais': credentials,
            'url': 'https://promob.e-desk.com.br/',
          }
        });
  }

  Future<void> send() async {
    if (busy || attempted || !authorized) return;
    setState(() {
      busy = true;
      message = null;
    });
    try {
      final pending = await (widget.pendingHours ?? checkPendingHours)();
      if (!mounted || !authorized) return;
      if (pending.isNotEmpty) {
        setState(() => message =
            'Trabalho bloqueado: existem horas sem envio confirmado ao E-Desk. Envie ou confira os apontamentos em Tarefas antes de finalizar.\n\n${pending.join('\n')}');
        return;
      }
      if (widget.sender != null) attempted = true;
      final result = await (widget.sender ?? finish)();
      final receipt = jsonDecode(result['responseBody'] as String? ?? '{}');
      if (result['confirmed'] != true ||
          receipt is! Map ||
          receipt['operation'] != 'finalizar' ||
          receipt['finished'] != true ||
          receipt['solicitacao'] != widget.requestId ||
          receipt['workId'] != widget.workId) {
        throw StateError(
            'Finalização não confirmada. Confira o trabalho no E-Desk.');
      }
      if (!mounted || !authorized) return;
      setState(() {
        success = true;
        message =
            receipt['message']?.toString() ?? 'Trabalho finalizado no E-Desk.';
      });
    } catch (error) {
      if (mounted)
        setState(() {
          message =
              '$error${attempted ? '\nConfira o E-Desk antes de repetir a operação.' : ''}';
        });
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
      canPop: !busy,
      child: AlertDialog(
        title: const Text('Finalizar trabalho no E-Desk'),
        content: SizedBox(
            width: 460,
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${widget.requestId}/${widget.workId} · ${widget.stage}',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  const Text(
                      'Finalizar somente este trabalho, seguindo Terminar → Voltar. A solicitação e os demais trabalhos permanecem abertos.'),
                  if (busy) ...[
                    const SizedBox(height: 16),
                    const LinearProgressIndicator(),
                    const SizedBox(height: 8),
                    const Text('Finalizando e conferindo o resultado…')
                  ],
                  if (message != null) ...[
                    const SizedBox(height: 16),
                    Text(message!,
                        style: TextStyle(
                            color: success
                                ? Colors.green
                                : Theme.of(context).colorScheme.error))
                  ],
                ])),
        actions: [
          TextButton(
              onPressed: busy ? null : () => Navigator.pop(context, success),
              child: Text(attempted ? 'Fechar' : 'Cancelar')),
          if (!attempted && !success)
            FilledButton.icon(
                onPressed: busy ? null : send,
                icon: const Icon(Icons.task_alt_rounded),
                label: const Text('Finalizar no E-Desk')),
        ],
      ));
}
