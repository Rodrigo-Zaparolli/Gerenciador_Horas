import 'package:flutter/material.dart';

/// Theme-aware surfaces shared by the administrative views.
class AdminPanel extends StatelessWidget {
  const AdminPanel(
      {super.key,
      required this.title,
      required this.child,
      this.icon = Icons.insights_outlined});
  final String title;
  final Widget child;
  final IconData icon;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  colors.primary.withValues(alpha: .10),
                  colors.surface
                ]),
            border: Border.all(color: colors.primary.withValues(alpha: .35)),
            borderRadius: BorderRadius.circular(16)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, size: 21, color: colors.primary),
            const SizedBox(width: 10),
            Expanded(
                child: Text(title,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700)))
          ]),
          const SizedBox(height: 12),
          child
        ]));
  }
}

class AdminMetric extends StatelessWidget {
  const AdminMetric(
      {super.key,
      required this.label,
      required this.value,
      required this.icon,
      required this.color,
      this.explanation});
  final String label, value;
  final String? explanation;
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) => Material(
      color: Colors.transparent,
      child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: explanation == null
              ? null
              : () => showDialog<void>(
                    context: context,
                    builder: (dialogContext) => AlertDialog(
                      title: Text(label),
                      content: SingleChildScrollView(
                          child: Text('Valor exibido: $value\n\n$explanation')),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(dialogContext),
                            child: const Text('Entendi'))
                      ],
                    ),
                  ),
          child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                  color: color.withValues(alpha: .09),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: color.withValues(alpha: .55))),
              child: Row(children: [
                Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                        color: color.withValues(alpha: .15),
                        borderRadius: BorderRadius.circular(12)),
                    child: Icon(icon, color: color, size: 25)),
                const SizedBox(width: 12),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(label, style: const TextStyle(fontSize: 12)),
                      Text(value,
                          style: const TextStyle(
                              fontSize: 26, fontWeight: FontWeight.bold))
                    ]))
              ]))));
}
