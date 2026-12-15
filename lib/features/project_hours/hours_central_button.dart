import 'package:flutter/material.dart';
import '../admin/account_access_controller.dart';
import 'hours_central_dialog.dart';

class HoursCentralButton extends StatelessWidget {
  const HoursCentralButton({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: AccountAccessController.instance,
      builder: (context, _) {
        final access = AccountAccessController.instance;
        if (!access.allows('projects') || !access.allows('hours')) {
          return const SizedBox.shrink();
        }
        return Tooltip(
            message: 'Visualizar todas as horas dos projetos',
            child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    animationDuration: const Duration(milliseconds: 160)),
                onPressed: () => HoursCentralDialog.show(context),
                icon: const Icon(Icons.access_time_rounded, size: 18),
                label: const Text('Central de Horas')));
      });
}
