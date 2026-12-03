# V10 Studio integration handoff

The `Varmitha` baseline was fast-forwarded to the shared `develop` and `Kobiga` merge commit `1fb1aad`. This incorporates team profile editing and image controls, administrative project counts, maximized preview, and the V10 UI integration from [PR #29](https://github.com/sasikarankobiga/reqviora-frontend/pull/29).

The V10 Studio is available under `/projects/{id}/studio/input` and `/projects/{id}/studio/1` through `/studio/8`. The authenticated app retains the existing server-backed Source Review, Guided Builder, and Preview routes for projects using those workflows. Browser-local demo mode is opt-in through `REQVIORA_LOCAL_DEMO`.

Browser session and input contracts were checked against backend `Varmitha` commit `55777484638eb53a2ed027d983cec3a75982c033`. Backend commit `fa2295eb2e20146346c6fba6e6d012115d35ead4` adds a read-only Studio Blueprint projection that Step 8 can display. Step 8 also links to canonical generation and approval. Persisting a reviewed projection and mapping Studio theme, assets and custom interactions remain open. The backend reports Stitch as unavailable.

| Feature | Backend contract | Authorization | Verification and gap |
|---|---|---|---|
| Current Studio draft | `GET /api/projects/{id}/drafts/current` returns `draft` and `concurrencyToken`. `PUT` sends merged `draft.studioV7` and `expectedConcurrencyToken` and returns the new token. | Project read or edit permission, respectively | Mock HTTP tests cover preserving existing Guided Builder fields and refusing a save after an invalid load. `studioV7` is a separate editor payload. Canonical mapping remains open. |
| Project identity | `GET /api/projects/{id}` returns the project DTO with its UUID. | Project member | Studio checks the returned project ID before enabling writes. |
| Approval and exports | The canonical draft validation, approval and export APIs require a current draft and an approved revision for official export. | Server-authorized project roles | Existing repository and widget tests cover these contracts. Studio working-draft snapshots and ZIPs are labeled separately. |
| Studio Blueprint projection | `GET /api/projects/{id}/blueprints/studio-preview` returns the draft version, projected Blueprint, and mapping issues. | Project reader | The Step 8 preview displays the server projection without writing it to the canonical Blueprint. |
| Browser sessions | `POST /api/auth/browser/login`, `GET /api/auth/browser/csrf`, `POST /api/auth/browser/refresh`, `POST /api/auth/browser/logout`. | Credentialed browser requests, HttpOnly cookies and `X-CSRF-Token` | Contract tests cover OTP challenge, cold restore, single refresh rotation, logout, and account isolation. Live HTTPS browser verification requires an isolated deployment. |
| AI and private sources | `POST /api/projects/{id}/documents`, `POST /api/projects/{id}/documents/{documentId}/parse`, and `POST /api/projects/{id}/input-intelligence/voice/transcribe`. Saved Studio text opens the existing consent-gated requirements extraction and candidate review flow. | Project permissions and processing consent | Studio exposes document parsing and transcription. Live SMTP, Gemini, voice transcription, OCR, private storage and Stitch were not verified. |
| Billing and administration | Backend pricing, hosted PayHere checkout, status and administrator APIs. | Project permissions and administrator MFA as required | Existing frontend contract tests exercise repositories. Live PayHere, entitlements and admin verification require an isolated configured environment. |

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
