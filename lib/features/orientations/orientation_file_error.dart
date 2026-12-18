import 'package:firebase_core/firebase_core.dart';
import '../../data/services/native_local_files_service.dart';
import 'orientation_destination.dart';

String orientationFileError(Object error, String name) {
  if (error is FormatException) return error.message;
  if (error is OrientationDestinationException) return error.message;
  if (error is NativeFilesException) return error.message;
  if (error is FirebaseException) {
    switch (error.code) {
      case 'bucket-not-found':
      case 'project-not-found':
      case 'no-default-bucket':
        return 'O armazenamento de arquivos do sistema ainda não está configurado. Solicite a ativação ao administrador.';
      case 'unauthenticated':
        return 'Sua sessão expirou. Entre novamente para anexar "$name".';
      case 'unauthorized':
        return 'O sistema não autorizou o envio de "$name". Solicite a verificação das permissões e da configuração de armazenamento.';
      case 'quota-exceeded':
        return 'O armazenamento de arquivos atingiu seu limite. Solicite a verificação da cota ao administrador.';
      case 'retry-limit-exceeded':
        return 'O envio de "$name" não terminou. Verifique a conexão e tente novamente.';
      case 'canceled':
        return 'O envio de "$name" foi cancelado.';
    }
    return 'Não foi possível anexar "$name". Falha no armazenamento (${error.code}). Tente novamente ou informe esse código ao administrador.';
  }
  return 'Não foi possível anexar "$name". Confira sua conexão e o acesso aos arquivos.';
}
