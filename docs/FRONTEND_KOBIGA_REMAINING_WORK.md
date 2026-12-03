# Kobiga frontend follow-up

This change builds on Varmitha PR #38, retaining its brand asset controls and cumulative preview. Studio steps now use Theme (3), Logo & brand assets (4), Components & navigation (5), and Connections & interactions (6). Existing draft fields remain unchanged; navigationPlacement is optional and defaults to Auto for older drafts. The preview-only device choice does not modify the project target or draft. Navigation placement is local Studio design metadata, not a server-approved Blueprint mapping.

The previous PR #38 test failed with a ListTile Material ancestor assertion; the theme switch now has a transparent Material ancestor and brand/theme tests exercise separate widgets. The step labels in regression tests are updated to match the requested order. CI must pass on this candidate before merging into develop.

Remaining release gates: full localization and profile image/browser coverage, live document/voice/Gemini/Stitch providers, cross-reload AI job recovery, canonical Blueprint persistence and theme/assets/interaction mapping, approved revision end-to-end verification, V11 admin layout and server-backed free allowance/payment status, full responsive browser and payment testing. No backend changes, invented API routes or simulated approval/payment success are included.

## Follow-up

Added account/project-scoped tab-session AI job reference recovery (no credentials or prompt persisted), removed duplicate Flow selector from Step 7, removed manual preview state chips while retaining saved state data, added read-only indicators and guarded controls, improved profile and compact Studio language access, and surfaced pricing/payment status and unavailable allowance data without fabricating entitlement. New unit test covers reference isolation. CI and full browser checks remain required.

Unresolved: complete localization coverage, live provider and deployment tests, canonical Blueprint persistence/approved export workflow (requires supported backend write contract), V11 allowance/entitlement data (current account DTO only exposes projectCount), and full browser QA. The tab recovery only covers acknowledged job IDs; an ambiguous submission before a receipt still requires server-side idempotency/reconciliation. No production secrets or backend changes.

## Backend-contract follow-up

Read-only inspection of backend develop a72a30e confirmed POST /api/projects/{id}/blueprints/map-studio. Frontend offers explicit confirmed requirement mapping and concurrency-token guarded canonical save. Existing canonical approval and export workflow remains the authorized route. Contract test added; live provider, deployed session and complete browser approval/export tests remain release gates. No backend writes.

## Verification follow-up

Fixed the analyzer lint reported for e717895. Dashboard navigation, quota text, card state, profile smoke and step labels now have additional Tamil localization coverage. The isolated workflow pins backend a72a30e and extends real HTTP coverage for display-name edit, profile image upload/replacement/removal, TXT upload/parse, quota/access, confirmed manual requirements, canonical Studio mapping, validation, approval lock and official ZIP download. Chrome smoke adds language switching and profile edit. These are newly added tests, not confirmed pass results. Provider flags remain disabled in isolated CI; no real provider or payment calls or backend writes are performed outside the disposable fixture. PDF/DOCX/OCR, microphone transcription, real Gemini/Stitch, PayHere, deployed session restore, broader localization and authorized per-user admin quota remain release gates.
