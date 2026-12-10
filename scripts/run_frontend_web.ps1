param(
    [ValidateRange(1, 65535)]
    [int]$Port = 58423,
    [string]$ApiBaseUrl = 'http://127.0.0.1:5265'
)

$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
Set-Location $root

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
    throw 'Flutter SDK is missing. Install Flutter stable and configure PATH.'
}

& flutter --version
if ($LASTEXITCODE -ne 0) {
    throw 'Flutter SDK check failed.'
}

if (-not (Test-Path '.\web\manifest.json')) {
    throw 'Tracked Flutter web files are missing. Restore them from Git before starting.'
}

& flutter pub get
if ($LASTEXITCODE -ne 0) {
    throw 'Dependency installation failed.'
}

Write-Host "Frontend: http://127.0.0.1:$Port"
Write-Host "Backend: $ApiBaseUrl"

& flutter run -d chrome --web-hostname=127.0.0.1 "--web-port=$Port" "--dart-define=REQVIORA_API_BASE_URL=$ApiBaseUrl" "--dart-define=REQVIORA_LOCAL_DEMO=false"

if ($LASTEXITCODE -ne 0) {
    throw 'Flutter startup failed.'
}
