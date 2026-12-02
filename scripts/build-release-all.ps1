param(
  [string]$DartDefineFile = ''
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$outDir = Join-Path $root 'APKS_COMPILADOS'
New-Item -ItemType Directory -Path $outDir -Force | Out-Null

$extraArgs = @()
if ($DartDefineFile -and (Test-Path $DartDefineFile)) {
  $extraArgs += "--dart-define-from-file=$DartDefineFile"
}

function Invoke-FlutterBuild([string]$AppDir, [string]$AppPrefix) {
  Push-Location $AppDir
  try {
    flutter build apk --release --split-per-abi @extraArgs
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    flutter build appbundle --release @extraArgs
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

    Get-ChildItem (Join-Path $AppDir 'build\app\outputs\flutter-apk\*.apk') | ForEach-Object {
      Copy-Item $_.FullName (Join-Path $outDir ("$AppPrefix-" + $_.Name)) -Force
    }
    $aab = Join-Path $AppDir 'build\app\outputs\bundle\release\app-release.aab'
    if (Test-Path $aab) {
      Copy-Item $aab (Join-Path $outDir "$AppPrefix-release.aab") -Force
    }
  } finally {
    Pop-Location
  }
}

Invoke-FlutterBuild (Join-Path $root '01_APLICATIVO_CIDADAO') 'zelacidade-cidadao'
Invoke-FlutterBuild (Join-Path $root '02_AMBIENTE_OPERACIONAL_EQUIPES') 'zelacidade-equipes'

Push-Location (Join-Path $root '01_APLICATIVO_CIDADAO')
try {
  flutter build web --release @extraArgs
  if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
} finally {
  Pop-Location
}

Push-Location (Join-Path $root '02_AMBIENTE_OPERACIONAL_EQUIPES')
try {
  flutter build web --release @extraArgs
  if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
} finally {
  Pop-Location
}

Push-Location (Join-Path $root '03_PAINEL_ADMINISTRATIVO')
try {
  flutter build web --release @extraArgs
  if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
} finally {
  Pop-Location
}

Write-Host "`nArtefatos disponíveis em $outDir" -ForegroundColor Green
Get-ChildItem $outDir | Format-Table Name, Length, LastWriteTime
