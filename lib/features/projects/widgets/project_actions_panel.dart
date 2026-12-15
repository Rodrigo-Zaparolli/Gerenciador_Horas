import 'package:flutter/material.dart';

/// Presentation only. The owning menu resolves callbacks after this route closes.
class ProjectPanelAction {
  const ProjectPanelAction(
      this.id, this.icon, this.title, this.description, this.group, this.tone,
      {this.enabled = true});
  final String id, title, description, group;
  final IconData icon;
  final Color tone;
  final bool enabled;
}

class ProjectActionsPanel extends StatefulWidget {
  const ProjectActionsPanel(
      {super.key,
      required this.projectId,
      required this.client,
      required this.serviceType,
      required this.actions});
  final String projectId, client, serviceType;
  final List<ProjectPanelAction> actions;
  @override
  State<ProjectActionsPanel> createState() => _ProjectActionsPanelState();
}

class _ProjectActionsPanelState extends State<ProjectActionsPanel> {
  String query = '';
  String normalize(String text) => text
      .toLowerCase()
      .replaceAll('ç', 'c')
      .replaceAll('ã', 'a')
      .replaceAll('á', 'a')
      .replaceAll('â', 'a')
      .replaceAll('é', 'e')
      .replaceAll('ê', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('õ', 'o')
      .replaceAll('ú', 'u');

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final items = widget.actions
        .where((a) => normalize('${a.title} ${a.description} ${a.group}')
            .contains(normalize(query.trim())))
        .toList();
    final groups = items.map((a) => a.group).toSet();
    return Material(
        color: c.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: c.primary.withValues(alpha: .4))),
        child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                            gradient: LinearGradient(colors: [
                              c.primary.withValues(alpha: .05),
                              c.primary.withValues(alpha: .2)
                            ]),
                            border: Border.all(
                                color: c.primary.withValues(alpha: .4)),
                            borderRadius: BorderRadius.circular(13)),
                        child: Icon(Icons.dashboard_outlined,
                            color: c.primary, size: 23)),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text('GERENCIADOR DE HORAS / PRO',
                              style: TextStyle(
                                  fontSize: 9,
                                  letterSpacing: 1.4,
                                  fontWeight: FontWeight.w600,
                                  color: c.onSurfaceVariant)),
                          const SizedBox(height: 3),
                          const Text('Ações do projeto',
                              style: TextStyle(
                                  fontSize: 21, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 4),
                          Text('Central de operações e ferramentas',
                              style: TextStyle(
                                  fontSize: 11, color: c.onSurfaceVariant)),
                        ])),
                    IconButton(
                        tooltip: 'Fechar painel',
                        visualDensity: VisualDensity.compact,
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close, size: 20)),
                  ]),
                  const SizedBox(height: 14),
                  Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                          gradient: LinearGradient(colors: [
                            c.primary.withValues(alpha: .13),
                            c.primary.withValues(alpha: .03)
                          ]),
                          border: Border.all(
                              color: c.primary.withValues(alpha: .25)),
                          borderRadius: BorderRadius.circular(12)),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Solicitação ${widget.projectId}',
                                style: TextStyle(
                                    color: c.primary,
                                    fontSize: 11,
                                    letterSpacing: .8,
                                    fontWeight: FontWeight.w700)),
                            if (widget.client.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(widget.client,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700))
                            ],
                            if (widget.serviceType.isNotEmpty) ...[
                              const SizedBox(height: 5),
                              Text(widget.serviceType,
                                  style: TextStyle(
                                      color: c.onSurfaceVariant, fontSize: 11))
                            ],
                          ])),
                  const SizedBox(height: 12),
                  TextField(
                      onChanged: (value) => setState(() => query = value),
                      decoration: InputDecoration(
                          hintText: 'Localizar uma ação…',
                          isDense: true,
                          prefixIcon: const Icon(Icons.search, size: 19),
                          suffixIcon: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              child: Center(
                                  widthFactor: 1,
                                  child: Text(
                                      '${items.length} ${items.length == 1 ? 'ação' : 'ações'}',
                                      style: TextStyle(
                                          fontSize: 11,
                                          color: c.onSurfaceVariant)))),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10)))),
                  if (items.isEmpty)
                    Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text('Nenhuma ação encontrada.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: c.onSurfaceVariant))),
                  for (final group in groups) ...[
                    Padding(
                        padding: const EdgeInsets.only(top: 16, bottom: 9),
                        child: Row(children: [
                          Flexible(
                              child: Text(group.toUpperCase(),
                                  style: TextStyle(
                                      fontSize: 9,
                                      letterSpacing: 1.3,
                                      fontWeight: FontWeight.w700,
                                      color: c.onSurfaceVariant))),
                          const SizedBox(width: 12),
                          Expanded(
                              child:
                                  Divider(color: c.outlineVariant, height: 1)),
                        ])),
                    LayoutBuilder(builder: (context, bounds) {
                      final columns = bounds.maxWidth < 340 ? 1 : 2;
                      return Wrap(spacing: 10, runSpacing: 10, children: [
                        for (final action
                            in items.where((a) => a.group == group))
                          SizedBox(
                              width: (bounds.maxWidth - (columns - 1) * 10) /
                                  columns,
                              child: _PanelTile(action: action)),
                      ]);
                    }),
                  ],
                ])));
  }
}

class _PanelTile extends StatefulWidget {
  const _PanelTile({required this.action});
  final ProjectPanelAction action;
  @override
  State<_PanelTile> createState() => _PanelTileState();
}

class _PanelTileState extends State<_PanelTile> {
  bool hovered = false;
  @override
  Widget build(BuildContext context) {
    final a = widget.action;
    final c = Theme.of(context).colorScheme;
    // Adjust semantic accents for light themes while keeping disabled state clear.
    final tone = !a.enabled
        ? Theme.of(context).disabledColor
        : c.brightness == Brightness.light
            ? Color.lerp(a.tone, Colors.black, .28)!
            : a.tone;
    return Tooltip(
        message: a.description,
        child: Material(
            color: hovered
                ? c.primary.withValues(alpha: .08)
                : c.surfaceContainerLow,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
                side: BorderSide(
                    color: hovered
                        ? c.primary.withValues(alpha: .65)
                        : c.outlineVariant)),
            child: InkWell(
                borderRadius: BorderRadius.circular(11),
                onHover: (value) =>
                    setState(() => hovered = a.enabled && value),
                onTap: a.enabled ? () => Navigator.pop(context, a.id) : null,
                child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 68),
                    child: Padding(
                        padding: const EdgeInsets.all(11),
                        child: Row(children: [
                          Container(
                              width: 35,
                              height: 35,
                              decoration: BoxDecoration(
                                  color: tone.withValues(alpha: .12),
                                  border: Border.all(
                                      color: tone.withValues(alpha: .3)),
                                  borderRadius: BorderRadius.circular(10)),
                              child: Icon(a.icon, color: tone, size: 20)),
                          const SizedBox(width: 10),
                          Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                Text(a.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: a.enabled ? c.onSurface : tone)),
                                const SizedBox(height: 4),
                                Text(a.description,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        fontSize: 10,
                                        color: a.enabled
                                            ? c.onSurfaceVariant
                                            : tone)),
                              ])),
                          const SizedBox(width: 4),
                          Icon(Icons.chevron_right,
                              size: 15,
                              color: hovered
                                  ? c.primary
                                  : c.onSurfaceVariant.withValues(alpha: .6)),
                        ]))))));
  }
}
