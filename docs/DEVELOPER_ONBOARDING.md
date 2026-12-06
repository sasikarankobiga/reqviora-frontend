# REQVIORA V10 developer onboarding

This guide applies to the integrated Flutter Web application, not the historical standalone frontend package. Use it alongside the [Frontend Run Guide](REQVIORA_FRONTEND_RUN_GUIDE.md).

## Prerequisites

- Git, Chrome, Python 3 and Flutter 3.47.6 (confirm the current CI pin).
- The .NET SDK specified in the backend global.json.
- Authorized repository access and an assigned development branch.
- An isolated database, trusted HTTPS certificates and disposable test identities.
- Provider credentials only through approved backend configuration or secret stores.

## Repository setup

From a new workspace:

```powershell
git clone https://github.com/sasikarankobiga/reqviora-frontend.git
git clone https://github.com/sasikarankobiga/reqviora-backend.git
```

In each checkout, fetch origin, select the exact assigned branch (case-sensitive), and inspect git status and git rev-parse HEAD. Never discard another developer's changes. Use a fast-forward-only pull only when the worktree is clean and the upstream is correct.

Check the pinned backend ref in .github/workflows/isolated-backend-smoke.yml to identify the verified frontend/backend pair. Do not assume independently updated branches are compatible.

## Frontend setup

Run from the folder containing pubspec.yaml:

```powershell
flutter --version
flutter doctor
flutter pub get
flutter gen-l10n
flutter analyze --no-pub
flutter test --no-pub
```

Do not regenerate the integrated project with flutter create. Flutter Web is the supported application target; mobile and desktop design profiles are previews.

## Connected development

Use isolated frontend port 3011 and backend port 5266. Keep protected demo ports 3001 and 5265 and their databases, accounts, projects and exports untouched.

Follow the [Frontend Run Guide](REQVIORA_FRONTEND_RUN_GUIDE.md) for trusted HTTPS, exact CORS origins, backend migration and separate review-store provisioning. Configure the actual isolated API origin and REQVIORA_LOCAL_DEMO=false. Both /health/live and /health/ready must succeed before acceptance.

Use disposable accounts to exercise registration, email verification, OTP sign-in, My Projects, Idea & Sources, all eight Builder steps, preview and export. Administrator MFA requires an authorized test administrator. Simulated checkout belongs only in the explicitly configured isolated environment. Do not execute real payments.

## Source map

| Location | Responsibility |
|---|---|
| lib/core | Configuration, network and session adapters |
| lib/app | Routing, global theme and shared UI |
| lib/features | Feature domain, application, data and presentation |
| test | Unit, widget and contract tests |
| integration_test | Browser acceptance |
| scripts/ci | Browser and release checks |
| contracts/g1 | Contract pack validation |
| docs | Run guides and readiness evidence |

Trace changes from the affected screen through providers, repository adapters and backend contracts. Preserve the locked V10 flow and project-specific styling.

## Team contribution workflow

1. Confirm scope and coordinate overlapping work.
2. Record the exact frontend/backend revisions and reproducible defect or acceptance criteria.
3. Implement a focused change and add regression coverage.
4. Run the relevant analyzer, tests and builds; consult [Isolated Backend Smoke](ISOLATED_BACKEND_SMOKE.md) and the current workflow.
5. Review git diff and git status. Remove temporary files; exclude credentials, tokens, OTPs, private documents and personal data.
6. Commit meaningful changes and push to the assigned branch without force.
7. Verify remote CI and use the pull request checklist. Obtain approval before merging or deploying.

Record executed, failed, skipped and blocked checks separately. Do not report fixture-based success as live-provider or production acceptance.

## Troubleshooting

| Symptom | First check |
|---|---|
| Missing pubspec.yaml | Open the actual frontend root. |
| API unreachable | Check the configured origin, port and liveness. |
| Readiness 503 | Check database and review-store provisioning. |
| Refresh redirects to login | Check HTTPS trust, cookie policy, origins and session expiry. Never disable CSRF or secure cookies. |
| HTTP 429 | Respect server retry intervals. |
| Provider unavailable | Check approved configuration; report missing prerequisites. |
| Unexpected remote changes | Coordinate with the teammate; do not overwrite their commits. |

Report defects using sanitized synthetic reproduction data. Report suspected credential exposure privately to the repository owner.

## Onboarding checklist

- [ ] Repository access and exact assigned branches verified.
- [ ] Compatible frontend/backend pair identified.
- [ ] SDKs and dependencies installed.
- [ ] Isolated database and HTTPS setup approved.
- [ ] Relevant checks executed.
- [ ] Disposable account and project flow exercised.
- [ ] Team review and environment protection rules understood.

This checklist describes onboarding goals, not completed acceptance evidence.
