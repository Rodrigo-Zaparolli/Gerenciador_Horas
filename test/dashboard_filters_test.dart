import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/features/dashboard/dashboard_filters.dart';

const _statuses = ['INI_PRO', 'TRAB', 'EA', 'TRAB_STOP', 'TRAB_FIM'];

void main() {
  test('defaults serialize to the stored shape', () {
    expect(DashboardFilters().toJson(), {
      'service': null,
      'start': null,
      'end': null,
      'group': true,
      'priority': false,
      'active': true,
      'status': null,
      'onlyActiveCard': true,
      'allProjectsCard': false,
      'advancedService': null,
      'shift': 'Todos',
      'date': null,
    });
  });

  test('restore reads valid values and toJson writes them back unchanged', () {
    final stored = {
      'service': 'Consultoria',
      'start': '2026-11-01T00:00:00.000',
      'end': '2026-11-30T00:00:00.000',
      'group': false,
      'priority': true,
      'active': false,
      'status': 'TRAB',
      'onlyActiveCard': false,
      'allProjectsCard': true,
      'advancedService': 'Implantação',
      'shift': 'Tarde',
      'date': '2026-11-15T00:00:00.000',
    };
    final filters = DashboardFilters()..restore(stored, _statuses);

    expect(filters.tipoServico, 'Consultoria');
    expect(filters.dataInicio, DateTime(2026, 11, 1));
    expect(filters.status, 'TRAB');
    expect(filters.advanced.shift, 'Tarde');
    expect(filters.toJson(), stored);
  });

  test('restore falls back to defaults for wrongly typed or unknown values', () {
    final filters = DashboardFilters()
      ..restore({
        'service': 42,
        'start': 'não é data',
        'end': 7,
        'group': 'sim',
        'priority': 'não',
        'active': null,
        'status': 'NAO_EXISTE',
        'onlyActiveCard': 1,
        'allProjectsCard': 'x',
        'advancedService': false,
        'shift': 'Noite',
        'date': 'ontem',
      }, _statuses);

    expect(filters.toJson(), DashboardFilters().toJson());
  });

  test('restore of an empty map equals the defaults', () {
    expect((DashboardFilters()..restore({}, _statuses)).toJson(),
        DashboardFilters().toJson());
  });

  test('clear resets everything, including non persisted fields', () {
    final filters = DashboardFilters()
      ..tipoServico = 'X'
      ..projetos = 'abc'
      ..busca = 'def'
      ..dataInicio = DateTime(2026, 1, 1)
      ..dataFim = DateTime(2026, 2, 1)
      ..status = 'TRAB'
      ..agrupar = false
      ..ordenarPrioridade = true
      ..somenteAtivos = false
      ..apenasAtivosCard = false
      ..todosProjetosCard = true
      ..advanced.shift = 'Tarde'
      ..advanced.serviceType = 'Y'
      ..advanced.selectedDate = DateTime(2026, 3, 1);

    filters.clear();

    expect(filters.toJson(), DashboardFilters().toJson());
    expect(filters.projetos, '');
    expect(filters.busca, '');
    expect(filters.advanced.hasFilter, isFalse);
  });

  test('projetos and busca are not part of the stored shape', () {
    final json = (DashboardFilters()
          ..projetos = 'abc'
          ..busca = 'def')
        .toJson();
    expect(json.values.contains('abc'), isFalse);
    expect(json.values.contains('def'), isFalse);
  });
}
