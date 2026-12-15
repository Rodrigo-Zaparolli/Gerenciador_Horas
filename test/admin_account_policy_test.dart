import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/features/admin/account_policy.dart';

void main() {
  test('Legacy accounts keep their modules and do not gain administration', () {
    final p = AccountPolicy.fromMap({});
    expect(p.administrator, false);
    for (final m in adminModuleLabels.keys) {
      expect(p.allows(m), true);
      expect(p.allows(m, write: true), true);
    }
    expect(p.beta, false);
  });
  test('Read-only and no-access are distinct', () {
    final p = AccountPolicy(modules: {'projects': 'view', 'comments': 'none'});
    expect(p.allows('projects'), true);
    expect(p.allows('projects', write: true), false);
    expect(p.allows('comments'), false);
    expect(p.allows('comments', write: true), false);
  });
  test('Disabled accounts cannot edit or administer', () {
    final p = AccountPolicy(enabled: false, role: 'Administrador');
    expect(p.administrator, false);
    expect(p.allows('projects'), false);
  });
  test('Bootstrap administrator cannot be disabled by corrupt policy', () {
    final p = AccountPolicy.fromMap({'enabled': false, 'role': 'Consultor'},
        uid: adminOwnerUid);
    expect(p.administrator, true);
    expect(p.beta, true);
  });
  test('Unknown permission values deny access', () {
    final p = AccountPolicy(modules: {'projects': 'invalid'});
    expect(p.allows('projects'), false);
    expect(p.allows('projects', write: true), false);
  });
  test('Policy roundtrip preserves revision and module levels', () {
    final p = AccountPolicy(
        revision: 5,
        role: 'Gestor',
        allowDelete: false,
        modules: {'edesk': 'view'});
    final copy = AccountPolicy.fromMap(p.toMap());
    expect(copy.toMap(), p.toMap());
    expect(copy.administrator, false);
  });
}
