import 'dart:convert';
import '../../domain/models/project_model.dart';
import 'comment_queue.dart';

enum HolidayNoticeKind { individual, collective }

String holidayDate(DateTime? date, String placeholder) => date == null
    ? placeholder
    : '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

class HolidayNotice {
  HolidayNotice(this.kind, {this.start, this.end, this.returns});
  final HolidayNoticeKind kind;
  DateTime? start, end, returns;
  String? draft;
  List<String> get dates => [holidayDate(start, '[data de início]'),
    holidayDate(end, '[data de fim]'), holidayDate(returns, '[data de retorno]')];
  String? validate() {
    if (start == null || end == null || returns == null) return 'Preencha as três datas.';
    if (end!.isBefore(start!)) return 'O fim das férias deve ser igual ou posterior ao início.';
    if (!returns!.isAfter(end!)) return 'O retorno deve ser posterior ao fim das férias.';
    return null;
  }
  String text(String consultant) {
    final d = dates;
    if (kind == HolidayNoticeKind.individual) {
      return 'Olá!\n\nEstarei de férias entre os dias ${d[0]} e ${d[1]}, retornarei às minhas atividades em ${d[2]}.\nDurante este período, caso ocorra alguma situação que não possa aguardar meu retorno, peço que interaja nesta solicitação para que a líder deste projeto possa verificar.\n\nAtenciosamente,\n$consultant';
    }
    return 'Olá!\n\nInformamos que o time de Consultoria Promob Design entrará em férias coletivas no período de ${d[0]} a ${d[1]}.\n\nDurante esse intervalo, nossa equipe não realizará atendimentos.\n\nRetornaremos às atividades normais em ${d[2]}.\n\nDesejamos a todos boas festas!\n\nAtenciosamente,\nConsultoria Promob Design';
  }
}

/// Use only existing work IDs. Never invent a work from its position in a list.
Map<String, String> noticeWorks(ProjectModel project) {
  final result = <String, String>{};
  for (final task in project.subTasks ?? <TaskModel>[]) {
    if (RegExp(r'^[1-9]\d*$').hasMatch(task.subId.trim())) {
      result[task.subId.trim()] = task.stage;
    }
  }
  if (result.isEmpty && RegExp(r'^[1-9]\d*$').hasMatch(project.id2.trim())) {
    result[project.id2.trim()] = project.stage;
  }
  return result;
}

QueuedComment holidayComment(ProjectModel project, String work, String type, String text) {
  if (!noticeWorks(project).containsKey(work)) throw StateError('Trabalho não vinculado ao projeto.');
  final escaped = const HtmlEscape().convert(text).replaceAll('\n', '<br>');
  return QueuedComment({
    'projectId': project.id, 'client': project.client,
    'workId': work, 'workName': noticeWorks(project)[work], 'type': type,
    'text': text, 'html': '[[EDESK_HTML]]<div style="color:#000000;font-family:Arial,sans-serif">$escaped</div>',
    'delta': [{'insert': '$text\n'}], 'images': <String>[], 'percentage': null,
    'snapshot': {'comentario': text, 'tipoComentario': type, 'projetoId': project.id},
  });
}
