# Kobiga frontend follow-up

This change builds on Varmitha PR #38, retaining its brand asset controls and cumulative preview. Studio steps now use Theme (3), Logo & brand assets (4), Components & navigation (5), and Connections & interactions (6). Existing draft fields remain unchanged; navigationPlacement is optional and defaults to Auto for older drafts. The preview-only device choice does not modify the project target or draft. Navigation placement is local Studio design metadata, not a server-approved Blueprint mapping.

The previous PR #38 test failed with a ListTile Material ancestor assertion; the theme switch now has a transparent Material ancestor and brand/theme tests exercise separate widgets. The step labels in regression tests are updated to match the requested order. CI must pass on this candidate before merging into develop.

Remaining release gates: full localization and profile image/browser coverage, live document/voice/Gemini/Stitch providers, cross-reload AI job recovery, canonical Blueprint persistence and theme/assets/interaction mapping, approved revision end-to-end verification, V11 admin layout and server-backed free allowance/payment status, full responsive browser and payment testing. No backend changes, invented API routes or simulated approval/payment success are included.
