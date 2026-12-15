import 'project_model.dart';

enum DeadlineState { late, today, soon, future, done, none }

class ProjectDeadline {
  const ProjectDeadline(this.project, this.task, {this.archived = false});
  final ProjectModel project;
  final TaskModel? task;
  final bool archived;
  String get stage => task?.stage ?? project.stage;
  DateTime get start => task?.planStart ?? task?.startDate ?? project.startDate;
  DateTime? get end => task?.planEnd;
  String get key => '${project.id}/${task?.subId ?? "project"}';
  bool get completed =>
      archived || (task?.status ?? project.status) == 'TRAB_FIM';
  int? days(DateTime now) => end == null
      ? null
      : DateTime.utc(end!.year, end!.month, end!.day)
          .difference(DateTime.utc(now.year, now.month, now.day))
          .inDays;
  DeadlineState state(DateTime now) {
    if (completed) return DeadlineState.done;
    final remaining = days(now);
    if (remaining == null) return DeadlineState.none;
    if (remaining < 0) return DeadlineState.late;
    if (remaining == 0) return DeadlineState.today;
    return remaining <= 7 ? DeadlineState.soon : DeadlineState.future;
  }
}

List<ProjectDeadline> projectDeadlines(List<ProjectModel> projects,
        {Set<String> archived = const {}}) =>
    [
      for (final project in projects)
        if (project.subTasks?.isNotEmpty ?? false)
          for (final task in project.subTasks!)
            ProjectDeadline(project, task,
                archived: archived.contains(project.id))
        else
          ProjectDeadline(project, null,
              archived: archived.contains(project.id)),
    ];
