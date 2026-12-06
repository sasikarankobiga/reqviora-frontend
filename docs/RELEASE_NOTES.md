# REQVIORA V10 — Development checkpoint release notes

**Checkpoint date:** 2026-12-06. This document describes verified development evidence and remaining release gates, not a public production release.

## What changed

- Connected authentication: ordinary-user email OTP, password-reset browser acceptance and administrator MFA.
- Browser sessions: secure server-managed cookies, CSRF exchange, cross-tab coordination and isolated restart/reload acceptance.
- Project workflow: My Projects, Idea & Sources, eight-step Studio, interactive preview, draft validation and supported exports.
- AI: Gemini structured output and Stitch design generation, retrieval and editable import passed live backend adapter tests on an earlier authorized revision. Frontend live-provider journeys remain separate.
- Billing: explicitly simulated checkout with approved, declined and cancelled outcomes, history, receipts, and project entitlement checks. No raw card input or real charge is required for this simulator.
- Safety: response validation, account-scoped recovery, SMTP envelope validation and signed storage URL validation.
- Team handover: [developer onboarding](DEVELOPER_ONBOARDING.md), [user manual](USER_MANUAL.md), [administrator manual](ADMINISTRATOR_MANUAL.md) and [UAT checklist](UAT_CHECKLIST.md).

## Established verification baseline

| Evidence | Exact revision / result |
|---|---|
| Frontend | 98cea8b81e32c0d0ee4040904da146736bca8e07 — [CI passed](https://github.com/sasikarankobiga/reqviora-frontend/actions/runs/47613969920) |
| Backend | dbf3567d40dd6588f1620a04872861ed92d3f8c1 — [CI passed](https://github.com/sasikarankobiga/reqviora-backend/actions/runs/47613340272) |
| Paired acceptance | [8/8 isolated jobs passed](https://github.com/sasikarankobiga/reqviora-frontend/actions/runs/47613969951): HTTP, browser, builder, multi-builder, admin, password-reset, payment and session |
| Live AI adapters | [Gemini and Stitch passed](https://github.com/sasikarankobiga/reqviora-backend/actions/runs/47607929668) on backend develop 21489231cfa02ee66240dfadd0f3458dc8a71a14; other modes skipped |

The supplied completion report recorded 1,428 frontend tests passed, one opt-in skip; 571 backend xUnit tests passed, eight opt-in skips; 236 contract and 31 native review-store checks. No failures were reported for that baseline. These counts belong to that checkpoint, not to all subsequent commits.

The later backend checkpoint 7be67457a120f4d5b485f9812d1354ca449895fc adds expired-session and administrator MFA restore tests; [its backend CI passed](https://github.com/sasikarankobiga/reqviora-backend/actions/runs/47615491280). The frontend documentation checkpoint 695d29ce77e4019e295a74ab6b0140c7fded1a28 had CI in progress and integration queued when inspected. Do not represent this newer pair as jointly verified without a matching acceptance run.

## Subsequent verified session and provider checkpoint

Frontend a25dd235eb96117d557e9914d9d8920d09e96f6d passed [push CI](https://github.com/sasikarankobiga/reqviora-frontend/actions/runs/47615577184) and [8/8 isolated acceptance jobs](https://github.com/sasikarankobiga/reqviora-frontend/actions/runs/47615577165), paired with backend 7be67457a120f4d5b485f9812d1354ca449895fc ([backend CI](https://github.com/sasikarankobiga/reqviora-backend/actions/runs/47615491280)). The supplied report records 1,430 frontend and 573 backend xUnit tests passed, zero failures, one and eight skips respectively, plus 236 contract and 31 native review-store checks.

Refresh handling distinguishes temporary failures and HTTP 429 from authentication rejection, honors Retry-After and limits repeated refresh requests. The reported [Chrome session acceptance](https://github.com/sasikarankobiga/reqviora-frontend/actions/runs/47615577165/job/145974839504) covers 45 physical route reloads, concurrent Builder reloads, restart retrieval, cross-tab logout and administrator MFA.

[Fresh live backend Gemini and Stitch checks](https://github.com/sasikarankobiga/reqviora-backend/actions/runs/47615158253) passed; credential probes and PayHere readback were skipped. Authenticated browser AI and hosted provider acceptance remain outstanding. Later trusted HTTPS and cross-tab diagnostics require exact-candidate verification; see [UAT evidence](V10_UAT_EVIDENCE_2026-12-06.md). No LAN or production acceptance is implied.

## Remaining gates and known limitations

- Authenticated browser journeys using genuine Gemini and Stitch results through human review, editing, persistence and supported export.
- Hosted SMTP, OCR, voice and private storage acceptance with approved endpoints and disposable resources.
- Reverify route refresh and expiry on the final trusted HTTPS candidate; earlier isolated route acceptance passed.
- PayHere sandbox authorization and recurring subscription business decisions.
- LAN and trusted HTTPS hosting acceptance, exact CORS origins and owner-approved deployment.
- Any remaining privacy, retention and security approvals.

## Scope and release decision

For the established paired baseline: development GO; scoped demo GO using disposable accounts and explicitly simulated payments; full live demo NO-GO; production NO-GO pending required gates. A later revision or deployment needs its own sign-off.

Use isolated development ports 3011/5266. Do not modify protected demo ports 3001/5265, databases, accounts, projects or exports. Do not bypass protected provider workflows, expose credentials or initiate real payments.

For installation and rollback guidance see [Frontend Run Guide](REQVIORA_FRONTEND_RUN_GUIDE.md). Before a deployment, record the exact paired artifacts, configuration, database compatibility, health checks and owner approval. This documentation does not perform a deployment or create a release tag.
