param(
    [int]$Port = 5310,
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
    & flutter create . --platforms=web --project-name reqviora_frontend
    if ($LASTEXITCODE -ne 0) {
        throw 'Flutter web platform generation failed.'
    }
}

& flutter pub get
if ($LASTEXITCODE -ne 0) {
    throw 'Dependency installation failed.'
}

Write-Host "Frontend: http://localhost:$Port"
Write-Host "Backend: $ApiBaseUrl"

& flutter run -d chrome "--web-port=$Port" "--dart-define=REQVIORA_API_BASE_URL=$ApiBaseUrl" "--dart-define=REQVIORA_LOCAL_DEMO=false"

if ($LASTEXITCODE -ne 0) {
    throw 'Flutter startup failed.'
}
