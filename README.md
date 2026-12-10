# REQVIORA V10 — Connected Flutter Web frontend

REQVIORA is a requirements and project design workspace with an eight-step Studio, interactive prototype, supported exports and authorized administration. The connected frontend uses the [.NET backend](https://github.com/sasikarankobiga/reqviora-backend) for authentication, authorization, persistence and provider integrations.

## Start here

| Task | Guide |
|---|---|
| Set up both repositories | [Developer onboarding](docs/DEVELOPER_ONBOARDING.md) |
| Run connected development | [Frontend run guide](docs/REQVIORA_FRONTEND_RUN_GUIDE.md) |
| Use the application | [User manual](docs/USER_MANUAL.md) |
| Administer authorized resources | [Administrator manual](docs/ADMINISTRATOR_MANUAL.md) |
| Record acceptance | [UAT checklist](docs/UAT_CHECKLIST.md) |
| Review release evidence | [Release notes](docs/RELEASE_NOTES.md), [changelog](CHANGELOG.md) |
| Transfer ownership | [Project handover](docs/PROJECT_HANDOVER.md) |

## Development quick start

Install the Flutter version pinned by current CI, Chrome, and the .NET SDK specified by the backend global.json. Run from the directory containing pubspec.yaml:

```powershell
flutter doctor
flutter pub get
flutter gen-l10n
flutter analyze --no-pub
flutter test --no-pub
```

Do not regenerate the existing project with flutter create. Local development defaults to frontend `http://127.0.0.1:58423` and backend `http://127.0.0.1:5265`. Use the same host spelling for both. Use an authorized development database and `REQVIORA_LOCAL_DEMO=false`. The isolated CI suites continue to use ports 3011/5266 and disposable databases. Browser session restoration uses server-managed Secure, HttpOnly cookies and CSRF exchange; use trusted HTTPS for environments where the browser does not support secure loopback cookies. Flutter Web is the application target; mobile and desktop design profiles are previews.

## Application workflow

Verified account and email OTP → My Projects → Create Project → Idea & Sources → Studio steps 1–8 → Preview → Validation and supported export.

External AI, OCR, transcription and hosted storage require approved configuration. Simulated checkout is isolated and never accepts real card details. Administrator actions require server authorization and MFA. Review release notes for exact evidence and outstanding live browser/deployment gates.

## Contribution

Follow [CONTRIBUTING.md](CONTRIBUTING.md), preserve team changes, and verify the exact frontend/backend revision pair. Isolated acceptance does not establish production readiness.

## Historical documentation

The following historical V4/V9/V10 package notes are retained for reference only. Their commands, ports, local account behavior, and verification claims do not describe the current connected environment.

<details>
<summary>Historical source package notes</summary>

# REQVIORA — Flutter Web Frontend V4 (Clean Architecture)

Web workspace for the REQVIORA design/Second Brain project. Uses the **.NET SDK 10.0.400** backend REST API; Flutter is a separate Dart toolchain and is NOT built by Visual Studio's C# compiler.

## Layering

- `lib/core/`: Configuration, network adapter and in-memory authentication session.
- `lib/features/*/domain/`: Models, repository contracts and platform abstractions.
- `lib/features/*/application/`: Riverpod providers/use-case coordination.
- `lib/features/*/data/`: API, browser file-picker and download adapters.
- `lib/features/*/presentation/`: REQVIORA dashboard, forms, editor views and safe mock renderer.
- `lib/app/`: Navigation, theme, responsive sidebar and common design components.

Browser adapters use conditional imports so `flutter test` on the VM can select no-op platform stubs. **Flutter Web only** is the approved application target; Web/Mobile/Desktop are preview profiles inside it.

## Local run

```powershell
cd reqviora-frontend
flutter doctor
flutter create . --platforms=web --project-name reqviora_frontend
flutter pub get
flutter analyze
flutter test
flutter run -d chrome --web-port 5310 --dart-define=REQVIORA_LOCAL_DEMO=false --dart-define=REQVIORA_API_BASE_URL=http://127.0.0.1:5265
```

First start the backend using its Visual Studio 2026 F5 launch profile. Browser URL: `http://localhost:5310`.

To test real Identity account registration/login in local dev, set `REQVIORA_LOCAL_DEMO=false` and use the backend with demo mode disabled (default). Access and refresh tokens live in memory and are discarded on browser refresh/sign-out. The frontend includes refresh/retry, OTP login, password recovery/reset, email verification and authenticator MFA setup; the connected backend must expose the matching `/api/auth`, `/api/account-security` and `/api/security/mfa` routes.

## Functional journey in this milestone

`Dashboard → Create Project → Overview → Input Studio (text, TXT/DOCX upload) → Local rule suggestions + owner review → Builder Steps 01–08 → Template Blueprint + Mock Preview → Validation → Draft ZIP`.

The appearance, responsive sidebar, cards and screens follow the approved REQVIORA purple/blue design system. **No synthetic success or approval state is displayed for unimplemented services.**

## Pending product functionality

Tamil/English transcription, external AI, AI UI generation, revision history, complete permission invitations, MCP handoff and the remaining Super Admin mutations/monitoring require confirmed backend contracts. Browser-audio preview, a local graphical route canvas and a safe local documentation viewer are still frontend work; they are not described as backend-blocked. The component editor now includes theme tokens/modes, screen access roles, editable local Blueprint preview, nested draft preservation, autosave, accessibility and approval locks. See `docs/FRONTEND_COMPLETION_AUDIT.md` for package-level evidence and blockers.


---

## V10 Source Package Documentation

The following documentation describes the supplied standalone source package. Its runtime instructions and verification claims have not yet been verified against this integrated repository.

# REQVIORA V9 — Reference-Style Flutter Web Frontend

**Frontend-only project**. Full Flutter Web source, reusable UI components, image assets, source-level 8-step workflow, local account screens and on-device project/draft storage. Original API-backed integration modules remain in the source, but are not used by the default frontend-only experience.

## Quick start (Windows)

1. Extract this ZIP into a folder with sufficient free disk space.
2. Open the folder containing `pubspec.yaml`.
3. Double-click `RUN_REQVIORA_WINDOWS.bat` or run:

```powershell
flutter pub get
flutter run -d chrome --web-port 5311
```

Visit `http://localhost:5311`. The site begins at **Log in**. Choose **Create account**, enter your full name, email and password, then enter the six-digit **local verification code displayed on the page**. Return to Log in. No backend is required.

**Important:** account sign-in, verification and recovery are stored and simulated only in this browser. There is no external email, server-side authorization, multi-device login, production password reset or real payment processing. Do not deploy this frontend as a secure multi-user service without a proper identity backend. Passwords are salted and hashed in browser storage, not stored as plaintext, but this is **not secure authentication** because storage is controlled by the browser user.

## Main pages and workflow

- `/login`, `/register`, `/verify-email`, `/forgot-password`, `/reset-password`
- `/projects` dashboard, search/filter, project create popup, project cards
- `/account` edit on-device profile, password reset shortcut and logout
- `/projects/:id/studio/input` idea, requirements and source filename references
- `/projects/:id/studio/1` Identity & Audience
- `/projects/:id/studio/2` Screens → Features → Prototype
- `/projects/:id/studio/3` Navigation and connected routes
- `/projects/:id/studio/4` Theme & Brand, fonts, logo, image assets
- `/projects/:id/studio/5` Component packs and overrides
- `/projects/:id/studio/6` Interactions and UI preview states
- `/projects/:id/studio/7` Layers, editable canvas, properties, flow, undo/redo, snapshots
- `/projects/:id/studio/8` Stepwise review, validation, quality checks and local Second Brain working-draft ZIP
- `/projects/:id/studio/settings` project-level editor preferences

Everything is project-specific; generated project theme never changes REQVIORA application colors.

## Design accuracy

The app uses the supplied purple/white REQVIORA screenshots as visual references. Original screenshots are in `design_references/step-01.webp` through `step-08.webp`. `assets/illustrations/` contains reusable assets and an extracted bulb illustration. UI controls, lists, and previews remain **real Flutter widgets**, not screenshot overlays. Different viewport sizes and data states naturally produce visual differences from static reference images.

## Scope limitations

- Only static/rule-based screen generation is available without a connected AI provider. The AI prompt is present but does **not** claim AI-generated content.
- Validation is based on local draft checks. Export is a project **working-draft reference ZIP**, not approved/production source code.
- Sharing by authenticated invitations, email delivery, cloud storage, server revisions and genuine admin actions are unavailable without a backend.
- On-device session and account storage cannot protect sensitive or confidential information. Export your data before clearing browser storage.
- New accounts have their own project storage namespace in the browser. Old V8 local sample projects are not automatically attached to new accounts.
- Project and draft records are stored as browser local storage: browser private mode or storage quotas can prevent persistence.

## QA and verification

`VERIFY_REQVIORA_WINDOWS.bat` runs Flutter static analysis, focused tests and a production web build. The creation environment did not have the Flutter SDK, so those commands have **not** been executed here. Structural delimiter scanning, import/path checks and ZIP validation were run locally; their results are recorded in `VERIFICATION_REPORT.md`.

Frontend-only local mode is the default. Source-compatible API/back-end mode (not verified as part of this deliverable) can be requested with `--dart-define=REQVIORA_LOCAL_DEMO=false` and the correct API origin. It requires a real backend and actual security testing before deployment.

## V10 upgrade
See V10_LOCKED_CHANGES_REPORT.md for all 12 approved corrections, limitations and verification status. Run RUN_V10_WINDOWS.bat; VERIFY_V10_WINDOWS.bat checks the build on an installed Flutter SDK.


</details>

## Windows Quick Start

### Prerequisites

- Git
- Flutter SDK
- Google Chrome
- Running REQVIORA backend

### Clone and run

    git clone -b Kobiga https://github.com/sasikarankobiga/reqviora-frontend.git
    cd reqviora-frontend
    .\RUN_V10_WINDOWS.bat

Alternatively:

    powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_frontend_web.ps1

Frontend URL: http://127.0.0.1:58423
Backend API: http://127.0.0.1:5265

The startup scripts use real backend integration with local demo mode disabled.

For a custom frontend port, configure the backend's exact `Cors:AllowedOrigins` and
`AccountLinks:BaseUrl` to that origin. Existing user secrets and environment overrides
take precedence over development defaults. A first-load 401 from
`/api/auth/browser/csrf` is expected when no session cookies exist; it does not prevent
registration or OTP login. See [the hybrid audit](docs/HYBRID_AUDIT_2026-12-10.md).

### Verification

    flutter analyze
    flutter test

Keep the backend running while using the frontend.
Never store backend credentials in frontend source code.
