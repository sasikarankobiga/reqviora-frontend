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

## Follow-up acceptance audit

The frontend audit started at `0d50a85775b23e71b1348d6c05cce90313f9bad9` and used the same backend reference above. The public Policy Center was using an empty local list. It now reads published documents and displays exact text, versions and SHA-256 digests. Signed-in users can make version-specific decisions, withdraw external AI consent and page through decision history. Backend configuration controls which documents are published. Terms and privacy withdrawal require the account process defined by the backend.

Privacy reauthentication now returns the password and confirmation as separate transient values. Cancellation keeps its conflict message visible after refreshing the server status. Billing reconciliation reloads the selected order's evidence and verifies the revision before opening confirmation. The result remains visible after refreshing the list.

| Module | Evidence or remaining work |
|---|---|
| Registration, OTP, MFA, profile and browser sessions | Automated coverage exists. SMTP delivery, simultaneous tabs and a full live login through both HTTPS origins remain to be verified. |
| Projects and sharing | Automated coverage exists for listing, editing, invitations, memberships and role checks. Live invitation email needs SMTP. Project archive and deletion need an authorized server contract. |
| Idea & Sources, document and voice intelligence | Automated coverage exists for intake and repository calls. Live file extraction, scanning, microphone recording, transcription and OCR need a configured isolated host and providers. |
| Gemini, Stitch and durable AI jobs | Existing workflows and automated contract coverage remain. Provider acceptance, full project-scoped job recovery and cross-project continuity need additional verification. |
| Eight-step builder and prototype | Existing widget coverage includes draft restore and interaction simulation. Chrome and Edge acceptance across the requested widths remains pending. |
| Blueprint, export, Second Brain and MCP | Automated checks cover selected revision and export contracts. Verify exact archive contents and an external MCP client's project-scoped access against an isolated environment. |
| PayHere, reconciliation and admin | Reconciliation uses authorized server evidence and revisions. Full live review requires an administrator with MFA. PayHere needs a sandbox merchant and reachable HTTPS callback. |
| Privacy and policy decisions | Automated coverage includes exact-version acceptance, withdrawal, history and reauthentication. Published legal text, isolated accounts and retention approval are release dependencies. |
| Localization, references and reliability | This batch localizes the connected policy surface. A product-wide Tamil and business-reference sweep and consistent Retry-After handling remain open. |
| Deployment and recovery | The run guide records the HTTPS origins and rollback procedure. Live health, hosting, restore and rollback rehearsal require an authorized isolated deployment. |

PR #40 was merged into `develop` and concerned the isolated backend smoke workflow. PRs #48 and #49 target `develop`. Their branches are outside this `Varmitha` batch.
