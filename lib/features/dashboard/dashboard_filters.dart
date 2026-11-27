import '../../domain/models/dashboard_models.dart';

/// Personal filters of the dashboard. Plain data with the rules to read them
/// back from storage, write them out and reset them; no Flutter dependency.
class DashboardFilters {
  String? tipoServico;
  String projetos = '';
  DateTime? dataInicio;
  DateTime? dataFim;
  String? status;
  bool apenasAtivosCard = true;
  bool todosProjetosCard = false;
  bool somenteAtivos = true;
  bool agrupar = true;
  bool ordenarPrioridade = false;
  String busca = '';
  final FilterOptions advanced = FilterOptions();

  static const shifts = ['Todos', 'Manhã', 'Tarde'];

  /// Stored shape. `projetos` and `busca` are intentionally not persisted.
  Map<String, dynamic> toJson() => {
        'service': tipoServico,
        'start': dataInicio?.toIso8601String(),
        'end': dataFim?.toIso8601String(),
        'group': agrupar,
        'priority': ordenarPrioridade,
        'active': somenteAtivos,
        'status': status,
        'onlyActiveCard': apenasAtivosCard,
        'allProjectsCard': todosProjetosCard,
        'advancedService': advanced.serviceType,
        'shift': advanced.shift,
        'date': advanced.selectedDate?.toIso8601String(),
      };

  /// Reads stored filters. Every field with a missing or wrongly typed value
  /// falls back to its default.
  void restore(Map<String, dynamic> stored, List<String> validStatuses) {
    tipoServico = stored['service'] is String ? stored['service'] as String : null;
    dataInicio = DateTime.tryParse(stored['start']?.toString() ?? '');
    dataFim = DateTime.tryParse(stored['end']?.toString() ?? '');
    agrupar = stored['group'] is bool ? stored['group'] as bool : true;
    ordenarPrioridade =
        stored['priority'] is bool ? stored['priority'] as bool : false;
    somenteAtivos = stored['active'] is bool ? stored['active'] as bool : true;
    status = validStatuses.contains(stored['status'])
        ? stored['status'] as String
        : null;
    apenasAtivosCard = stored['onlyActiveCard'] is bool
        ? stored['onlyActiveCard'] as bool
        : true;
    todosProjetosCard = stored['allProjectsCard'] is bool
        ? stored['allProjectsCard'] as bool
        : false;
    advanced.serviceType = stored['advancedService'] is String
        ? stored['advancedService'] as String
        : null;
    advanced.selectedDate = DateTime.tryParse(stored['date']?.toString() ?? '');
    advanced.shift =
        shifts.contains(stored['shift']) ? stored['shift'] as String : 'Todos';
  }

  void clear() {
    tipoServico = null;
    dataInicio = null;
    dataFim = null;
    agrupar = true;
    ordenarPrioridade = false;
    somenteAtivos = true;
    status = null;
    projetos = '';
    busca = '';
    apenasAtivosCard = true;
    todosProjetosCard = false;
    advanced.clear();
  }
}
