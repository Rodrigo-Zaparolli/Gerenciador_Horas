import 'project_deadline.dart';
import 'project_model.dart';

class DeadlineAlert {
  static List<DeadlineAlert> collect(
      List<ProjectModel> projects, DateTime now) {
    final items = <DeadlineAlert>[];
    for (final deadline in projectDeadlines(projects)) {
      if (deadline.project.status == 'TRAB_FIM' || deadline.completed) continue;
      final days = deadline.days(now);
      // Only actual end dates qualify; a start date is not a deadline.
      if (days == null || deadline.state(now) == DeadlineState.future) continue;
      items.add(DeadlineAlert(
        id: deadline.project.id,
        id2: deadline.task?.subId ?? deadline.project.id2,
        client: deadline.project.client,
        serviceType: deadline.project.serviceType,
        stage: deadline.stage,
        planStart: deadline.start,
        planEnd: deadline.end!,
        status: deadline.task?.status ?? deadline.project.status,
        differenceDays: days,
      ));
    }
    items.sort((a, b) => a.differenceDays.compareTo(b.differenceDays));
    return items;
  }

  final String id;
  final String id2;
  final String client;
  final String serviceType;
  final String stage;
  final DateTime planStart;
  final DateTime planEnd;
  final String status;
  final int differenceDays;

  DeadlineAlert({
    required this.id,
    required this.id2,
    required this.client,
    required this.serviceType,
    required this.stage,
    required this.planStart,
    required this.planEnd,
    required this.status,
    required this.differenceDays,
  });
}
