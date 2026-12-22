# REQVIORA Frontend Run Guide

Updated: 2026-12-06 (Asia/Colombo)

## Prerequisites

- Flutter 3.47.6 (the version pinned by `.github/workflows/ci.yml`)
- A backend matching commit `767725d7df4626f78e9486d940bb8deb339174aa` or a compatible later contract
- Chrome or another supported Flutter Web browser
- Authorized test identities for any live authenticated checks

Never place credentials in source, `--dart-define` values committed to Git, screenshots or documentation.

## Install and generate

```powershell
flutter --version
flutter pub get
flutter gen-l10n
```

## Local integration run (Windows)

Use the isolated development database and trusted HTTPS certificates. Keep the
protected demo ports 3001 and 5265, and their databases and data, untouched.

First, trust the local ASP.NET Core development certificate once:

```powershell
dotnet dev-certs https --trust
```

From the backend checkout, start the isolated API. The launcher sets the
matching Development CORS and account-link origins and does not apply
migrations:

```powershell
.\RUN_BACKEND_WINDOWS.bat
```

The API listens at `https://localhost:5266`. Confirm both `/health/live` and
`/health/ready` return HTTP 200 before starting the frontend.

The Flutter development server also uses HTTPS. Export a trusted
localhost certificate and its private key to a directory outside the repository:

```powershell
$certDirectory = Join-Path $env:USERPROFILE '.aspnet\\https'
New-Item -ItemType Directory -Force -Path $certDirectory | Out-Null
$certPath = Join-Path $certDirectory 'reqviora-localhost.pem'
dotnet dev-certs https --export-path $certPath --trust --format PEM --no-password
if ($LASTEXITCODE -ne 0) { throw 'Unable to export and trust the localhost certificate.' }
$env:REQVIORA_WEB_TLS_CERT_PATH = $certPath
$env:REQVIORA_WEB_TLS_CERT_KEY_PATH = [System.IO.Path]::ChangeExtension($certPath, '.key')
.\\RUN_V10_WINDOWS.bat
```

The exported `.key` is unencrypted and is intended only for local development.
Keep it under your protected user profile and never commit or share it.
Alternatively, pass both generated certificate paths as the first and second
arguments to `RUN_V10_WINDOWS.bat`. The launcher connects to
`https://localhost:5266`, sets `REQVIORA_LOCAL_DEMO=false`, and serves the
frontend at `https://localhost:3011`. It refuses to fall back to HTTP or to the
protected demo backend. Restart Chrome if it cached an earlier certificate.
For a fresh SQL Server database, apply the backend EF migrations followed by `database/reqviora_review/001_create_review_store.sqlserver.sql` and `database/reqviora_review/002_create_clarifications.sqlserver.sql` from the backend repository. The review tables are provisioned independently of EF. Use the corresponding PostgreSQL scripts with a PostgreSQL database. A 200 from `/health/live` and a 503 from `/health/ready` can indicate a missing review schema. Consult the backend health logs to identify the failed dependency.

## Isolated Windows LAN acceptance

Confirm that the development host owns `192.168.1.200` with `Get-NetIPAddress -AddressFamily IPv4 -IPAddress 192.168.1.200`. Use an approved certificate with this IP as a subject alternative name and trust its issuer on each desktop and mobile test device. Keep demo listeners and databases separate.

Set backend `Cors__AllowedOrigins__0=https://192.168.1.200:3011` and `AccountLinks__BaseUrl=https://192.168.1.200:3011`. Supply the isolated database connection, mail settings, and Kestrel certificate through the backend environment or secret store. With Kestrel's default HTTPS certificate configured, start the backend from its checkout:

```powershell
dotnet run --project .\src\Reqviora.Api --no-launch-profile --urls https://192.168.1.200:5266
```

Build the frontend against this API origin and serve `build/web` with an HTTPS site bound to `192.168.1.200:3011`. Configure SPA fallback for non-file routes and serve `.mjs` as `text/javascript` and `.wasm` as `application/wasm` when hosting a Wasm build.

```powershell
flutter build web --release --no-pub `
  --dart-define=REQVIORA_API_BASE_URL=https://192.168.1.200:5266 `
  --dart-define=REQVIORA_LOCAL_DEMO=false
```

An administrator can allow inbound TCP 3011 and 5266 on the Windows Private firewall profile, scoped to the approved test subnet. Validate both listeners from a separate LAN device with `Test-NetConnection 192.168.1.200 -Port 3011` and the corresponding 5266 check. Request `/health/live` and `/health/ready` on the API and require HTTP 200. In an actual browser, sign in with a disposable account, refresh a project deep link, and verify that a second tab returns to sign-in after logout. Confirm CORS returns the exact frontend origin and that the session cookies carry the Secure and HttpOnly flags. Administrators must complete MFA again after a cold reload.

The simulated checkout is verified on loopback through its isolated guard. Keep it disabled on this LAN configuration.

## Verification

```powershell
flutter analyze --no-pub
flutter test --no-pub
python contracts/g1/tests/validate_pack.py
flutter build web --release --no-pub `
  --dart-define=REQVIORA_API_BASE_URL=https://api.example.invalid `
  --dart-define=REQVIORA_LOCAL_DEMO=false
```

Replace `https://api.example.invalid` only with the real HTTPS deployment endpoint in the deployment environment.

## Deployment requirements

- Serve the web assets over HTTPS.
- Use an exact HTTPS API origin and exact-origin backend CORS configuration.
- Keep `REQVIORA_LOCAL_DEMO=false`.
- Supply backend secrets only through the backend deployment secret store.
- Configure SMTP, document parsing, transcription, AI, object storage, MCP and PayHere in their owning backend/provider environments.
- Browser session restoration uses the backend-managed HttpOnly refresh cookie, a CSRF exchange, and token rotation. Verify reload and logout against the intended deployment origins.
- Verify email, MFA, payment and refund flows only with explicitly authorized sandbox/test accounts.

## Troubleshooting

- HTTP 401: sign in with an authorized verified identity; do not bypass verification or MFA.
- HTTP 403: the account lacks the required role/project permission.
- HTTP 409: reload the authoritative resource and resolve the displayed concurrency conflict.
- HTTP 429: respect the server retry interval; do not create an unbounded retry loop.
- Browser reload returns to sign-in: check the refresh cookie, certificate trust, site relationship and exact CORS origin. Expired or revoked sessions require sign-in.

## Deployment checks and rollback

- Check `/health/live` and `/health/ready` at the isolated API origin.
- Configure SPA rewrites for application routes and serve existing static assets directly. Test a hard refresh on an authenticated deep link and confirm static assets load.
- Retain the previous web build with its paired API configuration. Roll back by restoring that bundle and its HTML entry point together, then check health, sign-in and an authenticated deep link. Preserve the database and Data Protection keys.
