# Integração local V01 — pacote 1

A numeração técnica foi reiniciada em **1**, conforme solicitado. A nova série usa `generation: 1`; os pacotes antigos, até 102, têm geração 0. O monitor compara geração antes do número, portanto oferece pacote 1 para uma instalação 102 e não sugere um retorno à série anterior. O manifesto, a identidade interna dos ZIPs e o serviço local carregam a geração. Redirecionamentos antigos não podem esconder os novos arquivos de número 1.

## Ativação e indicador

1. Feche a integração anterior e extraia a atualização na instalação existente, preservando seus dados.
2. Inicie a integração local ou a abertura local do pacote 1.
3. O indicador ao lado do logo mostrará **V01** quando a verificação local confirmar essa versão (normalmente em até 15 segundos). Sem integração confirmada, ele mantém a versão do aplicativo web, V02.

O serviço informa a identidade carregada no início do processo. Substituir somente o arquivo de metadados não faz um processo antigo se apresentar como atualizado. O tooltip do indicador distingue a versão web e a integração ativa.

## Pasta individual de PDFs

Cada usuário abre **Orientações → Pasta dos PDFs**, informa o link da própria pasta do SharePoint e seleciona sua pasta sincronizada pelo OneDrive. O cadastro lógico é privado por UID no Firestore. Caminhos Windows e permissões locais ficam no banco da integração em `%LOCALAPPDATA%\GerenciadorHoras\integracao\local-files.sqlite3`, fora de `build` e dos instaladores.

As referências dos PDFs guardam a conta, o identificador estável do destino e a identidade relativa do arquivo. O sistema nunca procura um PDF pelo nome em outra pasta nem associa automaticamente uma pasta de outro usuário.

Em outro computador, selecione a cópia sincronizada correspondente. Se um anexo pertence a um destino anterior, use **Vincular pasta deste PDF neste PC** no painel do PDF; isso não substitui o destino ativo da conta. Os arquivos precisam ter terminado de sincronizar no OneDrive para serem lidos em outro PC.

O link é descritivo. Esta versão usa o cliente OneDrive já configurado; não faz upload Microsoft Graph e não precisa habilitar cobrança no Firebase. O usuário deve selecionar a pasta realmente correspondente ao link. A aplicação grava e confere o arquivo local; não promete que o OneDrive já concluiu a sincronização na nuvem.

## Verificações

- PDFs: assinatura e MIME, limite de 10 MB no cliente e servidor, gravação temporária e conferência antes da confirmação, SHA-256 antes de ler/remover.
- Segurança: UID autenticado, permissão do módulo Orientações, autorização nativa por PC, referências sem caminho absoluto, bloqueio de travessia, atalhos e junções, isolamento em subpastas por conta.
- Testes: usuários diferentes na mesma pasta, reinício da integração, mudança de caminho em outro PC, arquivo ainda não sincronizado, edição externa do PDF, tamanho inválido, cancelamento e falha de gravação.
- Fluxo real de transporte: teste isolado com navegador → ponte JavaScript → servidor Flask autenticado → pastas temporárias. Nenhum arquivo corporativo ou credencial real é utilizado.

O backup do sistema contém os metadados das orientações e da configuração. Os PDFs devem ser preservados pelo SharePoint/OneDrive e pelo backup dos arquivos; exportar o JSON do aplicativo não inclui os PDFs.
