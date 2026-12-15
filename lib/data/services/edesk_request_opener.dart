import 'package:firebase_auth/firebase_auth.dart';
import 'edesk_credentials_service.dart';
import 'edesk_integration.dart';

/// Navigation only: never launches an expired opaque URL or submits a record.
class EdeskRequestOpener {
  Future<void> open(String request) async {
    if (!RegExp(r'^\d{1,12}$').hasMatch(request.trim())) {
      throw StateError('O projeto precisa ter um ID válido do E-Desk.');
    }
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw StateError('Entre novamente na sua conta.');
    final base = await EdeskIntegrationApi.currentUrl();
    final health = await EdeskIntegrationApi.call('/healthz',
        authenticated: false, baseUrl: base);
    if (health['openRequestById'] != true) {
      throw StateError('Atualize e reinicie a integração local v93 para abrir a solicitação pelo ID.');
    }
    final credentials = await EdeskCredentialsService().ler();
    if (credentials == null) {
      throw StateError('Configure suas credenciais do E-Desk no menu do perfil.');
    }
    if (FirebaseAuth.instance.currentUser?.uid != uid) {
      throw StateError('A conta mudou. Abra a solicitação novamente.');
    }
    final result = await EdeskIntegrationApi.call('/api/edesk/open-request',
      baseUrl: base, timeout: const Duration(seconds: 195),
      body: {'enviar': false, 'request': {
        'solicitacao': request.trim(), 'edeskCredenciais': credentials,
        'url': 'https://promob.e-desk.com.br/',
      }});
    if (FirebaseAuth.instance.currentUser?.uid != uid) {
      throw StateError('A conta mudou durante a abertura.');
    }
    if (result['confirmed'] != true || result['solicitacao'] != request.trim()) {
      throw StateError('A abertura da solicitação não foi confirmada. Confira a janela do E-Desk.');
    }
  }
}
