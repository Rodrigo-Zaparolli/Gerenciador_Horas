import 'package:gerenciador_horas/domain/models/dashboard_models.dart';
import 'package:gerenciador_horas/domain/models/project_model.dart';
import 'package:gerenciador_horas/features/project_hours/hours_data.dart';

TaskModel hoursTask(String id, String name, int hours, {String? phase}) =>
    TaskModel(
        subId: id,
        stage: name,
        status: 'TRAB',
        startDate: DateTime(2026, 1),
        estimatedHours: '$hours:00',
        hourType: 'Hs Cobradas',
        edeskPhaseName: phase);
ProjectModel hoursProject(String id,
        {int planned = 8, List<TaskModel>? tasks, String? client}) =>
    ProjectModel(
        id: id,
        id2: '',
        client: client ?? 'Cliente $id',
        serviceType: 'Professional',
        stage: 'Implantação',
        task: '',
        status: 'INI_PRO',
        startDate: DateTime(2026, 1),
        estimatedHours: '$planned:00',
        leader: 'Líder',
        hourType: 'Hs Cobradas',
        subTasks: tasks ?? [hoursTask('2', 'Implantação', planned)]);
TimeLog hoursLog(String id,
        {String project = '100',
        String work = '2',
        String name = 'Implantação',
        int minutes = 120,
        bool registered = true,
        DateTime? date,
        String description = 'Atividade'}) =>
    TimeLog(
        id: id,
        targetId: '${project}_$work',
        projectId: project,
        date: date ?? DateTime(2026, 12, 4),
        startTime: '08:00',
        endTime: '10:00',
        durationFormatted: '02:00',
        durationMinutes: minutes,
        isRegistered: registered,
        taskName: name,
        description: description,
        typeHs: 'Hs Cobradas');
HoursSnapshot hoursFixture() => HoursSnapshot([
      HoursProject(hoursProject('100', tasks: [
        hoursTask('2', 'Implantação', 6),
        hoursTask('3', 'Pós-Implantação', 2)
      ])),
      HoursProject(hoursProject('200', planned: 2), archived: true),
    ], [
      hoursLog('a'),
      hoursLog('b', minutes: 240),
      hoursLog('c', project: '200', minutes: 180),
      hoursLog('draft', registered: false)
    ]);
