import 'package:flutter/material.dart';
import '../../domain/models/project_model.dart';
import '../../domain/models/dashboard_models.dart';
import '../../domain/models/work_duration.dart';
import 'jarvis_request.dart';

Future<void> reviewJarvisRequest(BuildContext context, JarvisRequest request, {
  required List<ProjectModel> projects,
  required bool Function() accountCurrent,
  required Future<void> Function(ProjectModel, TimeLog) saveHours,
  required void Function(ProjectModel, String) openComment,
  required Future<void> Function(ProjectModel) openEmail,
}) async {
  if (!accountCurrent() || !context.mounted) return;
  final pageContext = context;
  final matches = projects.where((p) => p.id == request.project || p.id2 == request.project || p.client.toLowerCase() == request.project.toLowerCase()).toList();
  ProjectModel? selected = matches.length == 1 ? matches.single : null;
  String? taskId;
  final start = TextEditingController(text:request.start);
  final end = TextEditingController(text:request.end);
  final date = TextEditingController(text:request.date);
  final body = TextEditingController(text:request.body);
  final form = GlobalKey<FormState>();
  var busy = false;
  var error = '';
  final isHours = request.action == 'hours';
  // Stable ID makes a retry update the same record after an uncertain timeout.
  final logId = 'jarvis_${request.id}';
  ProjectModel? accepted;
  var acceptedBody = '';
  try {
    final route = DialogRoute<void>(context:context, barrierDismissible:false, builder:(dialogContext) => StatefulBuilder(builder:(context,setState) {
      Future<void> submit() async {
        if (busy || !form.currentState!.validate()) return;
        if (!accountCurrent()) {setState(() => error='A conta mudou. Feche e faça o pedido novamente.');return;}
        final project = selected!;
        if (!isHours) {
          accepted = project; acceptedBody = body.text.trim();
          Navigator.of(context).pop();return;
        }
        final parts = date.text.split('/').map(int.parse).toList();
        final day = DateTime(parts[2],parts[1],parts[0]);
        final minutes = WorkDuration.clock(end.text)! - WorkDuration.clock(start.text)!;
        final tasks = project.subTasks?.where((t) => t.subId == taskId).toList() ?? <TaskModel>[];
        final task = tasks.isEmpty ? null : tasks.single;
        final log = TimeLog(id:logId, targetId:task == null ? project.id : '${project.id}_${task.subId}',
          projectId:project.id, projectName:project.client, taskName:task?.stage ?? project.task,
          typeHs:task?.hourType ?? project.hourType, date:day, startTime:start.text,
          endTime:end.text, durationFormatted:WorkDuration.format(minutes), durationMinutes:minutes,
          isRegistered:true, hours:minutes/60, description:body.text.trim());
        setState(() {busy=true;error='';});
        try {
          await saveHours(project, log);
          if (!context.mounted) return;
          Navigator.of(context).pop();
          if(pageContext.mounted && accountCurrent()) {
            ScaffoldMessenger.of(pageContext).showSnackBar(const SnackBar(content:Text('Horas registradas no Gerenciador. O envio ao E-Desk continua separado.')));
          }
        } catch (_) {
          if (context.mounted) setState(() {busy=false;error='Não foi possível confirmar o registro. Confira sua conexão e tente novamente; o identificador do registro é mantido.';});
        }
      }
      return PopScope(canPop:!busy, child:AlertDialog(title:Text(isHours ? 'JARVIS — conferir registro de horas' : request.action == 'comment' ? 'JARVIS — preparar comentário' : 'JARVIS — preparar e-mail'),
        content:SizedBox(width:560, child:SingleChildScrollView(child:Form(key:form, child:Column(mainAxisSize:MainAxisSize.min, children:[
          Text(isHours ? 'Os dados serão salvos somente ao clicar em Registrar horas. O envio ao E-Desk é uma etapa separada.' : request.action == 'email' ? 'O fluxo atual prepara um arquivo .eml para revisão no Outlook. Esta ação não envia e-mail.' : 'O editor existente será aberto com o texto para você conferir e enviar.'),
          DropdownButtonFormField<ProjectModel>(initialValue:selected, isExpanded:true,
            decoration:const InputDecoration(labelText:'Projeto'),
            items:projects.map((p) => DropdownMenuItem(value:p,child:Text('${p.id2} — ${p.client}',overflow:TextOverflow.ellipsis))).toList(),
            onChanged:busy ? null : (p) => setState(() {selected=p;taskId=null;}),validator:(p) => p == null ? 'Selecione o projeto correto.' : null),
          if (isHours && (selected?.subTasks?.isNotEmpty ?? false)) DropdownButtonFormField<String>(initialValue:taskId,
            decoration:const InputDecoration(labelText:'Trabalho / tarefa'),
            items:selected!.subTasks!.map((t) => DropdownMenuItem(value:t.subId,child:Text('${t.subId} — ${t.stage}'))).toList(),
            onChanged:busy ? null : (v) => setState(() => taskId=v),validator:(v) => v == null ? 'Selecione o trabalho.' : null),
          if (isHours) ...[
            TextFormField(controller:date,enabled:!busy,decoration:const InputDecoration(labelText:'Data (dd/mm/aaaa)'),validator:(v) {
              final match=RegExp(r'^(\d{2})/(\d{2})/(\d{4})$').firstMatch(v ?? '');
              if(match==null)return 'Informe uma data válida.';
              final d=int.parse(match[1]!),m=int.parse(match[2]!),y=int.parse(match[3]!);final parsed=DateTime(y,m,d);
              return parsed.day==d && parsed.month==m && y>=2000 && y<=2100 ? null : 'Data inválida.';
            }),
            TextFormField(controller:start,enabled:!busy,decoration:const InputDecoration(labelText:'Início (09:00)'),validator:(v) => WorkDuration.clock(v ?? '')==null ? 'Horário inválido.' : null),
            TextFormField(controller:end,enabled:!busy,decoration:const InputDecoration(labelText:'Fim (11:00)'),validator:(v) {final a=WorkDuration.clock(start.text),b=WorkDuration.clock(v ?? '');return a==null || b==null || b<=a ? 'O fim deve ser depois do início, no mesmo dia.' : null;}),
          ],
          if(request.action!='email') TextFormField(controller:body,enabled:!busy,minLines:3,maxLines:6,maxLength:3000,decoration:InputDecoration(labelText:isHours ? 'Descrição' : 'Comentário')),
          if(error.isNotEmpty) Text(error),
        ])))),
        actions:[TextButton(onPressed:busy ? null : () => Navigator.of(context).pop(),child:const Text('Cancelar')),
          FilledButton(onPressed:busy ? null : submit,child:Text(busy ? 'Salvando…' : isHours ? 'Registrar horas' : 'Continuar'))]));
    }));
    await Navigator.of(context).push(route);
    await route.completed;
    if(accepted!=null && context.mounted && accountCurrent()) {
      if(request.action=='comment') {openComment(accepted!,acceptedBody);}
      else {await openEmail(accepted!);}
    }
  } finally {start.dispose();end.dispose();date.dispose();body.dispose();}
}
