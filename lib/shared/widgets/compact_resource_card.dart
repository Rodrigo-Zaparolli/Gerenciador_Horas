import 'package:flutter/material.dart';
import '../../core/theme/app_appearance.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_visuals.dart';

/// Shared model layout; callers retain their existing editing and delete guards.
class CompactResourceCard extends StatelessWidget {
  const CompactResourceCard(
      {super.key,
      required this.title,
      required this.subtitle,
      required this.icon,
      required this.badge,
      required this.badgeLabel,
      required this.onOpen,
      required this.onEdit,
      required this.onDelete});
  final String title, subtitle, badge, badgeLabel;
  final IconData icon;
  final VoidCallback onOpen, onEdit, onDelete;
  @override
  Widget build(BuildContext context) {
    AppAppearance.watch(context);
    return Container(
        height: 64,
        decoration: AppVisuals.panel(radius: 14),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: onOpen,
              child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  child: Row(children: [
                    Container(
                        width: 38,
                        height: 38,
                        decoration: AppVisuals.iconTile(),
                        child: Icon(icon, color: AppPalette.accent, size: 21)),
                    const SizedBox(width: 10),
                    Expanded(
                        child: Tooltip(
                            message: '$title\n$subtitle',
                            child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                          color: AppPalette.text,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 3),
                                  Text(subtitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                          color: AppPalette.secondary,
                                          fontSize: 10)),
                                ]))),
                    const SizedBox(width: 6),
                    Container(
                        width: 44,
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        decoration: AppVisuals.iconTile(),
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                          Text(badge,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  color: AppPalette.accent,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12)),
                          Text(badgeLabel,
                              maxLines: 1,
                              style: TextStyle(
                                  color: AppPalette.secondary, fontSize: 7)),
                        ])),
                    IconButton(
                        tooltip: 'Editar',
                        constraints: const BoxConstraints.tightFor(
                            width: 30, height: 36),
                        padding: EdgeInsets.zero,
                        onPressed: onEdit,
                        icon: Icon(Icons.edit_outlined,
                            size: 17, color: AppPalette.secondary)),
                    IconButton(
                        tooltip: 'Excluir',
                        constraints: const BoxConstraints.tightFor(
                            width: 30, height: 36),
                        padding: EdgeInsets.zero,
                        onPressed: onDelete,
                        icon: Icon(Icons.delete_outline,
                            size: 17, color: AppPalette.danger)),
                  ]))),
        ));
  }
}
