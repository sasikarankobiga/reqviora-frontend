# REQVIORA V10 — Integrated project handover

Checkpoint: 2026-12-06. This is a development handover, not production authorization.

## Repository ownership and change control

- [Frontend (Flutter Web)](https://github.com/sasikarankobiga/reqviora-frontend)
- [Backend (.NET, PostgreSQL / SQL Server)](https://github.com/sasikarankobiga/reqviora-backend)
- Assigned development ref for this handover: refs/heads/Varmitha in both repositories.
- Coordinate overlapping changes with team members. Do not force-push or merge to main/develop without separate approval.

The frontend provides the unified connected user workflow and administrator interface; the backend owns authentication, authorization, persistence, provider integrations, billing, privacy and export contracts. Use the backend API contract as the authority for permissions and persisted state.

## Evidence and revision pairing

| Scope | Revision and evidence |
|---|---|
| Established frontend baseline | 98cea8b81e32c0d0ee4040904da146736bca8e07; [CI PASS](https://github.com/sasikarankobiga/reqviora-frontend/actions/runs/47613969920) |
| Established backend baseline | dbf3567d40dd6588f1620a04872861ed92d3f8c1; [CI PASS](https://github.com/sasikarankobiga/reqviora-backend/actions/runs/47613340272) |
| Paired integration | [8/8 isolated jobs PASS](https://github.com/sasikarankobiga/reqviora-frontend/actions/runs/47613969951) |
| Earlier authorized live AI adapter tests | [Gemini and Stitch PASS](https://github.com/sasikarankobiga/reqviora-backend/actions/runs/47607929668); not a browser or production gate |
| Later backend checkpoint | 7be67457a120f4d5b485f9812d1354ca449895fc; [backend CI PASS](https://github.com/sasikarankobiga/reqviora-backend/actions/runs/47615491280) |
| Frontend documentation checkpoint before this handover | 13da03d8f057f8e08b8210657e6eb6eb8f120c83; [frontend CI](https://github.com/sasikarankobiga/reqviora-frontend/actions/runs/47616390977) in progress; [integration](https://github.com/sasikarankobiga/reqviora-frontend/actions/runs/47616390978) queued when inspected |

The supplied completion report recorded 1,428 frontend and 571 backend xUnit tests passed, 236 contract checks and 31 native review-store checks for the established baseline. It reported one frontend and eight backend opt-in skips. Those numbers are historical evidence; recheck counts and all required runs for the exact candidate revisions. The integration workflow's backend checkout pin defines the tested pair, not the latest independent branch heads.

## Subsequent verified session and provider checkpoint

Frontend a25dd235eb96117d557e9914d9d8920d09e96f6d passed [push CI](https://github.com/sasikarankobiga/reqviora-frontend/actions/runs/47615577184) and [8/8 isolated acceptance jobs](https://github.com/sasikarankobiga/reqviora-frontend/actions/runs/47615577165), paired with backend 7be67457a120f4d5b485f9812d1354ca449895fc ([backend CI](https://github.com/sasikarankobiga/reqviora-backend/actions/runs/47615491280)). The supplied report records 1,430 frontend and 573 backend xUnit tests passed, zero failures, one and eight skips respectively, plus 236 contract and 31 native review-store checks.

Refresh handling distinguishes temporary failures and HTTP 429 from authentication rejection, honors Retry-After and limits repeated refresh requests. The reported [Chrome session acceptance](https://github.com/sasikarankobiga/reqviora-frontend/actions/runs/47615577165/job/145974839504) covers 45 physical route reloads, concurrent Builder reloads, restart retrieval, cross-tab logout and administrator MFA.

[Fresh live backend Gemini and Stitch checks](https://github.com/sasikarankobiga/reqviora-backend/actions/runs/47615158253) passed; credential probes and PayHere readback were skipped. Authenticated browser AI and hosted provider acceptance remain outstanding. Later trusted HTTPS and cross-tab diagnostics require exact-candidate verification; see [UAT evidence](V10_UAT_EVIDENCE_2026-12-06.md). No LAN or production acceptance is implied.

## Documentation index

| Audience | Resource |
|---|---|
| New developers | [Developer onboarding](DEVELOPER_ONBOARDING.md), [run guide](REQVIORA_FRONTEND_RUN_GUIDE.md) |
| Ordinary users | [User manual](USER_MANUAL.md) |
| Authorized administrators | [Administrator manual](ADMINISTRATOR_MANUAL.md) |
| Testers | [42-scenario UAT checklist](UAT_CHECKLIST.md), [isolated smoke guide](ISOLATED_BACKEND_SMOKE.md) |
| Reviewers | [Pull request checklist](../.github/pull_request_template.md), [bug report](../.github/ISSUE_TEMPLATE/bug_report.md), [feature request](../.github/ISSUE_TEMPLATE/feature_request.md) |
| Release owner | [Changelog](../CHANGELOG.md), [release notes](RELEASE_NOTES.md), [historical acceptance](V10_RELEASE_ACCEPTANCE_2026-12-04.md) |
| Integration engineers | [Studio integration matrix](V10_STUDIO_INTEGRATION_MATRIX.md), [backend handover (historical)](https://github.com/sasikarankobiga/reqviora-backend/blob/7be67457a120f4d5b485f9812d1354ca449895fc/docs/V10_BACKEND_HANDOVER.md) |

Historical guides may describe earlier revisions or environments; consult current source and exact-run evidence rather than assuming their statements remain current.

## Environment and data protection

Use isolated frontend/backend ports 3011/5266, trusted HTTPS and exact CORS origins. Check /health/live and /health/ready. Provision a dedicated database, migrations and the independent review-store schema following the run guide. Preserve UUID keys, reference IDs, and existing authorization boundaries. Keep protected demo ports 3001/5265 and their accounts, database, projects and exports unchanged. Use synthetic documents and disposable accounts. Never include secrets, OTPs, session cookies, card data or provider credentials in the handover.

Simulated payment belongs only in explicitly enabled isolated environments. Do not initiate real charges. Hosted integrations require approved configuration, consent and test resources.

## Outstanding acceptance and ownership

The following roles are proposed responsibilities, not assigned individuals.

| Gate | Responsible role | Evidence required |
|---|---|---|
| Exact candidate CI and paired integration | Development / QA | Green runs on the actual revision pair |
| Final trusted HTTPS session and cross-tab acceptance | Frontend / backend / QA | Exact-candidate authenticated browser regression results; earlier isolated route acceptance passed |
| Gemini and Stitch browser workflows | Integration / provider owner | Genuine provider results through review, save and supported export |
| Hosted voice, OCR, SMTP and private storage | Provider owner / QA | Authorized isolated live acceptance |
| PayHere sandbox and subscription policy | Product / payment owner | Approved scope and sandbox evidence if required |
| Privacy and retention policy | Product / privacy owner | Explicit policy and operational approvals |
| LAN / HTTPS and deployment | Infrastructure / release owner | Trusted origins, health, browser access, rollback readiness |

Protected provider workflows must not be bypassed. Record missing configuration by name only. If a gate is not executed, mark it blocked or not run.

## Release and rollback handoff

For the established baseline only: development GO; scoped demo GO for disposable accounts and explicitly simulated payments; full demo NO-GO; production NO-GO. Later candidates require their own verification.

Before any authorized rollout, record exact frontend/backend artifact revisions, configuration and database compatibility, reviewed migrations, backup and recovery arrangements, health and browser checks, and owner approval. Follow the run guide for frontend rollback; review backend and schema rollback separately with the database owner. Do not reverse migrations, delete data or restore incompatible artifacts without an approved recovery plan. No deployment or release tag is created by this document.

## Handover acknowledgement

- [ ] Repository access and assigned branches confirmed.
- [ ] Exact candidate pair and CI results reviewed.
- [ ] Manuals and UAT checklist transferred.
- [ ] Environment and provider configuration ownership agreed.
- [ ] Outstanding gates, risks and defect owners recorded.
- [ ] Backup, rollback and deployment approval process understood.

Receiving team / reviewer / date:

This checklist is intentionally unsigned. It is not evidence that acceptance or transfer has occurred.
