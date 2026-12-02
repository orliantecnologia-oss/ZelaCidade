$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot

$targets = @(
  (Join-Path $root 'packages\zela_core'),
  (Join-Path $root '01_APLICATIVO_CIDADAO'),
  (Join-Path $root '02_AMBIENTE_OPERACIONAL_EQUIPES'),
  (Join-Path $root '03_PAINEL_ADMINISTRATIVO')
)

foreach ($dir in $targets) {
  Write-Host "`n=== VERIFICANDO: $dir ===" -ForegroundColor Cyan
  Push-Location $dir
  try {
    flutter analyze
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    flutter test
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
  } finally {
    Pop-Location
  }
}

Write-Host "`nTODOS OS ANALYZE E TESTES PASSARAM COM SUCESSO!" -ForegroundColor Green
