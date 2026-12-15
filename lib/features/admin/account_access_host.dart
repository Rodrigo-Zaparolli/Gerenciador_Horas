import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'account_access_controller.dart';
import 'account_policy.dart';

class AccountAccessHost extends StatelessWidget {
  const AccountAccessHost({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    if (!adminAccessEnabled) return child;
    final access = AccountAccessController.instance;
    return ListenableBuilder(
        listenable: access,
        builder: (context, _) {
          if (access.loading)
            return const Scaffold(
                body: Center(child: CircularProgressIndicator()));
          if (!access.failed && access.policy?.enabled == true) return child;
          return Scaffold(
              body: Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(access.failed
                ? 'Não foi possível verificar seu acesso.'
                : 'Seu acesso foi desativado. Entre em contato com o administrador.'),
            if (access.failed)
              TextButton(
                  onPressed: access.retry,
                  child: const Text('Tentar novamente')),
            TextButton(
                onPressed: () => FirebaseAuth.instance.signOut(),
                child: const Text('Sair')),
          ])));
        });
  }
}
