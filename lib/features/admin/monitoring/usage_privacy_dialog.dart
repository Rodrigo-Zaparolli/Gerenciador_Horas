import 'package:flutter/material.dart';

Future<void> showUsagePrivacy(BuildContext context) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
            title: const Text('Privacidade e uso do sistema'),
            content: const SizedBox(
                width: 480,
                child: SingleChildScrollView(
                    child: Text(
                        'O Gerenciador registra acessos aos módulos e algumas ações concluídas '
                        'para ajudar na manutenção e melhoria do aplicativo.\n\n'
                        'A estimativa de uso ativo considera interação, foco da janela e pausas '
                        'de inatividade. Ela é diferente das horas de trabalho que você lança. '
                        'Atividade recente não confirma presença online nem mede produtividade.\n\n'
                        'O conteúdo digitado, teclas, posições do mouse, prints, área de '
                        'transferência e atividades fora do Gerenciador não são gravados por esse '
                        'monitoramento. Senhas e credenciais também não são incluídas.\n\n'
                        'O histórico administrativo é restrito à conta administradora. '
                        'Problemas no monitoramento não impedem o uso dos demais recursos.'))),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Entendi'))
            ]));
