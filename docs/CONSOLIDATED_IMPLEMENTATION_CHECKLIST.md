# REQVIORA consolidated implementation checklist

2026-12-09 — final submission verification. Work on the existing Kobiga branches only.

## Final submission checkpoint

- [x] Fetched both remote candidate heads and verified that the local candidates matched. Backend was `4da116756f06b8774e63ac0c7bc4b834ee8b5a60` and frontend was `8c76b4b25331991c65c7a2218db5116713c19421`.
- [x] Confirmed automatic full CI on both Kobiga branches with push-triggered runs. Backend Debug/Release, both native database suites, contracts, audit, secret scan and the production Docker build passed. Frontend static analysis, Flutter tests, JavaScript and Wasm builds, browser launch checks and G1 contracts passed. This evidence applies to the fetched commits above. [Backend CI](https://github.com/sasikarankobiga/reqviora-backend/actions/runs/48308022515) · [Frontend CI](https://github.com/sasikarankobiga/reqviora-frontend/actions/runs/48308147161)
- [x] Localized Studio color-dialog labels, RGB controls and actions, and the voice-language selection labels. Confirmed the selected values stay `en-US` and `ta-LK`, and that the color dialog preserves the caller-supplied label and chosen color. Four focused Flutter tests passed. Application-wide localization review and server-owned diagnostic wording remain open.
- [x] Recorded operational activation, isolated verification and the remaining requirements for PostgreSQL/Supabase, backup/recovery, OCR, ClamAV, environment configuration and permanent deletion. [Backend completion report](https://github.com/sasikarankobiga/reqviora-backend/blob/63fdd8976869c0db55269fa44d64b27ae70b53df/docs/handover/DOC-08_Completed_and_Pending_Work.md)
- [x] Updated the isolated workflow checkout and SHA assertion to backend `63fdd8976869c0db55269fa44d64b27ae70b53df`. Backend commit contains the completion report and has the same application/workflow source as the backend baseline. Both final backend workflows started. [Backend push run](https://github.com/sasikarankobiga/reqviora-backend/actions/runs/48310781438) · [Backend manual run](https://github.com/sasikarankobiga/reqviora-backend/actions/runs/48310852156)
- [ ] Verify exact-head frontend CI, all eight paired integration jobs and the manual Profile Picker Browser Tests workflow after publication. A local profile-picker attempt ran out of memory compiling tests before execution. Use the GitHub Actions result for the final profile-picker gate. [Frontend Actions for Kobiga](https://github.com/sasikarankobiga/reqviora-frontend/actions?query=branch%3AKobiga)
- [ ] Get product sign-off on action-level traceability, requirement edit impact and remaining Guided Builder/Studio contract decisions. Existing checks cover requirement-to-screen coverage, saved graph references and versioned export packages.
- [ ] Close hosted service, database, approved backup/restore and deletion-policy gates before claiming production readiness. Isolated CI uses disposable resources. Hosted acceptance, permanent deletion and real payment activation are outside the evidence recorded here.

The remaining sections record the implementation-first cycle. The checkpoint above supersedes cycle-era CI, localization and source-discovery status.

## Completed or delivered in source
- [x] Admin free project allowance: backend and frontend merged; existing billing policy retained.
- [x] Localization phases 01–03 merged; phase 04 and follow-up diagnostics, export, voice and review labels delivered on Kobiga. Full coverage not certified.
- [x] Baseline integration pins backend 9dcdf277592698252d4516da1552297f839d1a42. Frontend 6700d619 passed both full and 8-suite isolated CI before the temporary mode.
- [x] Temporary branch-scoped full-suite batching; no tests deleted; existing manual integration and backend dispatch retained. See IMPLEMENTATION_FIRST_CI.md.
- [x] Backend reciprocal component hierarchy and iterative cycle traversal fix plus added regression case: af15acdff46b8c20dedd9adbe607926e9e0026b6. Lightweight Release build and secret scan passed on this code; regression not run yet.
- [x] OCR gateway, antivirus, migration preflight, production Compose, backup preparation: existing backend source/docs, not operational activation. See backend docs/handover/DOC-08_Completed_and_Pending_Work.md.

- [x] Local Studio quality message templates (layout count, duplicate element, narrow tap target) localized; user-authored names and unknown messages preserved. Final source correction `ad557a4`, regression case `e8453cc`, review action labels and missing-value fallbacks `ba1cd64`. Full-suite verification deferred.

- [x] Screen deletion cleanup distinguishes navigation targets from component behavior targets; added separate regression scenario. Existing assertions unchanged. Full suite deferred.

- [x] Backend canonical Studio mapping now validates explicit same-screen Show / hide and Enable / disable component targets; empty legacy targets retain self-target semantics. Backend a2c75ee48b5bfb205d4c11bda5a97d79ed2b0755; added regression cases, final result pending.
- [x] Screen removal fix frontend 18dce222cb54de06da4abefd66b9ccde8956814c passed lightweight analyzer; new widget regression not executed by that job.

**CI coordination:** Backend PR #83 was opened while implementation mode is active. Its PR-triggered full suite is preserved and may run on each PR update. Do not merge temporary workflow guards. Coordinate remaining branch work and restore full automatic checks before merging; no PR checks are disabled.

- [x] Public release API origin validation extracted and hardened; deployment handoff documents approved inputs and final gates. Actual origin and hosting remain unconfigured; added focused regression cases.

- [x] Localized the three known Studio projection diagnostic messages; unknown backend messages remain unchanged.

## Open implementation/review
- [ ] Complete systematic remaining localization review (including dynamic quality findings and server-owned messages); do not translate API values or user-authored content.
- [ ] Review exact Guided Builder vs existing Studio/Blueprint contracts; do not create a duplicate workflow without agreed scope. Second Brain action-level traceability and impact rules require product decisions.
- [ ] Recover/review any Dec 9 local-only Codex privacy source from the trusted PC; not present in inspected Git history. Do not overwrite unknown local work.
- [x] Submission candidate backend pinned to `4da116756f06b8774e63ac0c7bc4b834ee8b5a60` (restored full CI); exact-pair acceptance pending.

## Blocked or operational (not closed by code changes)
- [ ] Owner/legal decisions and independent hold/provider/object/backup authority for deletion. Keep production deletion blocked.
- [ ] Provider configuration/authorized live acceptance: AI, Stitch, voice, OCR, SMTP, storage, antivirus; approved credentials and isolated environment required.
- [ ] Authorized database migration history, backups and restore, production configuration and deployment; hosting was explicitly held, no real payment enabled.
- [ ] Independent review and release approval.

## Final gate (only after implementation batch is complete)
- [x] Restore automatic full CI on both Kobiga branches; manual dispatch retained; original test steps preserved. Full verification still pending.
- [ ] Run exact final backend full CI and frontend full CI plus all eight isolated jobs against the pinned final backend; include existing profile-picker manual browser suite. Fix failures without changing or suppressing tests. Record real outcomes and existing opt-in skips separately.
- [ ] Merge through normal PR workflow with all required checks and preserve Kobiga branches. No production release until external/policy gates are explicitly resolved.

This is an open checklist, not a production sign-off. Full final CI has not been run on this implementation batch.
