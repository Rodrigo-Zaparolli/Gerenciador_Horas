part of '../completed_projects_screen.dart';

// Normaliza os registros do histórico e interpreta datas, etapas e durações.
extension _CompletedProjectData on _CompletedProjectsScreenState {
  List<Map<String, dynamic>> _convertProjects(
    List<dynamic> projects,
  ) {
    return projects.map<Map<String, dynamic>>((project) {
      final dynamic data = project;

      if (data is Map<String, dynamic>) {
        return Map<String, dynamic>.from(data);
      }

      try {
        return {
          'id': data.id,
          'id2': data.id2,
          'client': data.client,
          'serviceType': data.serviceType,
          'stage': data.stage,
          'task': data.task,
          'status': data.status,
          'startDate': data.startDate,
          'estimatedHours': data.estimatedHours,
          'leader': data.leader,
          'hourType': data.hourType,
          'excelLink': data.excelLink,
          'folderPath': data.folderPath,
          'observacao': data.observacao,
          'finalizedAt': data.finalizedAt,
          'subTasks': (data.subTasks ?? [])
              .map<Map<String, dynamic>>(
                (task) => {
                  'subId': task.subId,
                  'stage': task.stage,
                  'status': task.status,
                  'startDate': task.startDate,
                  'planStart': task.planStart,
                  'planEnd': task.planEnd,
                  'estimatedHours': task.estimatedHours,
                  'hourType': task.hourType,
                },
              )
              .toList(),
        };
      } catch (_) {
        return <String, dynamic>{};
      }
    }).toList();
  }

  List<Map<String, dynamic>> _filterProjects(
    List<Map<String, dynamic>> projects,
  ) {
    final query = _searchQuery.trim().toLowerCase();

    final completed = projects.where((project) {
      final status = project['status']?.toString().trim().toUpperCase() ?? '';

      final end = completedProjectEndDate(project, _parseDate);
      final period = _periodFilter;
      return status == 'TRAB_FIM' &&
          (_serviceFilter == null ||
              project['serviceType'] == _serviceFilter) &&
          (_leaderFilter == null || project['leader'] == _leaderFilter) &&
          (period == null ||
              (end != null &&
                  !end.isBefore(period.start) &&
                  end.isBefore(period.end.add(const Duration(days: 1)))));
    }).toList();

    if (query.isEmpty) {
      return completed;
    }

    return completed.where((project) {
      final id = project['id']?.toString().toLowerCase() ?? '';
      final id2 = project['id2']?.toString().toLowerCase() ?? '';
      final client = project['client']?.toString().toLowerCase() ?? '';
      final serviceType =
          project['serviceType']?.toString().toLowerCase() ?? '';
      final leader = project['leader']?.toString().toLowerCase() ?? '';
      final stage = project['stage']?.toString().toLowerCase() ?? '';

      return id.contains(query) ||
          id2.contains(query) ||
          client.contains(query) ||
          serviceType.contains(query) ||
          leader.contains(query) ||
          stage.contains(query);
    }).toList();
  }

  DateTime? _parseDate(dynamic value) {
    if (value == null) {
      return null;
    }

    if (value is DateTime) {
      return value;
    }

    try {
      if (value.runtimeType.toString() == 'Timestamp') {
        return value.toDate();
      }
    } catch (_) {}

    if (value is String && value.trim().isNotEmpty) {
      return DateTime.tryParse(value);
    }

    return null;
  }

  String _formatDate(DateTime? date) {
    if (date == null) {
      return '-';
    }

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year.toString().substring(2)}';
  }

  int _timeToMinutes(String value) => WorkDuration.parse(value) ?? 0;

  String _minutesToTime(int totalMinutes) {
    if (totalMinutes < 0) {
      totalMinutes = 0;
    }

    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;

    return '${hours.toString().padLeft(2, '0')}:'
        '${minutes.toString().padLeft(2, '0')}';
  }

  int _getLogMinutes(TimeLog log) => WorkDuration.minutes(log);

  String _stringValue(
    Map<String, dynamic> project,
    String key, [
    String defaultValue = '',
  ]) {
    final value = project[key];

    if (value == null) {
      return defaultValue;
    }

    return value.toString();
  }

  List<Map<String, dynamic>> _getSubTasks(
    Map<String, dynamic> project,
  ) {
    final value = project['subTasks'];

    if (value == null || value is! List) {
      return [];
    }

    return value
        .whereType<Map>()
        .map(
          (item) => Map<String, dynamic>.from(item),
        )
        .toList();
  }
}
