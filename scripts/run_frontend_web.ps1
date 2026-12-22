param(
    [string]$WebTlsCertPath = $env:REQVIORA_WEB_TLS_CERT_PATH,
    [string]$WebTlsCertKeyPath = $env:REQVIORA_WEB_TLS_CERT_KEY_PATH
)

$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
Set-Location $root

$port = 3011
$apiBaseUrl = 'https://localhost:5266'

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
    throw 'Flutter SDK is missing. Install the version pinned by CI and configure PATH.'
}

if (-not (Test-Path '.\web\manifest.json')) {
    throw 'Flutter Web platform files are missing. Restore the tracked files; do not regenerate this integrated project.'
}

if ([string]::IsNullOrWhiteSpace($WebTlsCertPath) -or
    [string]::IsNullOrWhiteSpace($WebTlsCertKeyPath)) {
    throw @'
A trusted localhost TLS certificate and its private key are required.
Set REQVIORA_WEB_TLS_CERT_PATH and REQVIORA_WEB_TLS_CERT_KEY_PATH,
or pass both paths to RUN_V10_WINDOWS.bat.
The certificate must include DNS:localhost and be trusted by Windows/Chrome.
Do not commit certificate or private-key files.
'@
}

if (-not (Test-Path -LiteralPath $WebTlsCertPath -PathType Leaf)) {
    throw "TLS certificate file was not found: $WebTlsCertPath"
}
if (-not (Test-Path -LiteralPath $WebTlsCertKeyPath -PathType Leaf)) {
    throw "TLS private-key file was not found: $WebTlsCertKeyPath"
}

$apiUri = $null
if (-not [Uri]::TryCreate($apiBaseUrl, [UriKind]::Absolute, [ref]$apiUri) -or
    $apiUri.Scheme -ne 'https' -or
    $apiUri.Host -ne 'localhost' -or
    $apiUri.Port -ne 5266) {
    throw 'The local launcher is restricted to https://localhost:5266.'
}

& flutter --version
if ($LASTEXITCODE -ne 0) {
    throw 'Flutter SDK check failed.'
}

& flutter pub get
if ($LASTEXITCODE -ne 0) {
    throw 'Dependency installation failed.'
}

Write-Host "Frontend: https://localhost:$port"
Write-Host "Backend:  $apiBaseUrl"
Write-Host 'Protected demo ports 3001 and 5265 are not used.'

$flutterArgs = @(
    'run',
    '-d', 'chrome',
    '--web-hostname=localhost',
    "--web-port=$port",
    "--web-tls-cert-path=$WebTlsCertPath",
    "--web-tls-cert-key-path=$WebTlsCertKeyPath",
    "--dart-define=REQVIORA_API_BASE_URL=$apiBaseUrl",
    '--dart-define=REQVIORA_LOCAL_DEMO=false'
)

& flutter @flutterArgs
if ($LASTEXITCODE -ne 0) {
    throw 'Flutter startup failed.'
}
