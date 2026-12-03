# V10 Studio integration handoff

The `Varmitha` baseline was fast-forwarded to the shared `develop` and `Kobiga` merge commit `1fb1aad`. This incorporates team profile editing and image controls, administrative project counts, maximized preview, and the V10 UI integration from [PR #29](https://github.com/sasikarankobiga/reqviora-frontend/pull/29).

The V10 Studio is available under `/projects/{id}/studio/input` and `/projects/{id}/studio/1` through `/studio/8`. The authenticated app retains the existing server-backed Source Review, Guided Builder, and Preview routes for projects using those workflows. Browser-local demo mode is opt-in through `REQVIORA_LOCAL_DEMO`.

| Feature | Backend contract | Authorization | Verification and gap |
|---|---|---|---|
| Current Studio draft | `GET /api/projects/{id}/drafts/current` returns `draft` and `concurrencyToken`. `PUT` sends merged `draft.studioV7` and `expectedConcurrencyToken` and returns the new token. | Project read or edit permission, respectively | Mock HTTP tests cover preserving existing Guided Builder fields and refusing a save after an invalid load. `studioV7` is a separate editor payload. Canonical mapping remains open. |
| Project identity | `GET /api/projects/{id}` returns the project DTO with its UUID. | Project member | Studio checks the returned project ID before enabling writes. |
| Approval and exports | The canonical draft validation, approval and export APIs require a current draft and an approved revision for official export. | Server-authorized project roles | Existing repository and widget tests cover these contracts. Studio working-draft snapshots and ZIPs are labeled separately. |
| Browser sessions | Backend reference exposes `/api/auth/browser/login`, `/api/auth/browser/refresh`, and `/api/auth/browser/logout`. | HttpOnly cookies and the backend CSRF contract | The frontend still uses its token-based session flow. Cookie integration and live refresh verification remain open. |
| AI and private sources | Backend project-scoped voice, document and extraction APIs. AI jobs report their lifecycle through the backend job API. | Project permissions and processing consent | Existing API tests use doubles. Studio intake still includes local preparation. Live SMTP, Gemini, voice transcription, OCR, private storage and Stitch were not verified. |
| Billing and administration | Backend pricing, hosted PayHere checkout, status and administrator APIs. | Project permissions and administrator MFA as required | Existing frontend contract tests exercise repositories. Live PayHere, entitlements and admin verification require an isolated configured environment. |

## Run on Windows

Start the authorized isolated backend checkout with a dedicated development database and approved environment configuration. From the backend root:

```powershell
dotnet run --project .\src\Reqviora.Api --no-launch-profile --urls http://127.0.0.1:5266
```

From the frontend root:

```powershell
flutter pub get
flutter run -d chrome --web-hostname 127.0.0.1 --web-port 3011 --dart-define=REQVIORA_API_BASE_URL=http://127.0.0.1:5266 --dart-define=REQVIORA_LOCAL_DEMO=false
```

Allow the actual frontend origin in backend CORS configuration. LAN use requires binding to the explicitly approved LAN interface and allowing inbound TCP 3011 and, if exposed to clients directly, 5266 from the private subnet. Use HTTPS when testing secure-cookie sessions or microphone access on a LAN origin. Configure your release host to rewrite client route requests to `index.html` and serve existing assets directly.
