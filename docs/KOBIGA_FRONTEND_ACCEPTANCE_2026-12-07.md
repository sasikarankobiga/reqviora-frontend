# Kobiga frontend acceptance follow-up — 2026-12-07

Scope: frontend only. Integrates PR #71 head `a309d672a3f9858cbff8de76bee54a77d4aa56bc` into existing Kobiga, preserving all earlier develop changes and the approved-draft HTTP 409 regression. The isolated CI checkout and identity check remain pinned to backend `7e442115d44cd5d83afe13dc40c0ed95291e7d13`. The expanded fixture is loopback-only; it is not a hosted voice or Gemini provider.

## Changes and verification

- Document and audio picker cancellation/retry; transcript editing and review retry; accepted requirements panel; canvas property editing and cleanup; approval/export history; admin billing and monitoring parsing; responsive and keyboard checks; expanded isolated browser coverage.
- The earlier Varmitha browser job `47658224256` failed during the second approval cycle after the server accepted the new draft. The revised test explicitly completes route disposal before external draft mutation and verifies the server's new open draft and version. This is a candidate fix, not a verified pass. Preserve the failing run as evidence and require the new exact-head CI to pass.
- Password-reset diagnostic and the existing Kobiga HTTP 409 test are retained. No backend, develop, main, or Varmitha ref is changed.

## Release gates still requiring evidence

- Latest combined CI, complete browser acceptance and independent review. Project invitations/permissions and real MCP client acceptance remain separate.
- Authorized hosted Gemini/Stitch browser workflow; real English/Tamil voice transcription and hosted OCR; hosted SMTP and private staging storage; live provider cancellation/retry. Isolated provider fixtures cannot satisfy these gates.
- Approved staging frontend/backend HTTPS origins, LAN/physical-device and accessibility/localization checks, and manual release sign-off. Keep real payment/recurring billing disabled until separately approved. No production deployment or credentials were added.
