# Pacotes e publicações

Arquivos que precisam sobreviver à limpeza do Flutter ficam em `artifacts/`,
fora de `build/`. São arquivos locais e não são enviados ao GitHub.

- `artifacts/integration/v100/`: instaladores da integração 100.
- `artifacts/integration/v<versão>/`: novos pacotes, por versão.
- `artifacts/integration/archive/`: instaladores antigos preservados.
- `artifacts/publications/`: cópias das publicações com manifesto, aplicação e downloads.
- `artifacts/recovered-build/`: outros arquivos que estavam em `build` e foram preservados.

Os scripts de empacotamento e `scripts/build_web_release.ps1` usam automaticamente
`artifacts/integration/v<versão>/`, conforme `integration-release.json`.
`-PackageDirectory` continua permitindo informar outro diretório.

Para conferir os três pacotes sem compilar ou publicar:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/build_web_release.ps1 -ValidateOnly
```

Para gerar os pacotes de uma nova versão (sem sobrescrever pacotes existentes):

```powershell
.\python\python.exe scripts/package_edesk_update.py
.\python\python.exe scripts/package_local_opener.py
.\python\python.exe scripts/package_local_opener.py --complete
```

Para publicar, compile com `scripts/build_web_release.ps1`, copie o resultado de
`build/web` para uma nova pasta em `artifacts/publications/` e use uma configuração
Firebase com `hosting.public` apontando para essa cópia conferida.

Depois de preservar os artefatos, `build/` contém apenas saídas e caches regeneráveis
do Flutter. Pode ser removida com o aplicativo/testes/compilação encerrados;
a próxima compilação irá recriá-la. Mantenha `artifacts/` em seu backup local.
