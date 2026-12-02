$serverScript = Join-Path $PSScriptRoot 'serve-web-apps.dart'
Start-Process -FilePath 'dart' -ArgumentList "run `"$serverScript`"" -WindowStyle Minimized
Start-Sleep -Seconds 2
Start-Process 'http://localhost:8081'
Start-Process 'http://localhost:8082'
Start-Process 'http://localhost:8083'
Write-Host "Versões Web disponíveis em:" -ForegroundColor Green
Write-Host "  App do Cidadão        -> http://localhost:8081"
Write-Host "  Equipes Operacionais  -> http://localhost:8082"
Write-Host "  Painel Administrativo -> http://localhost:8083"
