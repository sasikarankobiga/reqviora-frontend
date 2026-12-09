# REQVIORA consolidated implementation checklist

## Current academic submission scope — 09 December 2026

This decision supersedes inconsistent historical holds below.

| Item | Disposition |
| --- | --- |
| OCR hosted live verification | **DEFERRED — Future Production Activation** |
| ClamAV target activation | **DEFERRED — Future Production Activation** |
| Existing OCR/scanner implementation, configuration and automated tests | Retained; not a live activation claim |
| Mandatory file security | Retained; rejected or unscanned files must not be treated as accepted |
| Voice live English/Tamil acceptance | Open; must not be deferred under the OCR/ClamAV decision |
| Second Brain and localization | Continue implementation and verification |
| Payment | Dummy mode |
| Hosting | HOLD |

Added English/Tamil unavailable-service guidance to Studio upload and extraction and legacy Prebuilder upload. Errors never imply successful upload, scanning or extraction. Backend authorization, consent and mandatory scan behavior are unchanged. Existing local demo behavior is not evidence of live scanning.

The previous frontend candidate `31045a7` failed static analysis on one missing brace in Second Brain impact traversal ([run](https://github.com/sasikarankobiga/reqviora-frontend/actions/runs/48332701077)); corrected the reported lint without suppressing analysis. Added focused unavailability message regression tests. The paired workflow references backend `9c40f6d7ef43f2e6af2e8e954654f83e732f2486`. Final comprehensive exact-head CI and independent review remain required. Academic readiness is not yet certified; production readiness remains separate and open.

## Continuation — read-only Second Brain impact review

- Implemented an advisory requirement → feature → screen → component → action → route/direct destination view from an integrity-verified approved snapshot. The UI is English/Tamil; IDs, approved revisions, archive bytes and existing API contracts are preserved.
- Reciprocal ownership checks exclude unrelated components/actions and mismatched navigation sources. Added unit regressions for unrelated actions, missing data, duplicate identity and route ownership.
- Explicit action-to-requirement assignments and automatic edit propagation remain separate product decisions. This view does not mutate or approve any revision.
- Exact-head checks and independent review are required before merge.

## Continuation — prebuilder, administration and legacy workspace

- Localized input validation, source notices and counts, voice feedback, document headings, review summaries, incident priority/status presentation, and legacy Blueprint instructions and operation notices. API values and authored content remain unchanged.
- Added localization regression assertions for input validation and incident status.
- Integration pins backend candidate `057565bad2f6cd61236bad7d72a693e0c5077149`. Exact-head checks and application-wide acceptance remain open.

## Continuation — MCP access management localization

- Localized remaining grant status, empty and authorization labels, duration, metadata labels, confirmation descriptions, credential safety guidance, and operation feedback. The feedback is resolved at render time so switching locale does not repeat a grant request. API IDs, credential content, callbacks, access restrictions, and existing security tests are preserved.
- Added a Tamil-to-English widget regression covering revocation failure, translated confirmation, stable grant identity and suppression of private server diagnostics.
- Source and regression test delivered together; exact-head Flutter analysis, tests and paired checks are required before accepting the change.

## Master reconciliation checkpoint — 09 December 2026

| State | Work | Evidence or gate |
| --- | --- | --- |
| Completed | Reconcile the previously verified frontend | PR #85 merged into `develop` at `6228deddde50b44994480fcd54020649ce85f021`. Post-merge frontend full CI and all eight paired integration suites passed. [PR #85](https://github.com/sasikarankobiga/reqviora-frontend/pull/85) · [Full CI](https://github.com/sasikarankobiga/reqviora-frontend/actions/runs/48317988239) · [Paired checks](https://github.com/sasikarankobiga/reqviora-frontend/actions/runs/48317988129) |
| Completed | Fix supported frontend recovery paths | Incident edit conflicts show localized guidance, block writes with the stale revision, and conceal the incident on session change. Second Brain load failures update when the locale changes, and reload recovers normally. AI policy consent supports English and Tamil controls and safe conflict messaging. Seven focused widget tests passed. |
| Completed | Localize remaining labels in affected paths | Localized storage review, revision/restore prompts, account and demo warnings, voice limits, Second Brain, MCP revision selection, and builder feature coverage. Policy text, user-supplied values, IDs and API enum values stay as supplied. |
| Completed | Pin the exact backend candidate | Checkout and SHA assertion both reference `4e577d8dfe011789f8553475c4f910cd3c0c40c0`. [Backend PR #84](https://github.com/sasikarankobiga/reqviora-backend/pull/84) · [Backend phase register](https://github.com/sasikarankobiga/reqviora-backend/blob/4e577d8dfe011789f8553475c4f910cd3c0c40c0/docs/handover/DOC-08_Completed_and_Pending_Work.md) |
| Pending at commit time | Exact-head CI and merge | Check the two builds, all eight paired jobs, and manual profile picker. Require an independent PR review before merging and run post-merge checks on `develop`. Automatic full testing is active. [Actions for Kobiga](https://github.com/sasikarankobiga/reqviora-frontend/actions?query=branch%3AKobiga) |
| Pending | Full localization and user acceptance | The source sweep covered auth, administration, billing and payments, Builder and Studio, workspace, Second Brain, project and prebuilder modules. Remaining copy is concentrated in the legacy authoring, prebuilder, admin and MCP screens, plus dynamic diagnostics. Full Tamil screenshot/overflow and accessibility acceptance is open. |
| Blocked | Action-level requirement and edit-impact rules | The backend validates route ownership. Product must define explicit action-to-requirement mapping semantics, propagation, duplicate handling and approval severity before stricter validation is introduced. |
| Blocked or deferred | Hosted providers and production configuration | Approved service credentials and infrastructure, live DB history and backup, production policy and independent release acceptance are outstanding. Hosting stays on hold. |

## Historical submission checkpoint

- [x] Fetched both remote candidate heads and verified that the local candidates matched. Backend was `4da116756f06b8774e63ac0c7bc4b834ee8b5a60` and frontend was `8c76b4b25331991c65c7a2218db5116713c19421`.
- [x] Confirmed automatic full CI on both Kobiga branches with push-triggered runs. Backend Debug/Release, both native database suites, contracts, audit, secret scan and the production Docker build passed. Frontend static analysis, Flutter tests, JavaScript and Wasm builds, browser launch checks and G1 contracts passed. This evidence applies to the fetched commits above. [Backend CI](https://github.com/sasikarankobiga/reqviora-backend/actions/runs/48308022515) · [Frontend CI](https://github.com/sasikarankobiga/reqviora-frontend/actions/runs/48308147161)
- [x] Localized Studio color-dialog labels, RGB controls and actions, and the voice-language selection labels. Confirmed the selected values stay `en-US` and `ta-LK`, and that the color dialog preserves the caller-supplied label and chosen color. Four focused Flutter tests passed. Application-wide localization review and server-owned diagnostic wording remain open.
- [x] Recorded isolated verification and the remaining requirements for PostgreSQL/Supabase, OCR, ClamAV, environment configuration and permanent deletion. The encrypted PostgreSQL backup and separate restore passed with synthetic data. [Backend completion report](https://github.com/sasikarankobiga/reqviora-backend/blob/f728a3609c41bfd7421ec4957c02981759ce4369/docs/handover/DOC-08_Completed_and_Pending_Work.md)
- [x] Updated the isolated workflow checkout and SHA assertion to backend `f728a3609c41bfd7421ec4957c02981759ce4369`. That revision contains the completion report, encrypted recovery evidence and two narrowly scoped history-scan fingerprints. Its application source matches the fetched backend baseline.
- [x] Ran the manual Profile Picker Browser Tests on `792eff3`. All 10 browser tests passed in GitHub Actions after the local Flutter browser runner ran out of memory during compilation. [Profile Picker run](https://github.com/sasikarankobiga/reqviora-frontend/actions/runs/48311112460)
- [ ] Verify the full CI, all eight paired integration jobs and the profile-picker job on the published frontend head. [Frontend Actions for Kobiga](https://github.com/sasikarankobiga/reqviora-frontend/actions?query=branch%3AKobiga)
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
