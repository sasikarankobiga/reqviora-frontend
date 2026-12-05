# V10 Studio integration handoff

The `Varmitha` baseline was fast-forwarded to the shared `develop` and `Kobiga` merge commit `1fb1aad`. This incorporates team profile editing and image controls, administrative project counts, maximized preview, and the V10 UI integration from [PR #29](https://github.com/sasikarankobiga/reqviora-frontend/pull/29).

The V10 Studio is available under `/projects/{id}/studio/input` and `/projects/{id}/studio/1` through `/studio/8`. The authenticated app retains the existing server-backed Source Review, Guided Builder, and Preview routes for projects using those workflows. Browser-local demo mode is opt-in through `REQVIORA_LOCAL_DEMO`.

The matrix reflects backend `Varmitha` at `767725d7df4626f78e9486d940bb8deb339174aa`. Step 8 exposes the read-only projection and separately saves a canonical Blueprint using confirmed requirement links. Some Studio properties are preview-only. Gemini and Stitch require backend configuration and separate live acceptance.

| Feature | Backend contract | Authorization | Verification and gap |
|---|---|---|---|
| Current Studio draft | `GET /api/projects/{id}/drafts/current` returns `draft` and `concurrencyToken`. `PUT` sends merged `draft.studioV7` and `expectedConcurrencyToken` and returns the new token. | Project read or edit permission, respectively | Mock HTTP tests cover preserving existing Guided Builder fields and refusing a save after an invalid load. `studioV7` is a separate editor payload. Canonical mapping remains open. |
| Project identity | `GET /api/projects/{id}` returns the project DTO with its UUID. | Project member | Studio checks the returned project ID before enabling writes. |
| Approval and exports | The canonical draft validation, approval and export APIs require a current draft and an approved revision for official export. | Server-authorized project roles | Existing repository and widget tests cover these contracts. Studio working-draft snapshots and ZIPs are labeled separately. |
| Studio Blueprint projection and mapping | `GET /api/projects/{id}/blueprints/studio-preview` returns the draft version, projection, and issues. `POST /api/projects/{id}/blueprints/map-studio` takes `{expectedConcurrencyToken,links:[{screenId,feature,requirementIds}]}` and returns the saved draft. | Project read and write permissions, respectively | Step 8 prompts for one confirmed requirement per feature. The server validates all links, enforces the draft token and rejects edits to approved drafts. Run server validation before approval. |
| Browser sessions | `POST /api/auth/browser/login`, `GET /api/auth/browser/csrf`, `POST /api/auth/browser/refresh`, `POST /api/auth/browser/logout`. | Credentialed browser requests, HttpOnly cookies and `X-CSRF-Token` | Contract tests cover OTP challenge, cold restore, single refresh rotation, logout, and account isolation. Live HTTPS browser verification requires an isolated deployment. |
| AI and private sources | `POST /api/projects/{id}/documents/{documentId}/parse` extracts locally. `POST /api/projects/{id}/documents/{documentId}/ocr` requests cloud OCR. `POST /api/projects/{id}/blueprints/generate` generates locally unless the body includes `useAi:true`. | Project permissions and current external AI policy acceptance for provider calls | Studio prompts before requesting OCR. Blueprint generation offers local and AI actions. Live provider acceptance requires an isolated configured environment. |
| Billing and administration | Backend pricing, hosted PayHere checkout, status and administrator APIs. | Project permissions and administrator MFA as required | Existing frontend contract tests exercise repositories. Live PayHere, entitlements and admin verification require an isolated configured environment. |
| Privacy Center | `GET /api/privacy/requests`, `POST /api/privacy/exports`, authenticated ZIP download, deletion request and revision-aware cancellation. | Authenticated account plus password reauthentication for creation | Connected UI shows expiry and `approved_hold` accurately, prevents duplicate submissions, and never exposes destructive execution. Repository regression tests pass. |
| Policy Center | `GET /api/policies`, `GET /api/policies/me`, `POST /api/policies/me`, `GET /api/policies/me/history?offset=&limit=`. | Published text is public. Decisions and history require authentication. | Displays backend text, version and SHA-256. Acceptance applies to the displayed version; external AI consent can be withdrawn. The backend requires a separate account process for terms or privacy withdrawal. Live acceptance requires approved policy publication. |
| Administrator privacy | Pending deletion list and `POST /api/admin/privacy/deletions/{id}/approve`. | Administrator session with MFA | Pagination, explicit approval-hold confirmation, expected revision, 403/self-approval and 409 recovery are connected. No deletion execution control exists. |
| Project and administrator AI usage | Project summary/quota and administrator summary/attempt endpoints. | Project owner or administrator with MFA | Project usage shows the remaining token allowance when supplied. Configured browser origins can read `Retry-After`; project usage disables manual retries during that window. Unknown token counts retain their existing display. |
| Billing reconciliation | Modern and legacy reports plus revision-aware server-provided actions. | Administrator with MFA | Legacy is read-only. Only returned actions can be submitted; 409 requires review. The UI never infers entitlement state or creates charges/refunds. |
| Private storage review | Cursor-paged inspection and object transition history. | Administrator with MFA | UTC day, dry-run/logical quarantine confirmation, opaque cursor resume, incomplete inventory, provider failure and history are connected. No physical deletion control exists. |
| AI job continuity | Existing submit, status and cancel routes. Browser recovery stores only account-scoped job/project UUIDs. | Authenticated account; server enforces job ownership | Refresh resumes the same job without resubmission. Prompts and credentials are not stored. Project discovery is not fabricated; status lookup remains server authoritative. |
| Studio builder-assist recovery | Existing submit and status routes plus `GET /api/ai/jobs/builder-assist/receipt?projectId={projectId}` with the original `Idempotency-Key`. | Browser account and project scope, plus server authorization | Origin storage retains the opaque key before submission and keeps the acknowledged job ID through explicit draft save, subject to the existing receipt expiry. A Web Lock coordinates submissions from tabs on that origin. A missing receipt keeps the original submission unresolved. An explicit check can recover a delayed acknowledgement without sending a new AI request. |

## Run on Windows

Start the authorized isolated backend checkout with a dedicated development database and approved environment configuration. From the backend root:

```powershell
dotnet run --project .\src\Reqviora.Api --no-launch-profile --urls https://localhost:5266
```

From the frontend root:

```powershell
flutter pub get
flutter build web --release --dart-define=REQVIORA_API_BASE_URL=https://localhost:5266 --dart-define=REQVIORA_LOCAL_DEMO=false
```

Serve `build/web` at `https://localhost:3011` with a trusted development certificate and allow that exact origin in backend CORS configuration. Both origins must be HTTPS and same-site for `SameSite=Lax` cookies. Configure your release host to rewrite client routes to `index.html` and serve existing assets directly. LAN use requires a trusted certificate for the approved host and appropriate private-subnet firewall rules.
