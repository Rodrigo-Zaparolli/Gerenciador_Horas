import 'package:flutter/material.dart';
import '../../data/services/hours_delivery_state.dart';
import '../../data/services/hours_delivery_account.dart';

/// Receipts remain visible regardless of the selected day and filters.
/// This widget never retries an uncertain delivery.
class PendingHoursBanner extends StatelessWidget {
  const PendingHoursBanner(
      {super.key, required this.uid, required this.onDay, this.onRecover});
  final String? uid;
  final ValueChanged<DateTime> onDay;
  final VoidCallback? onRecover;
  static String duration(int minutes) =>
      '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
      valueListenable: HoursDeliveryState.revision,
      builder: (context, _, child) {
        final entries = HoursDeliveryState.pending(uid);
        if (entries.isEmpty) {
          if (onRecover == null) return const SizedBox.shrink();
          return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ValueListenableBuilder<String?>(
                    valueListenable: HoursDeliveryAccount.error,
                    builder: (context, error, child) => error == null
                        ? const SizedBox.shrink()
                        : Text(error,
                            style: TextStyle(
                                color: Theme.of(context).colorScheme.error))),
                TextButton.icon(
                    onPressed: onRecover,
                    icon: const Icon(Icons.manage_search_outlined),
                    label:
                        const Text('Conferir horas sem comprovante de envio'))
              ]);
        }
        final minutes = entries.fold<int>(
            0, (sum, item) => sum + ((item['minutes'] as num?)?.round() ?? 0));
        final color = Theme.of(context).colorScheme.error;
        return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: color.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(10),
              child: ListTile(
                  dense: true,
                  leading: Icon(Icons.cloud_off_outlined, color: color),
                  title: Text(
                      'Envios pendentes: ${entries.length} apontamentos · ${duration(minutes)}',
                      style:
                          TextStyle(color: color, fontWeight: FontWeight.bold)),
                  subtitle: ValueListenableBuilder<String?>(
                      valueListenable: HoursDeliveryAccount.error,
                      builder: (context, error, child) => Text(error ??
                          'Continuam pendentes até a confirmação no E-Desk.')),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (onRecover != null)
                      IconButton(
                          onPressed: onRecover,
                          tooltip: 'Conferir horas sem comprovante',
                          icon: const Icon(Icons.manage_search_outlined)),
                    const Icon(Icons.chevron_right)
                  ]),
                  onTap: () => showDialog<void>(
                      context: context,
                      builder: (dialogContext) => AlertDialog(
                              title: const Text('Horas pendentes de envio'),
                              content: SizedBox(
                                  width: 650,
                                  child: ListView(shrinkWrap: true, children: [
                                    const Text(
                                        'Sem confirmação: confira o E-Desk antes de reenviar, para evitar duplicidade.'),
                                    for (final item in entries)
                                      ListTile(
                                          title: Text(
                                              '${item['target'].toString().replaceFirst('_', '/')} · ${item['task']}'),
                                          subtitle: Text(
                                              '${item['client']}\n${item['date']} · ${item['start']}–${item['end']} · ${duration((item['minutes'] as num?)?.round() ?? 0)}\n${item['state'] == 'not_sent' ? 'Não enviado' : 'Sem confirmação'}'),
                                          trailing: IconButton(
                                            tooltip:
                                                'Cadastrado diretamente no E-Desk',
                                            icon: const Icon(
                                                Icons.fact_check_outlined),
                                            onPressed: uid == null
                                                ? null
                                                : () async {
                                                    final confirmed =
                                                        await showDialog<bool>(
                                                            context:
                                                                dialogContext,
                                                            builder:
                                                                (confirmationContext) =>
                                                                    AlertDialog(
                                                                      title: const Text(
                                                                          'Cadastrado no E-Desk?'),
                                                                      content: Text(
                                                                          '${item['target'].toString().replaceFirst('_', '/')} ? ${item['task']}\n'
                                                                          '${item['date']} ? ${item['start']}?${item['end']}\n\n'
                                                                          'Confirme somente se este apontamento ja foi cadastrado diretamente no E-Desk. '
                                                                          'O aviso sera retirado sem enviar horas ou alterar os totais. '
                                                                          'Esta confirmacao sera sincronizada com sua conta.'),
                                                                      actions: [
                                                                        TextButton(
                                                                            onPressed: () => Navigator.pop(confirmationContext,
                                                                                false),
                                                                            child:
                                                                                const Text('Cancelar')),
                                                                        FilledButton(
                                                                            onPressed: () => Navigator.pop(confirmationContext,
                                                                                true),
                                                                            child:
                                                                                const Text('Confirmar cadastro')),
                                                                      ],
                                                                    ));
                                                    if (confirmed != true ||
                                                        !dialogContext
                                                            .mounted) {
                                                      return;
                                                    }
                                                    if (HoursDeliveryState
                                                            .persist ==
                                                        null) {
                                                      HoursDeliveryState
                                                          .markRegisteredExternally(
                                                              uid!, item);
                                                    } else {
                                                      try {
                                                        await HoursDeliveryState
                                                            .confirmExternalAccount(
                                                                uid!, item);
                                                      } catch (_) {
                                                        return;
                                                      }
                                                    }
                                                    if (!dialogContext.mounted)
                                                      return;
                                                    Navigator.pop(
                                                        dialogContext);
                                                  },
                                          ),
                                          onTap: () {
                                            final parts =
                                                '${item['date']}'.split('/');
                                            if (parts.length != 3) return;
                                            final day = int.tryParse(parts[0]),
                                                month = int.tryParse(parts[1]),
                                                year = int.tryParse(parts[2]);
                                            if (day == null ||
                                                month == null ||
                                                year == null) {
                                              return;
                                            }
                                            Navigator.pop(dialogContext);
                                            onDay(DateTime(year, month, day));
                                          }),
                                  ])),
                              actions: [
                                TextButton(
                                    onPressed: () =>
                                        Navigator.pop(dialogContext),
                                    child: const Text('Fechar'))
                              ]))),
            ));
      });
}
