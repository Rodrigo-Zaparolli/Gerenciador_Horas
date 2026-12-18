import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gerenciador_horas/features/orientations/orientation_file_error.dart';

void main() {
  test(
      'missing bucket gives an infrastructure error instead of blaming connection',
      () {
    for (final code in [
      'bucket-not-found',
      'project-not-found',
      'no-default-bucket'
    ]) {
      final message = orientationFileError(
          FirebaseException(plugin: 'firebase_storage', code: code),
          'manual.pdf');
      expect(message, contains('ainda não está configurado'));
      expect(message, isNot(contains('conexão')));
    }
  });
  test('authorization, login and quota have distinct guidance', () {
    for (final entry in {
      'unauthorized': 'permissões',
      'unauthenticated': 'sessão expirou',
      'quota-exceeded': 'limite'
    }.entries) {
      expect(
          orientationFileError(
              FirebaseException(plugin: 'firebase_storage', code: entry.key),
              'manual.pdf'),
          contains(entry.value));
    }
  });
  test(
      'unknown errors show only diagnostic code, not server response or credentials',
      () {
    final message = orientationFileError(
        FirebaseException(
            plugin: 'firebase_storage',
            code: 'unknown',
            message: 'Bearer SECRET'),
        'manual.pdf');
    expect(message, contains('(unknown)'));
    expect(message, isNot(contains('SECRET')));
    expect(
        orientationFileError(
            const FormatException('Arquivo muito grande.'), 'manual.pdf'),
        'Arquivo muito grande.');
  });
}
