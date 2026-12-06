# REQVIORA V10 release acceptance checkpoint

## Simulated checkout and browser session follow-up

The isolated payment suite opts in to simulated checkout with PayHere disabled. The checkout presents fixed approved, declined, and cancelled test cards and never accepts card numbers or security codes. Payment history and receipts are read back from the backend. A successful simulated order activates only the isolated project's entitlement. Production and the protected demo do not enable the simulator.

Browser sessions coordinate cookie-writing requests with Web Locks where supported. Cross-tab messages carry only sign-in and sign-out hints. Each tab obtains its own access token from the backend with the existing HttpOnly cookie and CSRF flow. The isolated Chrome session suite exercises two tabs, physical reload, and a restart with an ephemeral browser profile.

The protected Gemini and Stitch workflow verifies live backend adapters. Provider-enabled browser acceptance requires owner approval to run an isolated browser workflow in a secret-bearing environment for the Varmitha code. Hosted voice, OCR, SMTP, and private storage need separate configured endpoints and test credentials. These jobs do not activate the external integrations.

## 2026-12-06 password reset and live provider verification

The password reset page closes the form after the backend accepts the credential. The separate Chrome job follows an emailed verification link, requests and completes a password reset, and requires a new email OTP before the replacement password opens a session. The jobs require liveness and readiness on port 5266, with a disposable PostgreSQL database and Mailpit. The exact backend pin is `6ddf1783474ef09d615cac410f6cf5ce95f75ef3`, which claims reset credentials in the same transaction as the password update and session revocation.

The latest protected backend provider run executed and passed both Gemini structured output and Stitch generation, screen retrieval and editable HTML import. It used backend `develop` commit `21489231cfa02ee66240dfadd0f3458dc8a71a14`. The frontend browser workflows use isolated mail and keep external AI and billing disabled. Provider-enabled browser journeys, hosted input and storage tests, and PayHere sandbox acceptance remain separate release gates. [Live provider results](https://github.com/sasikarankobiga/reqviora-backend/actions/runs/47607929668)

## 2026-12-05 frontend completion follow-up

The starting point is frontend `4a050bdff5e4e2f4627d98774a5762be096cbaae` on [PR #63](https://github.com/sasikarankobiga/reqviora-frontend/pull/63). Its [push CI](https://github.com/sasikarankobiga/reqviora-frontend/actions/runs/47510368260), [PR CI](https://github.com/sasikarankobiga/reqviora-frontend/actions/runs/47510370697), and all five [isolated acceptance jobs](https://github.com/sasikarankobiga/reqviora-frontend/actions/runs/47510368287) passed. The isolated baseline includes wrong email OTP rejection and resend, locally rendered administrator MFA QR enrollment and overview, authenticated PDF/DOCX/TXT retrieval, exact revision and ZIP checks, and one- and two-screen Builder journeys.

The follow-up listens for session-generation changes to clear administrator recovery data on the next frame. The widget regression checks invalidation before a stale response completes. The expanded Chrome workflow passed with two allowlisted disposable administrators, isolated email, and authenticator codes. It verified supervised recovery, credential replay rejection, and target login with the replacement authenticator. The ordinary-user job verified HTTP 403 from the recovery API and checked that the recovery action was hidden. The backend auth rate policy stays in effect. [Isolated follow-up evidence](https://github.com/sasikarankobiga/reqviora-frontend/actions/runs/47512750420)

The release CI runs the compiled files on loopback, checks the requested entrypoint and first rendered frame at a 320 px login, and reloads at 1440 px. Chrome runs both the JavaScript and native Wasm entrypoints. Flutter 3.47.6 selects the JavaScript fallback from the Wasm bundle in Firefox. The smoke server sends JavaScript MIME for `.mjs` and `application/wasm` for `.wasm`; deployed hosts still need equivalent MIME and route-rewrite verification. Full authenticated journeys remain in the separate isolated workflow.

The latest [live backend credential run](https://github.com/sasikarankobiga/reqviora-backend/actions/runs/47321420541) passed Gemini and Stitch. Provider-enabled frontend verification still needs approved backend configuration for intake-to-export in Gemini and design-to-editable-save/reload/export in Stitch. The backend external input and SMTP workflow had no published runs at this checkpoint. Owner-provisioned English and Tamil audio and OCR endpoints, SMTP TLS sender and test recipient, private Supabase sandbox bucket and disposable users, PayHere sandbox merchant and callback, and an authenticated MCP client/grant are needed for the remaining provider checks. External invitation delivery also requires an authorized mailbox. [Provider inventory](https://github.com/sasikarankobiga/reqviora-backend/blob/ee3d82c403f21cfe1a9f85cbe93c0109db7790c1/docs/THIRD_PARTY_PROVIDER_INVENTORY.md)

## 2026-12-05 isolated workflow separation

The cross-account real HTTP suite passed in workflow [47489652707](https://github.com/sasikarankobiga/reqviora-frontend/actions/runs/47489652707). Its subsequent Chrome run failed waiting for the OTP input. The available browser error does not identify the server response. The workflow now runs HTTP and Chrome acceptance on separate fresh hosted runners, each with its own PostgreSQL, Mailpit and backend process. This removes shared test state and possible rate-budget interference without changing authentication, provider settings, the backend pin or rate limits. Both jobs remain required for workflow success; fail-fast is disabled to preserve independent evidence. The revised workflow needs a new green run.

## 2026-12-05 cross-account HTTP acceptance extension

The isolated Flutter repository smoke now registers and email-verifies a second synthetic ordinary account, completes its real OTP login, and verifies that the first account's project and privacy request are absent from its lists. It requires 403 or 404 for direct access to the first account's project, document metadata/download, approved revision, official ZIP, and personal privacy receipt/download. The second account must remain authenticated after these denials. Mail selection is scoped to the intended recipient. This extends actual HTTP acceptance, not the multi-user rendered-browser matrix; the new test requires its own successful isolated workflow before it can be marked passed.

## 2026-12-05 master acceptance update

The frontend smoke workflow pins backend `ee3d82c403f21cfe1a9f85cbe93c0109db7790c1`. The isolated job uses PostgreSQL, Mailpit, Chrome and disposable accounts. The frontend starts with browser cookie and CSRF recovery, separates providers by authentication generation, and uses the existing Studio and canonical Blueprint APIs. The protected demo and production have separate configuration and approval.

The current privacy contract accepts legacy approved holds and the newer waiting, executing, completed, and failed states. A request in review, on hold, or in the waiting period can be cancelled using its revision. Administrator approval displays the returned status. The current backend reports that deletion execution is disabled. There is no frontend execution action.

Administrator AI usage keeps the last applied filters while paging. The request-count regression measures two first-page requests and one request for each subsequent page. This verifies one fewer request per page. Chrome smoke records startup to login, OTP submission to projects and cookie restore to project route. These are single-run measurements on an isolated runner.

The standard frontend workflow gates the analyzer, full automated suite, JavaScript and Wasm builds, and G1 fixtures. The separate isolated workflow exercises browser OTP, locale selection, project creation, profile edits, cookie-based restoration of a project route, ordinary-user denial on the administrator privacy route, deletion request and cancellation, and logout. It also verifies the exact official Blueprint ZIP and reads a generated personal ZIP. The browser uses isolated mail. Payments and live AI are disabled in that workflow.

The expanded isolated workflow also checks wrong-code rejection in Chrome, cross-account access denial over HTTP, and one- and two-screen builder journeys in independent jobs. The builder jobs check persisted draft readback and restoration of the review route. The ordinary browser job emits three elapsed-time samples from Flutter's structured integration report. The samples measure one run on its CI runner and provide a baseline for repeat measurements.

### Module acceptance matrix

Automated coverage includes unit, widget, contract and isolated HTTP tests. Browser entries below identify the exercised scope. External-provider entries describe prerequisites for the remaining live test.

| Module | Status | Automated or contract evidence | Browser or external acceptance |
|---|---|---|---|
| Authentication | Implemented — acceptance pending | Sign-in, verification and session coverage | Isolated Chrome ordinary-user flow. Production HTTPS and account edge cases pending |
| OTP | Implemented — acceptance pending | Challenge, resend countdown, Retry-After and validation regressions | Isolated Chrome rejects a wrong code and accepts a fresh code after resend. Full expiry browser matrix pending |
| Administrator MFA | Implemented and verified | Locally generated QR, route authorization and immediate session invalidation tests | Isolated Chrome enrollment, invalid code rejection, MFA login and overview, two-administrator recovery, replay denial and login with the replacement authenticator |
| Session management | Implemented — acceptance pending | Token, refresh and CSRF regressions | Isolated Chrome memory reset, cookie recovery and logout. Physical restart and concurrent authenticated tabs pending |
| User dashboard | Implemented — acceptance pending | Search, pagination and empty-state widgets | Isolated Chrome projects view. Full responsive matrix pending |
| Project management | Implemented — acceptance pending | Role, validation and persistence tests | Isolated creation and entry. Cross-account project mutations pending |
| Idea & Sources | Implemented — acceptance pending | Source intake and validation tests | Isolated intake entry and document parsing. Full manual, audio and file matrix pending |
| Voice | Blocked — external dependency | Recorder, audio picker and adapter contracts | Isolated Chrome selection and cancellation. Authorized English and Tamil transcription and microphone permission scenarios pending |
| Documents | Implemented — acceptance pending | Isolated PDF, DOCX and TXT upload, parse and authenticated downloads | Rendered browser file selection and rejection matrix pending |
| OCR | Blocked — external dependency | Consent and adapter tests, backend synthetic gateway smoke | Authorized provider-enabled browser scan pending |
| Gemini | Blocked — external dependency | Frontend job tests and prior live backend adapter | Provider-enabled generation, editing and persistence in Chrome pending |
| Durable AI recovery | Implemented — acceptance pending | Timeout, 404, original-key recovery and stale account tests | Real Chrome shared-origin contention. Physical restart and live provider recovery pending |
| Stitch | Blocked — external dependency | Import, mapping, duplicate and race tests and prior live backend adapter | Provider-enabled generation through editable save and refresh pending |
| Eight-step Builder | Implemented — acceptance pending | Step validation, edit and persistence widgets | One- and two-screen Chrome journeys reach review, reload the review route and verify saved drafts. Live AI and larger projects pending |
| Interactive Preview | Implemented — acceptance pending | Device, history and interaction widgets | Cross-browser visual and keyboard acceptance pending |
| Design Workspace | Implemented — acceptance pending | Layout, draft and asset safety tests | Large-project and device-specific browser verification pending |
| Blueprint | Implemented — acceptance pending | Canonical mapping and validation coverage | Real isolated validation and approval. Full review and revision browser journey pending |
| Second Brain | Implemented — acceptance pending | Manifest, relationships and editable property checks | Official ZIP inspected. Remaining browser formats pending |
| Export | Implemented — acceptance pending | Exact revision, repeated bytes and SHA-256 verification | Official ZIP and personal ZIP verified in isolated HTTP. Remaining format and browser journey pending |
| Sharing | Implemented — acceptance pending | Permissions and session-safety tests | Full multi-user browser journey pending |
| Invitations | Implemented — acceptance pending | Validation, role and repository tests | Authorized external invitation delivery and acceptance pending |
| MCP | Blocked — external dependency | Scoped grant and access contracts | Authorized external client and endpoint pending |
| Payments | Blocked — external dependency | Checkout, authoritative status, reconciliation and refund regressions | PayHere sandbox merchant and callback pending |
| Subscriptions | Implemented — acceptance pending | Plan and entitlement regressions | Sandbox payment-to-entitlement transition pending |
| Administrator modules | Implemented — acceptance pending | Privacy, billing, status and admin widgets | Ordinary-user denial and authorized overview covered. Complete billing, consent and private storage journeys need configured fixtures |
| Audit | Implemented — acceptance pending | API and admin views | Administrator-role browser audit section rendered. Audit filtering and more event types pending |
| Privacy | Implemented — acceptance pending | Lifecycle, reauthentication, revision and download checks | Isolated Chrome deletion request and cancellation. Administrator approval exercised through regression fixtures |
| Consent | Implemented — acceptance pending | Policy-version and history regressions | Browser publication, acceptance and withdrawal matrix pending |
| Security | Implemented — acceptance pending | Role checks, stale response, route and asset tests | Isolated role denial and logout. Staging security and broader multi-account acceptance pending |
| Database compatibility | Implemented — acceptance pending | Backend native CI and isolated PostgreSQL migrations and integration | Production migration and rollback rehearsal pending |
| Reference IDs | Implemented — acceptance pending | Validated server references where available | `GET /api/admin/ai-usage/attempts` exposes UUID correlation fields only. Privacy receipts expose request and user UUIDs without readable reference fields |
| English localization | Implemented — acceptance pending | Existing widgets and current privacy/admin strings | Locale switch and representative Chrome journey |
| Tamil localization | Implemented — acceptance pending | Tamil privacy receipt at 320 px and bilingual Builder regressions | Chrome switching verified. Application-wide language review pending |
| Responsive design | Implemented — acceptance pending | All eight Builder steps render at 320, 375, 390, 768, 1024, 1200, 1440 and 1920 px in English and Tamil widget tests. The compact header prevents overflow from the Tamil logout label | Full application-wide browser viewport matrix pending |
| Accessibility | Implemented — acceptance pending | Labeled administration controls, live status announcements and English/Tamil semantics for complete and incomplete Builder checks | Full keyboard, screen reader and contrast audit remains open |
| Performance | Implemented — acceptance pending | Admin paging request count measured | Isolated timing samples. Large-project and browser memory profiles pending |
| Browser compatibility | Implemented — acceptance pending | Web build gates and browser adapter tests | Chrome smoke. Broader Edge, Firefox and Safari coverage pending |
| JavaScript build | Implemented and verified | Exact baseline frontend CI release build | See the follow-up signed-out release runtime check |
| Wasm build | Implemented and verified | Explicit baseline Wasm release build | See the follow-up signed-out release runtime check. Authenticated Wasm runtime acceptance pending |
| Frontend/backend integration | Implemented — acceptance pending | Exact backend pin, contracts and isolated smoke | Provider-enabled and remaining administrator journeys pending |
| External provider acceptance | Blocked — external dependency | Prior live Gemini and Stitch backend adapters | Frontend needs provider-enabled isolation. SMTP, voice, OCR, Supabase, PayHere and MCP need authorized service configuration |
| Release readiness | Implemented — acceptance pending | Builds, tests and representative isolated flows | Staging, deployed rollback, policy and retention approval, and production owner authorization pending |

Local development and a scoped academic demonstration can use the verified isolated flows. Full functional demonstration, staging and production remain gated by the unexecuted browser and live-provider acceptance above. Use approved secret stores and disposable records for external checks. Keep production data, provider credentials and the protected demo outside this workflow.

Updated: 2026-12-04 (Asia/Colombo)

## Latest cross-repository verification batch

Work started from frontend `8003f98e4733510506087b8689fc04119980beeb` and backend `7c1b473ec29bf969b22ca175da62223f39c08936`. Both changes target `Varmitha`. The older results below describe their own checkpoints.

- Project AI usage now shows the server-reported remaining token allowance when available. The backend exposes `Retry-After` to configured browser origins, and the project usage page honors the delay for manual retries and refresh. The API client preserves the existing manual retry model.
- Studio can resume a previously acknowledged builder-assist job within the same tab and account/project scope. It fetches server status and keeps the job receipt through the editor's explicit save. A refresh before the submission response arrives still needs server-side job discovery for recovery.
- Backend Release build succeeded. The local backend suite ran 455 passing tests with 12 skips, including a new CORS integration test for allowed and excluded origins. The Flutter suite passed all 940 tests. The G1 schema, fixture, OpenAPI inventory, and RBAC checks passed.
- The earlier live Gemini run passed. In the same run, Stitch discovery, generation and screen retrieval reached HTML asset download, which returned HTTP 401. The asset recovery already on backend `Varmitha` still needs a credentialed live rerun. The live workflow requires the protected `develop` verification environment or an authorized isolated local configuration. [Provider verification, attempt 2](https://github.com/sasikarankobiga/reqviora-backend/actions/runs/47276379508/attempts/2)
- Deployment decisions require isolated-browser acceptance with disposable accounts, SMTP and OTP, provider and PayHere sandbox verification, administrator and privacy tests under real roles, and owner approval. The protected demo was outside this batch.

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

### Follow-up verification results

| Check | Result |
|---|---|
| Frontend source | `a3c2bb99f54c3bd21bc188fc112cf45fbaf5db36`. 934 local Flutter tests passed, with zero failures or skips reported. CI passed on Flutter 3.47.6, including analysis, tests, release compilation and G1. |
| Backend API test fixtures | 252 passed, 0 failed, 1 skipped against backend `767725d7df4626f78e9486d940bb8deb339174aa`. Backend CI passed. |
| SQL Server provisioning | All 25 EF migrations applied to a fresh acceptance LocalDB database. The two independent requirement-review scripts then provisioned the review store. |
| Isolated backend HTTPS | `/health/live` and `/health/ready` returned 200. `GET /api/policies` returned 200 with unpublished policies omitted. Anonymous history returned 401. Credentialed CORS preflight returned 204 for `https://localhost:3011`. |
| Public browser navigation | Headless Chrome and Edge loaded and hard-refreshed `/policies/privacy` over trusted HTTPS. All 28 direct-load and refresh checks across 320, 375, 430, 768, 1024, 1440 and 1920 pixel widths observed HTTP 200 from the live policy API. These checks measured route, TLS and API behavior. |
| Remaining live acceptance | Authenticated user and administrator journeys, visual checks across widths, SMTP, AI providers, OCR, voice, PayHere, external MCP, backup/restore and deployed rollback remain pending. |

The isolated HTTPS listeners were stopped after testing. The acceptance database remains separate for follow-up. The protected demo environment was outside these checks.

[Frontend source CI](https://github.com/sasikarankobiga/reqviora-frontend/actions/runs/47285655500) · [Backend CI](https://github.com/sasikarankobiga/reqviora-backend/actions/runs/47263020258)
