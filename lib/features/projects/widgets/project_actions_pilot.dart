import 'project_actions_panel.dart';
import 'package:flutter/material.dart';

class ProjectActionsPilot extends StatelessWidget {
  const ProjectActionsPilot(
      {super.key,
      required this.hasFolder,
      required this.hasExcel,
      required this.onFolder,
      required this.onExcel,
      required this.onEditSpreadsheet,
      required this.onEditWork,
      required this.onChecklist,
      required this.onComment,
      required this.onEmail,
      this.onAudit,
      this.onAdv,
      this.onPluginNs,
      this.onPhases,
      this.onDocuments,
      this.onReport,
      this.onZendesk,
      this.projectId = '',
      this.client = '',
      this.serviceType = ''});
  final String projectId, client, serviceType;
  final bool hasFolder, hasExcel;
  final VoidCallback onFolder,
      onExcel,
      onEditSpreadsheet,
      onEditWork,
      onChecklist,
      onComment,
      onEmail;
  final VoidCallback? onAudit,
      onAdv,
      onPluginNs,
      onPhases,
      onDocuments,
      onReport;
  final VoidCallback? onZendesk;

  Future<void> _more(BuildContext context) async {
    final selected = await showDialog<String>(
        context: context,
        builder: (context) {
          final colors = Theme.of(context).colorScheme;
          Widget menu() => Material(
              color: colors.surface,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: colors.outlineVariant)),
              child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Padding(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                        child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text('ACESSO RÁPIDO',
                                style: TextStyle(
                                    fontSize: 10,
                                    letterSpacing: 1.2,
                                    fontWeight: FontWeight.w700,
                                    color: colors.onSurfaceVariant)))),
                    for (final item in <(String, IconData, String, bool)>[
                      (
                        'spreadsheet',
                        Icons.edit_note_rounded,
                        'Editar planilha no sistema',
                        hasExcel
                      ),
                      ('work', Icons.edit_outlined, 'Editar trabalho', true),
                      (
                        'comment',
                        Icons.chat_bubble_outline_rounded,
                        'Comentários',
                        true
                      ),
                      ('email', Icons.mail_outline_rounded, 'E-mails', true),
                    ])
                      ListTile(
                          dense: true,
                          enabled: item.$4,
                          leading: Icon(item.$2,
                              size: 19, color: item.$4 ? colors.primary : null),
                          title: Text(item.$3,
                              style: const TextStyle(fontSize: 13)),
                          onTap: item.$4
                              ? () => Navigator.pop(context, item.$1)
                              : null),
                    const Divider(),
                    ListTile(
                        dense: true,
                        selected: true,
                        selectedTileColor:
                            colors.primary.withValues(alpha: .12),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                        leading: const Icon(Icons.dashboard_outlined, size: 20),
                        title: const Text('Mais ações…')),
                  ])));
          Widget panel(double width) => ProjectActionsPanel(
                  projectId: projectId,
                  client: client,
                  serviceType: serviceType,
                  actions: [
                    if (onDocuments != null)
                      ProjectPanelAction(
                          'documents',
                          Icons.edit_calendar_outlined,
                          'Cronograma e documentos',
                          'Planejamento do projeto',
                          'Documentos e planejamento',
                          const Color(0xff77baff),
                          enabled: hasExcel),
                    if (onReport != null)
                      const ProjectPanelAction(
                          'report',
                          Icons.description_outlined,
                          'Relatório de atividades',
                          'Atendimentos e impressão',
                          'Documentos e planejamento',
                          Color(0xff77baff)),
                    ProjectPanelAction(
                        'folder',
                        Icons.folder_outlined,
                        'Abrir pasta',
                        'Arquivos vinculados',
                        'Documentos e planejamento',
                        const Color(0xffe5bf6b),
                        enabled: hasFolder),
                    ProjectPanelAction(
                        'open',
                        Icons.table_chart_outlined,
                        'Abrir planilha no Excel',
                        'Abrir planilha do projeto',
                        'Documentos e planejamento',
                        const Color(0xff56d9a7),
                        enabled: hasExcel),
                    const ProjectPanelAction(
                        'check',
                        Icons.checklist_rounded,
                        'Checklist',
                        'Controle de atividades',
                        'Documentos e planejamento',
                        Color(0xffb6a1ef)),
                    if (onAudit != null)
                      const ProjectPanelAction(
                          'audit',
                          Icons.fact_check_outlined,
                          'Conferir E-Desk',
                          'Validar fases, datas e horas',
                          'Integração E-Desk',
                          Color(0xff77cbed)),
                    if (onPhases != null)
                      const ProjectPanelAction(
                          'phases',
                          Icons.sync,
                          'Enviar fases',
                          'Revisar e sincronizar',
                          'Integração E-Desk',
                          Color(0xff57d5d0)),
                    if (onZendesk != null)
                      const ProjectPanelAction(
                          'zendesk',
                          Icons.confirmation_number_outlined,
                          'Zendesk',
                          'Abrir solicitação de suporte',
                          'Suporte e solicitações',
                          Color(0xffb6a1ef)),
                    if (onAdv != null)
                      const ProjectPanelAction(
                          'adv',
                          Icons.add_task,
                          'Trabalho para ADV',
                          'Programação · Equipe Go Live',
                          'Suporte e solicitações',
                          Color(0xff77baff)),
                    if (onPluginNs != null)
                      const ProjectPanelAction(
                          'plugin-ns',
                          Icons.vpn_key_outlined,
                          'NS de plugin',
                          'Solicitação para o cliente',
                          'Suporte e solicitações',
                          Color(0xffe5bf6b)),
                  ]);
          return Dialog(
              insetPadding: const EdgeInsets.all(16),
              backgroundColor: Colors.transparent,
              child: SizedBox(
                  width: 930,
                  child: SingleChildScrollView(
                      child: LayoutBuilder(builder: (context, c) {
                    if (c.maxWidth < 720) return panel(c.maxWidth);
                    final width = c.maxWidth - 274;
                    return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(width: 260, child: menu()),
                          const SizedBox(width: 14),
                          Expanded(child: panel(width))
                        ]);
                  }))));
        });
    if (!context.mounted) return;
    final actions = <String, VoidCallback>{
      'spreadsheet': onEditSpreadsheet,
      'work': onEditWork,
      'comment': onComment,
      'email': onEmail,
      if (onZendesk != null) 'zendesk': onZendesk!,
      if (onDocuments != null) 'documents': onDocuments!,
      if (onReport != null) 'report': onReport!,
      'folder': onFolder,
      'open': onExcel,
      'check': onChecklist,
      if (onAudit != null) 'audit': onAudit!,
      if (onAdv != null) 'adv': onAdv!,
      if (onPluginNs != null) 'plugin-ns': onPluginNs!,
      if (onPhases != null) 'phases': onPhases!
    };
    if ((selected == 'folder' && !hasFolder) ||
        (selected == 'open' && !hasExcel)) {
      return;
    }
    actions[selected]?.call();
  }

  @override
  Widget build(BuildContext context) => PopupMenuButton<String>(
      tooltip: 'Ações do projeto',
      icon: const Icon(Icons.more_horiz, size: 22),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 240, maxWidth: 320),
      onSelected: (value) {
        if (value == 'more') {
          _more(context);
          return;
        }
        final actions = {
          'spreadsheet': onEditSpreadsheet,
          'work': onEditWork,
          'comment': onComment,
          'email': onEmail
        };
        if (value == 'spreadsheet' && !hasExcel) return;
        actions[value]?.call();
      },
      itemBuilder: (_) => [
            PopupMenuItem(
                value: 'spreadsheet',
                enabled: hasExcel,
                child: _ActionMenuLabel(
                    Icons.edit_note_rounded, 'Editar planilha no sistema',
                    enabled: hasExcel)),
            const PopupMenuItem(
                value: 'work',
                child:
                    _ActionMenuLabel(Icons.edit_outlined, 'Editar trabalho')),
            const PopupMenuItem(
                value: 'comment',
                child: _ActionMenuLabel(
                    Icons.chat_bubble_outline_rounded, 'Comentários')),
            const PopupMenuItem(
                value: 'email',
                child: _ActionMenuLabel(Icons.mail_outline_rounded, 'E-mails')),
            const PopupMenuDivider(),
            const PopupMenuItem(
                value: 'more',
                child:
                    _ActionMenuLabel(Icons.dashboard_outlined, 'Mais ações…')),
          ]);
}

class _ActionMenuLabel extends StatelessWidget {
  const _ActionMenuLabel(this.icon, this.label, {this.enabled = true});
  final bool enabled;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon == Icons.add_task)
          CustomPaint(
              size: const Size.square(20),
              painter: _MenuAdvPainter(Theme.of(context).colorScheme.onSurface))
        else if (icon == Icons.mail_outline_rounded)
          CustomPaint(
              size: const Size.square(20),
              painter:
                  _MenuEmailPainter(Theme.of(context).colorScheme.onSurface))
        else
          Icon(icon,
              size: 20,
              color: enabled
                  ? Theme.of(context).colorScheme.onSurface
                  : Theme.of(context).disabledColor),
        const SizedBox(width: 12),
        Flexible(child: Text(label)),
      ]);
}

class _MenuAdvPainter extends CustomPainter {
  const _MenuAdvPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    canvas.save();
    canvas.scale(size.width / 20, size.height / 20);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(3, 2, 12, 16), const Radius.circular(2)),
        paint);
    canvas.drawLine(const Offset(6, 6), const Offset(12, 6), paint);
    canvas.drawLine(const Offset(6, 9), const Offset(10, 9), paint);
    canvas.drawCircle(const Offset(14, 14), 5, Paint()..color = color);
    final plus = Paint()
      ..color = color.computeLuminance() > .5 ? Colors.black : Colors.white
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(11.5, 14), const Offset(16.5, 14), plus);
    canvas.drawLine(const Offset(14, 11.5), const Offset(14, 16.5), plus);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MenuAdvPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _MenuEmailPainter extends CustomPainter {
  const _MenuEmailPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    final rect = Rect.fromLTWH(
        size.width * .08, size.height * .2, size.width * .84, size.height * .6);
    canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(2)), paint);
    canvas.drawPath(
        Path()
          ..moveTo(rect.left + 1, rect.top + 1)
          ..lineTo(rect.center.dx, rect.center.dy + 1)
          ..lineTo(rect.right - 1, rect.top + 1),
        paint);
  }

  @override
  bool shouldRepaint(covariant _MenuEmailPainter oldDelegate) =>
      oldDelegate.color != color;
}
