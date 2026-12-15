import '../../domain/models/dashboard_models.dart';
import '../../domain/models/project_model.dart';
import '../../domain/models/project_hours_summary.dart';
import '../../domain/models/work_duration.dart';

/// Read-only view models: no writes and no invented phase/WorkItem hierarchy.
class HoursProject {
  const HoursProject(this.project, {this.archived = false});
  final ProjectModel project;
  final bool archived;
}

class HoursSnapshot {
  HoursSnapshot(this.projects, Iterable<TimeLog> source,
      {this.warnings = const [],
      this.operations = const [],
      DateTime? loadedAt})
      : loadedAt = loadedAt ?? DateTime.now() {
    final unique = <String, TimeLog>{};
    for (final log in source) {
      // IDs are unique within a project, not across the user's projects.
      unique.putIfAbsent('${log.projectId}/${log.id}', () => log);
    }
    logs = List.unmodifiable(unique.values);
  }
  final List<HoursProject> projects;
  late final List<TimeLog> logs;
  final List<String> warnings;
  final List<Map<String, dynamic>> operations;
  final DateTime loadedAt;
}

class HoursFilter {
  String search = '',
      lifecycle = 'all',
      balance = 'all',
      registration = 'registered';
  String? project, client, work, phase, workItem;
  DateTime? start, end;

  bool acceptsLog(TimeLog log) {
    final day = DateTime(log.date.year, log.date.month, log.date.day);
    return (start == null || !day.isBefore(start!)) &&
        (end == null || !day.isAfter(end!)) &&
        (registration == 'all' ||
            log.isRegistered == (registration == 'registered')) &&
        (workItem == null || log.targetId == workItem);
  }
}

class HoursRow {
  HoursRow(this.source, this.logs, this.matchedTasks,
      {bool useWorkBudget = false}) {
    final p = source.project;
    // The project estimate is authoritative; never add parent + child estimates.
    planned = useWorkBudget
        ? matchedTasks.fold<int>(
            0, (n, t) => n + (WorkDuration.parse(t.estimatedHours) ?? 0))
        : (WorkDuration.parse(p.estimatedHours) ?? 0);
    actual = logs.fold(0, (n, log) => n + WorkDuration.minutes(log));
  }
  final HoursProject source;
  final List<TimeLog> logs;
  final List<TaskModel> matchedTasks;
  late final int planned, actual;
  int get balance => planned - actual;
  int get excess => actual > planned ? actual - planned : 0;
  double? get ratio => planned > 0 ? actual / planned : null;
  DateTime? get last => logs.isEmpty
      ? null
      : logs.map((l) => l.date).reduce((a, b) => a.isAfter(b) ? a : b);
}

List<HoursRow> consolidateHours(HoursSnapshot snapshot, HoursFilter filter) {
  final byProject = <String, List<TimeLog>>{};
  for (final log in snapshot.logs) {
    final id = log.projectId?.trim().isNotEmpty == true
        ? log.projectId!.trim()
        : log.targetId.split('_').first;
    byProject.putIfAbsent(id, () => []).add(log);
  }
  final result = <HoursRow>[];
  for (final entry in snapshot.projects) {
    final p = entry.project;
    if (filter.project != null && filter.project != p.id) continue;
    if (filter.client != null && filter.client != p.client) continue;
    final finished = entry.archived || p.status == 'TRAB_FIM';
    if (filter.lifecycle == 'active' && finished ||
        filter.lifecycle == 'completed' && !finished) {
      continue;
    }
    if (!['all', 'active', 'completed'].contains(filter.lifecycle) &&
        filter.lifecycle != p.status) {
      continue;
    }
    final all = byProject[p.id] ?? <TimeLog>[];
    final tasks = (p.subTasks ?? [])
        .where((t) =>
            (filter.work == null || t.stage == filter.work) &&
            (filter.phase == null || t.phaseSendName == filter.phase) &&
            (filter.workItem == null ||
                '${p.id}_${t.subId}' == filter.workItem))
        .toList();
    final restricted =
        filter.work != null || filter.phase != null || filter.workItem != null;
    final originalTargetOnly =
        filter.workItem != null && filter.work == null && filter.phase == null;
    if (restricted &&
        tasks.isEmpty &&
        !(originalTargetOnly &&
            all.any((l) => l.targetId == filter.workItem))) {
      continue;
    }
    final resolve = ProjectHoursSummary.taskResolver(p);
    // Resolve work IDs exactly first, then use only an unambiguous legacy name.
    bool matchesWork(TimeLog log) {
      if (!restricted) return true;
      if (originalTargetOnly) return log.targetId == filter.workItem;
      final id = resolve(log);
      return id != null && tasks.any((t) => t.subId == id);
    }

    final q = filter.search.trim().toLowerCase();
    final projectMatch = '${p.id} ${p.client} ${p.serviceType} ${p.leader}'
        .toLowerCase()
        .contains(q);
    final logs = all
        .where((log) =>
            filter.acceptsLog(log) &&
            matchesWork(log) &&
            (q.isEmpty ||
                projectMatch ||
                '${log.taskName} ${log.description} ${log.targetId}'
                    .toLowerCase()
                    .contains(q)))
        .toList();
    if (q.isNotEmpty && !projectMatch && logs.isEmpty) continue;
    final row = HoursRow(entry, logs, tasks, useWorkBudget: restricted);
    if (filter.balance == 'positive' && row.balance <= 0 ||
        filter.balance == 'excess' && row.excess == 0) {
      continue;
    }
    result.add(row);
  }
  return result;
}

class HoursTotals {
  HoursTotals(List<HoursRow> rows) {
    for (final row in rows) {
      projects++;
      if (row.source.archived || row.source.project.status == 'TRAB_FIM') {
        completed++;
      }
      works += row.matchedTasks.length;
      planned += row.planned;
      actual += row.actual;
      excess += row.excess;
    }
  }
  int projects = 0,
      completed = 0,
      works = 0,
      planned = 0,
      actual = 0,
      excess = 0;
  int get active => projects - completed;
  int get balance => planned - actual;
  double? get ratio => planned == 0 ? null : actual / planned;
}

Map<String, int> hoursGroups(List<HoursRow> rows, String dimension) {
  final result = <String, int>{};
  for (final row in rows) {
    for (final log in row.logs) {
      String label;
      switch (dimension) {
        case 'Por Cliente':
          label = row.source.project.client;
          break;
        case 'Por Trabalho':
          label = log.taskName ?? 'Não identificado';
          break;
        case 'Por Fase':
          final resolved =
              ProjectHoursSummary.taskResolver(row.source.project)(log);
          final tasks = row.matchedTasks.where((t) => t.subId == resolved);
          label = tasks.length == 1
              ? tasks.single.phaseSendName
              : 'Sem vínculo de fase';
          break;
        case 'Por Período':
          label =
              '${log.date.year}-${log.date.month.toString().padLeft(2, '0')}';
          break;
        default:
          label = '${row.source.project.id} · ${row.source.project.client}';
      }
      result.update(label, (v) => v + WorkDuration.minutes(log),
          ifAbsent: () => WorkDuration.minutes(log));
    }
  }
  return result;
}
