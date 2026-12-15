import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../domain/models/project_model.dart';
import '../admin/account_access_controller.dart';
import 'comment_queue.dart';
import 'comment_queue_dialog.dart';
import 'comment_queue_store.dart';
import 'holiday_notice.dart';

/// Preparation only: existing queue owns confirmation, receipts and batch sends.
class HolidayNoticeDialog extends StatefulWidget {
  const HolidayNoticeDialog({super.key, required this.projects, required this.store,
    required this.consultant, required this.allowed});
  final List<ProjectModel> projects;
  final CommentQueueStore store;
  final String consultant;
  final bool Function() allowed;
  static Future<void> show(BuildContext context, List<ProjectModel> projects) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    bool allowed() => FirebaseAuth.instance.currentUser?.uid == user.uid &&
        AccountAccessController.instance.allows('comments', write: true) &&
        AccountAccessController.instance.allows('projects');
    if (!allowed()) return;
    await showDialog<void>(context: context, barrierDismissible: false,
        builder: (_) => HolidayNoticeDialog(projects: projects,
            store: FirebaseCommentQueueStore(), consultant: user.displayName ?? '', allowed: allowed));
  }
  @override
  State<HolidayNoticeDialog> createState() => _HolidayNoticeDialogState();
}

class _HolidayNoticeDialogState extends State<HolidayNoticeDialog> {
  final selected = <String>{};
  final works = <String, String>{};
  final search = TextEditingController();
  final message = TextEditingController();
  late final consultant = TextEditingController(text: widget.consultant);
  final models = {
    HolidayNoticeKind.individual: HolidayNotice(HolidayNoticeKind.individual),
    HolidayNoticeKind.collective: HolidayNotice(HolidayNoticeKind.collective,
      start: DateTime(2026,12,21), end: DateTime(2027,1,4), returns: DateTime(2027,1,5))
  };
  HolidayNoticeKind kind = HolidayNoticeKind.collective;
  String type = 'Externo', error = '';
  bool busy = false;
  String get consultantName => consultant.text.trim().isEmpty ? '[nome do consultor]' : consultant.text.trim();
  late String previousConsultant = consultantName;
  HolidayNotice get model => models[kind]!;
  bool get allowed => widget.store.authorized && widget.allowed();
  late final projects = {for (final p in widget.projects) p.id: p}.values.toList();
  @override
  void initState() { super.initState(); message.text = model.text(consultantName); }
  @override
  void dispose() { search.dispose(); message.dispose(); consultant.dispose(); super.dispose(); }

  void changeKind(HolidayNoticeKind value) {
    model.draft = message.text;
    setState(() { kind = value; message.text = model.draft ?? model.text(consultantName); error = ''; });
  }
  Future<void> date(int index) async {
    final old = model.dates;
    final value = [model.start, model.end, model.returns][index];
    final picked = await showDatePicker(context: context,
      initialDate: value ?? DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2100));
    if (picked == null || !mounted || busy) return;
    setState(() {
      if (index == 0) model.start = picked;
      if (index == 1) {
        model.end = picked;
        model.returns = DateTime(picked.year, picked.month, picked.day + 1);
      }
      if (index == 2) model.returns = picked;
      // Protect equal dates while retaining all other manual text edits.
      var text = message.text;
      for (var i = 0; i < 3; i++) { text = text.replaceFirst(old[i], '__NOTICE_DATE_${i}__'); }
      for (var i = 0; i < 3; i++) { text = text.replaceFirst('__NOTICE_DATE_${i}__', model.dates[i]); }
      message.text = text; error = '';
    });
  }

  Future<void> prepare() async {
    if (busy || !allowed) return;
    final failure = model.validate();
    if (failure != null || message.text.trim().isEmpty || selected.isEmpty ||
        (kind == HolidayNoticeKind.individual && consultant.text.trim().isEmpty)) {
      setState(() => error = failure ?? 'Selecione projetos e confira a mensagem e o nome do consultor.');
      return;
    }
    final comments = <QueuedComment>[];
    try {
      for (final project in projects.where((p) => selected.contains(p.id))) {
        comments.add(holidayComment(project, works[project.id]!, type, message.text.trim()));
      }
    } catch (e) { setState(() => error = '$e'); return; }
    final confirm = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Conferir comunicado'),
      content: SizedBox(width: 620, child: SingleChildScrollView(child: Column(
        mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${comments.length} solicitações · Comentário $type'), const SizedBox(height: 12),
          for (final c in comments) Text('${c.projectId} · ${c.client}'),
          const Divider(), SelectableText(message.text), const SizedBox(height: 12),
          const Text('Os comentários serão preparados na fila. O envio ao E-Desk será confirmado pela fila.'),
        ]))),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Voltar e editar')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Adicionar à fila'))]));
    if (confirm != true || !mounted || !allowed) return;
    setState(() { busy = true; error = ''; });
    var added = 0, existing = 0;
    try {
      for (final comment in comments) {
        if (!allowed) throw StateError('A conta ou as permissões mudaram. Abra novamente.');
        if (await widget.store.enqueue(comment)) { added++; } else { existing++; }
      }
      if (!mounted || !allowed) return;
      setState(() => error = '$added comentários adicionados à fila. $existing já estavam preparados ou enviados.');
      final open = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
        title: const Text('Comunicado preparado'), content: Text(error), actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Fechar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Abrir fila de comentários'))]));
      if (open == true && mounted && allowed) {
        final screenContext = Navigator.of(context).context;
        Navigator.pop(context);
        // Use the screen context, outside the route being closed.
        if (screenContext.mounted) await CommentQueueDialog.show(screenContext);
      }
    } catch (e) { if (mounted) setState(() => error = '$added preparados. Falha: $e. Os textos continuam aqui; repetir a preparação não duplica os itens.'); }
    finally { if (mounted) setState(() => busy = false); }
  }

  Widget projectList() {
    final query = search.text.trim().toLowerCase();
    final visible = projects.where((p) => '${p.id} ${p.client}'.toLowerCase().contains(query)).toList();
    final eligible = visible.where((p) => RegExp(r'^\d+$').hasMatch(p.id) && noticeWorks(p).isNotEmpty).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Text('1. Selecionar projetos', style: TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 12), TextField(controller: search, onChanged: (_) => setState(() {}),
        decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'ID ou cliente')),
      CheckboxListTile(dense: true, contentPadding: EdgeInsets.zero, controlAffinity: ListTileControlAffinity.leading,
        title: Text('Selecionar todos da busca (${eligible.length})'),
        value: eligible.isNotEmpty && eligible.every((p) => selected.contains(p.id)),
        onChanged: busy ? null : (v) => setState(() { for (final p in eligible) {
          if (v == true) { selected.add(p.id); works.putIfAbsent(p.id, () => noticeWorks(p).keys.first); }
          else { selected.remove(p.id); }
        }})),
      Expanded(child: ListView.builder(itemCount: visible.length, itemBuilder: (_, i) {
        final p = visible[i], choices = noticeWorks(p);
        final valid = RegExp(r'^\d+$').hasMatch(p.id) && choices.isNotEmpty;
        return Card(child: Column(mainAxisSize: MainAxisSize.min, children: [
          CheckboxListTile(dense: true, controlAffinity: ListTileControlAffinity.leading,
            title: Text('${p.id} · ${p.client}'),
            subtitle: Text(valid ? p.serviceType : 'Sem trabalho E-Desk vinculado: confira a importação.'),
            value: selected.contains(p.id), onChanged: !valid || busy ? null : (v) => setState(() {
              if (v == true) { selected.add(p.id); works.putIfAbsent(p.id, () => choices.keys.first); }
              else { selected.remove(p.id); }
            })),

        ]));
      })),
      const Text('Um comentário por solicitação.', style: TextStyle(fontSize: 12)),
    ]);
  }

  Widget editor() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    Wrap(spacing: 12, runSpacing: 8, children: [
      SizedBox(width: 250, child: DropdownButtonFormField<HolidayNoticeKind>(initialValue: kind, isExpanded: true,
        decoration: const InputDecoration(labelText: 'Modelo'),
        items: const [DropdownMenuItem(value: HolidayNoticeKind.collective, child: Text('Férias coletivas')),
          DropdownMenuItem(value: HolidayNoticeKind.individual, child: Text('Férias individuais'))],
        onChanged: busy ? null : (v) => changeKind(v!))),
      SizedBox(width: 150, child: DropdownButtonFormField<String>(initialValue: type,
        decoration: const InputDecoration(labelText: 'Comentário'),
        items: const [DropdownMenuItem(value:'Externo', child: Text('Externo')),DropdownMenuItem(value:'Interno', child: Text('Interno'))],
        onChanged: busy ? null : (v) => setState(() => type = v!))),
    ]),
    if (kind == HolidayNoticeKind.individual) Padding(padding: const EdgeInsets.only(top: 12),
      child: TextField(controller: consultant, enabled: !busy,
        decoration: const InputDecoration(labelText: 'Nome do consultor'),
        onChanged: (_) {
          if (message.text.endsWith(previousConsultant)) {
            message.text = message.text.substring(0, message.text.length - previousConsultant.length) + consultantName;
          }
          previousConsultant = consultantName;
        })),
    const SizedBox(height: 12),
    Wrap(spacing: 8, runSpacing: 8, children: [for (var i = 0; i < 3; i++) OutlinedButton.icon(
      onPressed: busy ? null : () => date(i), icon: const Icon(Icons.calendar_today_outlined, size: 16),
      label: Text('${['Início','Fim','Retorno'][i]}: ${model.dates[i]}'))]),
    const SizedBox(height: 12),
    Expanded(child: TextField(controller: message, enabled: !busy, expands: true, maxLines: null,
      textAlignVertical: TextAlignVertical.top,
      decoration: const InputDecoration(labelText: 'Mensagem — editável', alignLabelWithHint: true, border: OutlineInputBorder()))),
  ]);

  @override
  Widget build(BuildContext context) => PopScope(canPop: !busy, child: Dialog(
    insetPadding: const EdgeInsets.all(18), child: SizedBox(width: 1200, height: 720,
      child: Padding(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [const Icon(Icons.campaign_outlined), const SizedBox(width: 12),
          const Expanded(child: Text('Comunicado em lote', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
          IconButton(onPressed: busy ? null : () => Navigator.pop(context), icon: const Icon(Icons.close))]),
        const Text('Escolha os projetos e prepare a mensagem. Nenhum envio acontece nesta tela.'),
        const SizedBox(height: 18), Expanded(child: LayoutBuilder(builder: (_, c) => c.maxWidth >= 800
          ? Row(children: [SizedBox(width: 350, child: projectList()), const VerticalDivider(width: 32), Expanded(child: editor())])
          : ListView(children: [SizedBox(height: 300, child: projectList()), const SizedBox(height:16), SizedBox(height:500, child:editor())]))),
        if (error.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text(error)),
        const Divider(), Wrap(alignment: WrapAlignment.end, spacing: 12, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center,
          children: [Text('${selected.length} projetos selecionados'),
            TextButton(onPressed: busy ? null : () => setState(() => message.text = model.text(consultantName)), child: const Text('Restaurar modelo')),
            FilledButton.icon(onPressed: busy || !allowed ? null : prepare,
              icon: busy ? const SizedBox(width:16,height:16,child:CircularProgressIndicator(strokeWidth:2)) : const Icon(Icons.playlist_add),
              label: Text(busy ? 'Preparando…' : 'Conferir comunicado'))]),
      ])))));
}
