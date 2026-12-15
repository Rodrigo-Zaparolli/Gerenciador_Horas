<#
Validacao antes de publicar o site (NUNCA publica nada).

  scripts\pre_publish.ps1              # testes + build + verificacoes
  scripts\pre_publish.ps1 -SkipTests   # pula a suite (use se acabou de rodar)

Etapas:
  1. scripts\run_tests.ps1 (Container, Python, Dart)
  2. Build de release:
     - se web\downloads tem os 3 pacotes da integracao atual, usa o build
       oficial (build_web_release.ps1) e depois check_web_release.py;
     - senao, so compila (mesmos parametros) em build\web-check, sem tocar
       em build\web, e avisa que a checagem do manifesto/downloads foi pulada.
Ao final mostra o comando de deploy, que continua sendo manual.
#>
param(
    [switch]$SkipTests,
    [string]$FlutterPath,
    [string]$BaseHref = '/'
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root
$python = Join-Path $root 'python\python.exe'
if (-not (Test-Path $python)) { $python = 'python' }

if (-not $FlutterPath) {
    $found = Get-Command flutter -ErrorAction SilentlyContinue
    if ($found) { $FlutterPath = $found.Source }
    else {
        $FlutterPath = @("$env:USERPROFILE\flutter\bin\flutter.bat", 'C:\src\flutter\bin\flutter.bat') |
            Where-Object { Test-Path $_ } | Select-Object -First 1
    }
}
if (-not $FlutterPath) { throw 'Flutter nao encontrado. Use -FlutterPath <caminho\flutter.bat>.' }

$summary = [ordered]@{}
function Fail([string]$why) { Write-Host "`nBLOQUEADO: $why" -ForegroundColor Red; exit 1 }

if (-not $SkipTests) {
    Write-Host '=== 1/3 Testes ===' -ForegroundColor Cyan
    & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'run_tests.ps1') -FlutterPath $FlutterPath
    if ($LASTEXITCODE -ne 0) { Fail 'testes falharam; nao publique.' }
    $summary['Testes'] = 'OK'
}
else { $summary['Testes'] = 'PULADOS' }

. (Join-Path $PSScriptRoot 'integration_release.ps1')
$blockers = @()
$haveAll = $false
$release = $null
try {
    $release = Get-IntegrationRelease -Root $root
    $downloads = Join-Path $root 'web\downloads'
    $haveAll = $true
    foreach ($kind in 'update', 'complete', 'opener') {
        if (-not (Test-Path (Join-Path $downloads (Get-IntegrationPackageName -Release $release -Kind $kind)))) { $haveAll = $false }
    }
}
catch {
    $blockers += "integration-release.json invalido: $($_.Exception.Message) ('version' deve ser numerico, ex.: 99; o rotulo, como V01R1, vai em 'displayVersion')."
}

if ($haveAll) {
    Write-Host '=== 2/3 Build oficial de release ===' -ForegroundColor Cyan
    & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'build_web_release.ps1') -FlutterPath $FlutterPath -BaseHref $BaseHref
    if ($LASTEXITCODE -ne 0) { Fail 'build_web_release.ps1 falhou.' }
    Write-Host '=== 3/3 Verificacao do build ===' -ForegroundColor Cyan
    & $python (Join-Path $PSScriptRoot 'check_web_release.py')
    if ($LASTEXITCODE -ne 0) { Fail 'check_web_release.py reprovou o build.' }
    $summary['Build + verificacao'] = 'OK (build\web)'
}
else {
    Write-Host '=== 2/3 Build de compilacao (pacotes da integracao ausentes) ===' -ForegroundColor Yellow
    Write-Host "web\downloads sem pacotes validos da integracao: so compilo, em build\web-check." -ForegroundColor Yellow
    & $FlutterPath build web --dart-define=ADMIN_ACCESS_ENABLED=true --release --no-pub --no-web-resources-cdn --no-wasm-dry-run --output (Join-Path $root 'build\web-check') "--base-href=$BaseHref"
    if ($LASTEXITCODE -ne 0) { Fail 'a compilacao web falhou.' }
    if (-not (Test-Path (Join-Path $root 'build\web-check\main.dart.js'))) { Fail 'build sem main.dart.js.' }
    $summary['Compilacao'] = 'OK (build\web-check)'
    $summary['Manifesto/downloads'] = 'NAO VERIFICADO (faltam os pacotes)'
}

Write-Host "`n=== Resumo ===" -ForegroundColor Cyan
foreach ($k in $summary.Keys) { Write-Host ('{0,-22} {1}' -f $k, $summary[$k]) }
if ($blockers.Count) {
    foreach ($b in $blockers) { Write-Host "BLOQUEIO: $b" -ForegroundColor Red }
    Write-Host 'Nao publique ate resolver os bloqueios.' -ForegroundColor Red
    exit 1
}
Write-Host "`nPara publicar (manual, com sua decisao):" -ForegroundColor Green
Write-Host '  firebase hosting:channel:deploy teste --project gerenciador-horas   # ensaio com URL temporaria'
Write-Host '  firebase deploy --only hosting --project gerenciador-horas          # producao'
