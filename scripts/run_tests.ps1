<#
Roda as verificacoes do projeto em um unico comando.

  scripts\run_tests.ps1                  # tudo
  scripts\run_tests.ps1 -Only Container  # so o bundle do container (rapido)
  scripts\run_tests.ps1 -Only Python     # so os testes Python
  scripts\run_tests.ps1 -Only Dart       # so analyze + flutter test

Passos: Container, Python, Analyze, Dart. Nunca acessa servicos reais:
os testes Python desligam a politica de acesso do Firestore por conta propria.
O Dart roda sem a flag ADMIN_ACCESS_ENABLED; so os testes do painel admin
rodam com ela ligada, como no build de release.
#>
param(
    [ValidateSet('All', 'Container', 'Python', 'Dart')][string]$Only = 'All',
    [string]$FlutterPath
)

$ErrorActionPreference = 'Continue'
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root
$python = Join-Path $root 'python\python.exe'
if (-not (Test-Path $python)) { $python = 'python' }

if (-not $FlutterPath) {
    $found = Get-Command flutter -ErrorAction SilentlyContinue
    if ($found) { $FlutterPath = $found.Source }
    else {
        $candidates = @("$env:USERPROFILE\flutter\bin\flutter.bat", 'C:\src\flutter\bin\flutter.bat')
        $FlutterPath = $candidates | Where-Object { Test-Path $_ } | Select-Object -First 1
    }
}

$results = [ordered]@{}
function Step([string]$name, [scriptblock]$body) {
    Write-Host "`n=== $name ===" -ForegroundColor Cyan
    & $body
    $results[$name] = ($LASTEXITCODE -eq 0)
}

if ($Only -in 'All', 'Container') {
    Step 'Container (Dockerfile x .dockerignore)' {
        & $python -m unittest test.test_container_sources
    }
}
if ($Only -in 'All', 'Python') {
    Step 'Python (unittest)' {
        & $python -m unittest discover -s test -p 'test_*.py'
    }
}
if ($Only -in 'All', 'Dart') {
    if (-not $FlutterPath) {
        Write-Host 'Flutter nao encontrado. Use -FlutterPath <caminho\flutter.bat>.' -ForegroundColor Red
        $results['Flutter'] = $false
    }
    else {
        Step 'Dart analyze (lib, test)' {
            $out = & $FlutterPath analyze lib test 2>&1
            $out | Select-String -Pattern '^\s*(error|warning) ' | ForEach-Object { $_.Line }
            $global:LASTEXITCODE = if ($out | Select-String -Pattern '^\s*error ') { 1 } else { 0 }
        }
        # Padrao (flag desligada): ligar a flag em tudo quebra dezenas de testes.
        $adminTests = 'admin_central_v3_test.dart', 'admin_panel_widget_test.dart', 'admin_ratings_test.dart'
        $defaultTests = Get-ChildItem -Path (Join-Path $root 'test') -Filter '*_test.dart' -File |
            Where-Object { $_.Name -notin $adminTests } |
            ForEach-Object { 'test/' + $_.Name }
        Step 'Dart test (padrao, sem os testes do admin)' {
            # flutter.bat is subject to cmd.exe's command-line length limit.
            # Keep every batch short and retain failure across later batches.
            $dartFailed = $false
            for ($offset = 0; $offset -lt $defaultTests.Count; $offset += 30) {
                $last = [Math]::Min($offset + 29, $defaultTests.Count - 1)
                $batch = @($defaultTests[$offset..$last])
                & $FlutterPath test --no-pub @batch
                if ($LASTEXITCODE -ne 0) { $dartFailed = $true }
            }
            $global:LASTEXITCODE = if ($dartFailed) { 1 } else { 0 }
        }
        # Os testes do painel admin so funcionam com a flag, como no release.
        Step 'Dart test (admin, ADMIN_ACCESS_ENABLED=true)' {
            & $FlutterPath test --dart-define=ADMIN_ACCESS_ENABLED=true `
                test/admin_central_v3_test.dart test/admin_panel_widget_test.dart test/admin_ratings_test.dart
        }
    }
}

Write-Host "`n=== Resumo ===" -ForegroundColor Cyan
foreach ($k in $results.Keys) {
    $label = if ($results[$k]) { 'OK   ' } else { 'FALHA' }
    $color = if ($results[$k]) { 'Green' } else { 'Red' }
    Write-Host "$label $k" -ForegroundColor $color
}
if ($results.Values -contains $false) { exit 1 }
