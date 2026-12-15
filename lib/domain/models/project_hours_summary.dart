import 'dashboard_models.dart';
import 'project_model.dart';
import 'work_duration.dart';

/// Display-only totals. Historical work IDs are never rewritten or reassigned
/// in storage or in E-Desk. A removed work can contribute to a current stage
/// only when its saved name identifies exactly one current stage.
class ProjectHoursSummary {
  ProjectHoursSummary._(
      this.totalMinutes, this._taskMinutes, this.unassignedMinutes);
  final int totalMinutes;
  final Map<String, int> _taskMinutes;
  final int unassignedMinutes;
  int minutesForTask(String subId) => _taskMinutes[subId.trim()] ?? 0;

  static bool belongsTo(TimeLog log, String projectId) {
    final id = projectId.trim();
    if (id.isEmpty) return false;
    final savedProject = log.projectId?.trim() ?? '';
    if (savedProject.isNotEmpty) return savedProject == id;
    final target = log.targetId.trim();
    return target == id || target.startsWith('${id}_');
  }

  factory ProjectHoursSummary.calculate(
      ProjectModel project, Iterable<TimeLog> logs) {
    final id = project.id.trim();
    final resolve = taskResolver(project);
    final taskMinutes = <String, int>{};
    var total = 0, unassigned = 0;
    for (final log in logs) {
      if (!belongsTo(log, id)) continue;
      final minutes = WorkDuration.minutes(log);
      total += minutes;
      final taskId = resolve(log);
      if (taskId == null) {
        unassigned += minutes;
      } else {
        taskMinutes[taskId] = (taskMinutes[taskId] ?? 0) + minutes;
      }
    }
    return ProjectHoursSummary._(
        total, Map.unmodifiable(taskMinutes), unassigned);
  }

  /// Shared, read-only resolver for dashboards and analytical views.
  static String? Function(TimeLog) taskResolver(ProjectModel project) {
    final id = project.id.trim();
    final tasks = project.subTasks ?? <TaskModel>[];
    final currentIds = tasks.map((t) => t.subId.trim()).toSet();
    final names = <String, Set<String>>{};
    for (final task in tasks) {
      final name = _name(task.stage);
      if (name.isNotEmpty)
        names.putIfAbsent(name, () => {}).add(task.subId.trim());
    }
    return (log) {
      if (!belongsTo(log, id)) return null;
      final target = log.targetId.trim();
      final number =
          target.startsWith('${id}_') ? target.substring(id.length + 1) : '';
      String? taskId;
      if (currentIds.contains(number)) {
        // A real current work number always wins over a mutable display name.
        taskId = number;
      } else if (number.isNotEmpty) {
        final candidates = names[_name(log.taskName ?? '')];
        if (candidates?.length == 1) taskId = candidates!.single;
      }
      return taskId;
    };
  }

  static String _name(String text) =>
      text.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
}
