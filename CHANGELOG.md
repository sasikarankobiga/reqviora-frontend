# REQVIORA V10 changelog

Development checkpoints are not published releases. Dates identify evidence checkpoints, not production deployment dates.

## Unreleased — 2026-12-06

### Added

- Structured bug and feature reporting templates and an expanded pull request review checklist.
- Developer onboarding, user and administrator manuals, and a reusable 42-scenario UAT checklist.
- Isolated simulated checkout with fixed test outcomes, server-backed receipts, transaction history and entitlement verification.
- Browser session acceptance covering simultaneous tab reloads, browser restart and cross-tab logout.

### Fixed and hardened

- Password-reset credential consumption and session revocation verification.
- Payment response, AI job ownership, builder recovery, navigation suggestions, import and export response validation.
- Voice transcript and document extraction response validation; safer error messages.
- Backend SMTP envelope validation and private storage signed URL object-identity validation.
- Isolated integration workflow pins and checks the intended backend revision.

### Verification

The last established combined checkpoint is frontend 98cea8b81e32c0d0ee4040904da146736bca8e07 with backend dbf3567d40dd6588f1620a04872861ed92d3f8c1. Later team changes and documentation commits require their own evidence. See [release notes](docs/RELEASE_NOTES.md).

## Earlier V10 checkpoints

- 2026-12-04: isolated HTTP and Chrome acceptance with registration, OTP, project persistence, draft approval and ZIP retrieval.
- 2026-12-05: expanded administrator MFA enrollment and recovery, cross-account HTTP isolation, multi-screen Builder and compiled browser runtime coverage.
- 2026-12-06: password-reset browser acceptance, live Gemini and Stitch adapter verification, simulated checkout and session follow-up.

Historical details and exact evidence are retained in [V10 release acceptance](docs/V10_RELEASE_ACCEPTANCE_2026-12-04.md).

## Release policy

Record exact frontend/backend revisions, executed checks, skips, known defects, environment scope and required approvals before tagging or deploying a release. Do not infer live-provider or production acceptance from isolated CI. No release tag or deployment is created by updating this changelog.
