param([string]$FlutterPath = 'C:\src\flutter\bin\flutter.bat', [string]$BaseHref = '/', [switch]$PersonalPilot, [string]$PackageDirectory = '', [switch]$ValidateOnly)
$ErrorActionPreference = 'Stop'
$projectDirectory = Split-Path -Parent $PSScriptRoot
. (Join-Path $PSScriptRoot 'integration_release.ps1')
$integrationRelease = Get-IntegrationRelease -Root $projectDirectory
if ([string]::IsNullOrWhiteSpace($PackageDirectory)) { $PackageDirectory = Join-Path $projectDirectory "artifacts\integration\v$($integrationRelease.version)" }
$packageNumber = $integrationRelease.version
$appDisplayVersion = if ($integrationRelease.appDisplayVersion) { $integrationRelease.appDisplayVersion } else { $integrationRelease.displayVersion }
$packageInputs = @{}
foreach ($kind in @('update', 'complete', 'opener')) {
    $name = Get-IntegrationPackageName -Release $integrationRelease -Kind $kind
    $source = Join-Path $PackageDirectory $name
    Test-IntegrationPackage -Path $source -Release $integrationRelease -Kind $kind
    $packageInputs[$name] = $source
}
if ($ValidateOnly) { Write-Output "INTEGRATION_PACKAGES_OK: $PackageDirectory"; return }
$releaseIdentifier = [Guid]::NewGuid().ToString('N')
$notesPath = Join-Path $projectDirectory 'release-notes.json'
$releaseNotes = Get-Content -LiteralPath $notesPath -Raw -Encoding UTF8 | ConvertFrom-Json
if (@($releaseNotes.changes).Count -eq 0) { throw 'Informe as alterações da publicação em release-notes.json.' }
foreach ($note in $releaseNotes.changes) {
    if ($note -isnot [string] -or [string]::IsNullOrWhiteSpace($note)) { throw 'Cada alteração deve ser um texto preenchido.' }
}
Push-Location -LiteralPath $projectDirectory
try {
    $manifestPath = Join-Path $projectDirectory 'build\web\web-release.json'
    # Never let a previous manifest become an offline resource of this release.
    if (Test-Path -LiteralPath $manifestPath) { Remove-Item -LiteralPath $manifestPath }
    & $FlutterPath build web --dart-define=ADMIN_ACCESS_ENABLED=true --release --no-pub --no-web-resources-cdn --no-wasm-dry-run --dart2js-optimization=O2 "--dart-define=WEB_RELEASE=$releaseIdentifier" "--dart-define=APP_DISPLAY_VERSION=$appDisplayVersion" "--base-href=$BaseHref" "--dart-define=PERSONAL_PILOT=$($PersonalPilot.IsPresent.ToString().ToLower())"
    if ($LASTEXITCODE -ne 0) { throw 'Falha ao compilar: nenhuma nova versão deve ser publicada.' }
    # A query parameter can still reuse an old installer in intermediary caches.
    # Put the package version in the actual filename used by the download page.
    $downloadOutput = Join-Path $projectDirectory 'build\web\downloads'
    New-Item -ItemType Directory -Path $downloadOutput -Force | Out-Null
    foreach ($name in $packageInputs.Keys) {
        # Never rename an old/unversioned runtime to pretend it is this release.
        Copy-Item -LiteralPath $packageInputs[$name] -Destination (Join-Path $downloadOutput $name) -Force
    }
    # Publish the download links with the release, rather than hardcoding a
    # package version in the app's update modal.
    $updatePackageName = Get-IntegrationPackageName -Release $integrationRelease -Kind update
    $fullPackageName = Get-IntegrationPackageName -Release $integrationRelease -Kind complete
    foreach ($downloadName in @($updatePackageName, $fullPackageName, "abertura-local-windows-v$packageNumber.zip")) {
        if (-not (Test-Path -LiteralPath (Join-Path $projectDirectory "build\web\downloads\$downloadName"))) {
            throw "Download da integracao ausente: $downloadName"
        }
    }
    $manifest = @{
        release = $releaseIdentifier
        created = [DateTime]::UtcNow.ToString('o')
        changes = @($releaseNotes.changes)
        integration = @{
            version = $packageNumber
            generation = $integrationRelease.generation
            displayVersion = $integrationRelease.displayVersion
            updateUrl = "/downloads/$updatePackageName"
            completeUrl = "/downloads/$fullPackageName"
        }
    } | ConvertTo-Json -Depth 4
    [System.IO.File]::WriteAllText($manifestPath, $manifest, [System.Text.UTF8Encoding]::new($false))
    & (Join-Path $projectDirectory 'python\python.exe') (Join-Path $PSScriptRoot 'prepare_hosting_downloads.py')
    if ($LASTEXITCODE -ne 0) { throw 'Falha ao preparar downloads atuais para o Hosting.' }
} finally {
    Pop-Location
}
