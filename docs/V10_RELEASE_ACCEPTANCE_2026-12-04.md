# REQVIORA V10 release acceptance checkpoint

Updated: 2026-12-04 (Asia/Colombo)

## Repository status

- Frontend branch/checkpoint inspected: `Varmitha` at `672b9f0afd668884bfab9d3edf27b53e04d71c93` before this change.
- Backend branch/checkpoint inspected: `Varmitha` at `767725d7df4626f78e9486d940bb8deb339174aa`.
- The backend checkout was used as the authoritative contract reference. No backend correction or migration was required for this frontend batch.
- No protected demo process, database, account, project, payment record, storage object, firewall rule or production environment was changed.

## Completed independently executable work

| Area | Result | Connected contracts |
|---|---|---|
| Personal Privacy Center | Implemented | Requests/history/detail contract, password-reauthenticated export, authenticated ZIP download, expiry, deletion request, revision-aware cancellation |
| Policy Center | Preserved and linked | Existing published policy, account decision, acceptance and withdrawal contracts |
| Administrator privacy | Implemented | Pending deletion pagination and approval hold with expected revision |
| Project AI usage | Implemented | Attempt summary and server-reported technical quota |
| Administrator AI usage | Implemented | Provider/operation summary, date window, project filter, attempt pagination and nullable token fields |
| Billing reconciliation | Implemented | Modern/legacy reports and server-authorized revision-aware actions |
| Private storage review | Implemented | Cursor-paged inspection, logical quarantine confirmation and transition history |
| AI job continuity | Implemented | Idempotent submission retained; account-scoped browser recovery, resume, status and server cancellation added |

Security invariants: passwords, access/refresh tokens, prompts, provider payloads and downloaded ZIP bytes are not written to browser storage or logs. Unknown token counts remain unknown. Approval hold is not represented as deletion. Logical quarantine is not represented as physical deletion. Billing actions are limited to the current server report.

## Actual verification

| Check | Result |
|---|---|
| Dependency restore | PASS |
| Analyzer errors | PASS — 0 |
| Analyzer warnings | PASS — 0 |
| Analyzer informational findings | The newer local SDK reports repository-wide Material deprecation notices; the Flutter 3.47.6 CI-specific missing-brace findings were corrected in the follow-up verification batch. |
| Focused release-operation and AI job tests | PASS — 19 |
| Full Flutter tests | PASS — 931 passed, 0 failed |
| Release web build | PASS — `build/web` generated; Wasm dry run also succeeded |
| Backend tests/builds | NOT RE-RUN in this batch; supplied checkpoint remains 482 passed |
| Native PostgreSQL/SQL Server and migration rehearsal | NOT RE-RUN; no schema changes were made |
| Live browser E2E | BLOCKED — isolated backend/database, disposable accounts and mail/provider configuration were not supplied to this task environment |
| Real Gemini/Stitch/OCR/voice/SMTP/PayHere/private storage | BLOCKED — authorized credentials and live infrastructure were not available |

## Startup commands

Backend, from its checkout with authorized isolated configuration:

```powershell
dotnet run --project .\src\Reqviora.Api --no-launch-profile --urls https://localhost:5266
```

Frontend development:

```powershell
flutter run -d chrome --web-port 3011 --dart-define=REQVIORA_API_BASE_URL=https://localhost:5266 --dart-define=REQVIORA_LOCAL_DEMO=false
```

Frontend release:

```powershell
flutter build web --release --dart-define=REQVIORA_API_BASE_URL=https://localhost:5266 --dart-define=REQVIORA_LOCAL_DEMO=false
```

Required configuration names are documented by the backend and include `Database__Provider`, `ConnectionStrings__ReqvioraDatabase`, `Jwt__Key`, `Cors__AllowedOrigins__0`, `DataProtection__KeysPath`, provider-specific Gemini/Stitch/OCR/voice settings, SMTP settings, PayHere sandbox settings, and private storage settings. Secret values must remain outside source control.

## External prerequisites and release decision

- Development: GO for continued integration against an isolated configured backend.
- Demo: NO-GO until the complete browser acceptance matrix passes with disposable accounts and authorized live/sandbox providers.
- Production: NO-GO until legal policy/retention approvals, real provider acceptance, SMTP/OTP, PayHere callback/refund, database migration/restore, LAN/HTTPS, infrastructure security and deployment rollback are verified.

This checkpoint does not mark unexecuted scenarios as passed and does not claim 100% release completion.
