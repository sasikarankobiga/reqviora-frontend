# REQVIORA consolidated implementation checklist

2026-12-09 — implementation-first cycle. Work on existing Kobiga branches only. Status records source delivery separately from verification.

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
