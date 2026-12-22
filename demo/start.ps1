param([switch]$Lan,[switch]$Rebuild)
$ErrorActionPreference = 'Stop'
Push-Location (Join-Path $PSScriptRoot '..')
try {
    $running = $false
    try {
        $landing = Invoke-WebRequest -Uri 'http://127.0.0.1:8765/demo' -TimeoutSec 2 -UseBasicParsing
        $running = $landing.StatusCode -eq 200 -and $landing.Content.Contains('demo_key=')
    } catch {}
    if ($running -and !$Rebuild) {
        if ($Lan) { node demo/share-lan.mjs } else { Write-Output 'Open http://127.0.0.1:8765/demo' }
        return
    }
    if (!(Test-Path 'demo/node_modules/@electric-sql/pglite')) {
        npm ci --prefix demo --no-audit --no-fund
        if ($LASTEXITCODE) { throw 'Could not install the demo database' }
    }
    if ($Rebuild -or !(Test-Path 'build/shared-demo/index.html')) {
        flutter build web --dart-define=ACADMIX_SHARED_DEMO=true --no-web-resources-cdn --output=build/shared-demo
        if ($LASTEXITCODE) { throw 'Flutter build failed' }
    }
    if ($running) { if ($Lan) {node demo/share-lan.mjs} else { Write-Output 'Open http://127.0.0.1:8765/demo' }; return }
    if ($Lan) { node demo/server.mjs --lan } else { node demo/server.mjs }
} finally { Pop-Location }


