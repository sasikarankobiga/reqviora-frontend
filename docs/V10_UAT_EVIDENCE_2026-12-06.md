# V10 acceptance evidence for December 6, 2026

This record maps available evidence to the [42-scenario checklist](UAT_CHECKLIST.md). Manual release-owner sign-off remains open. Automated PASS applies to the stated disposable fixture and test surface. The linked evidence records the exact revisions.

## Scenario results

| Result | Checklist IDs | Evidence and scope |
|---|---|---|
| PASS | U01–U05 | Isolated Chrome verified registration, wrong and valid email OTP, password recovery, English/Tamil labels, profile saving and project persistence. The backend rejected verification and reset token reuse. [Browser matrix](https://github.com/sasikarankobiga/reqviora-frontend/actions/runs/47615577165) · [Backend CI](https://github.com/sasikarankobiga/reqviora-backend/actions/runs/47615491280) |
| PASS | S04–S09, S12–S13 | Isolated Chrome completed and reopened the Builder, checked persisted choices and exercised the configured navigation between two screens. [Builder](https://github.com/sasikarankobiga/reqviora-frontend/actions/runs/47615577165/job/145974839331) · [Multi-screen](https://github.com/sasikarankobiga/reqviora-frontend/actions/runs/47615577165/job/145974839520) |
| PASS | R01–R06 | Chrome exercised 45 physical reloads, same-account concurrent tabs, browser restart and peer-tab logout. Server-side tests covered expiry and revocation. [Session](https://github.com/sasikarankobiga/reqviora-frontend/actions/runs/47615577165/job/145974839504) · [Backend CI](https://github.com/sasikarankobiga/reqviora-backend/actions/runs/47615491280) |
| PASS | P01–P03 | Chrome verified simulated checkout, history, receipt and entitlement persistence. Backend tests verified attempt idempotency and rejected receipt access from another account. [Payment](https://github.com/sasikarankobiga/reqviora-frontend/actions/runs/47615577165/job/145974839517) · [Backend CI](https://github.com/sasikarankobiga/reqviora-backend/actions/runs/47615491280) |
| PASS | A01–A02 | Chrome verified administrator MFA enrollment and sign-in and denied ordinary-user access to administration. [Administrator](https://github.com/sasikarankobiga/reqviora-frontend/actions/runs/47615577165/job/145974839524) · [Browser](https://github.com/sasikarankobiga/reqviora-frontend/actions/runs/47615577165/job/145974839546) |
| PASS | U06–U07 | Chrome denied a second verified account access to the first account's project. Chrome also verified policy consent, withdrawal and privacy request cancellation. [U06](https://github.com/sasikarankobiga/reqviora-frontend/actions/runs/47622826215/job/145997524106) · [U07](https://github.com/sasikarankobiga/reqviora-frontend/actions/runs/47622826215/job/145997523963) |
| PASS | S01 | Chrome saved a typed source, edited and accepted one local-rule candidate, rejected another, and confirmed both decisions on server readback after entering the Builder. [Typed-source review](https://github.com/sasikarankobiga/reqviora-frontend/actions/runs/47629746972/job/146019307383) |
| NOT RUN | S02–S03, S10–S11, S14, R07, A03–A04 | Partial evidence and remaining checks are recorded below. |
| BLOCKED | L01–L07 | The missing prerequisites and browser checkpoints are below. [Live backend provider results](https://github.com/sasikarankobiga/reqviora-backend/actions/runs/47615158253) |

**Verified totals** — 27 PASS, 0 FAIL, 7 BLOCKED, 8 NOT RUN, 0 N/A.

## Remaining scenario coverage

The application and test revisions for the follow-up checks are frontend `647d5d4ba2622756b50732598617cab3cf422eeb` and backend `ed0ab4c7b490db99c5851a7005661e0ec5094ad7`.

| Scenario | Added checks and remaining evidence |
|---|---|
| S03 | Full voice and transcript review, including confirmation and rejection from recorded sources, remains open. |
| S02 | Isolated Chrome passed document picker cancellation and retry. The browser API client sent synthetic TXT, DOCX and PDF to the real backend and checked parsed evidence, authenticated byte-for-byte download, unsupported input and project scope. Source editor and requirement extraction review remain open. [Browser job](https://github.com/sasikarankobiga/reqviora-frontend/actions/runs/47629746972/job/146019307383) |
| S10, S11 | The Builder passed screen-frame drag, undo and redo, saved-position readback and working-draft ZIP export. Component property editing and authenticated approved-revision export remain open. [Builder job](https://github.com/sasikarankobiga/reqviora-frontend/actions/runs/47629746972/job/146019307256) · [Multi-screen job](https://github.com/sasikarankobiga/reqviora-frontend/actions/runs/47629746972/job/146019307358) |
| S14 | Approval and revision lifecycle still require combined browser evidence. |
| R07 | Release login checks include 320, 768 and 1440 pixel viewports and page-level horizontal overflow. Chrome verified that Tab moves focus from email to password at login. Full keyboard and responsive Builder acceptance remain open. [Release CI](https://github.com/sasikarankobiga/reqviora-frontend/actions/runs/47629746934) · [Browser job](https://github.com/sasikarankobiga/reqviora-frontend/actions/runs/47629746972/job/146019307383) |
| A03, A04 | Chrome showed simulated legacy reconciliation as read-only, loaded the empty AI usage report, ran storage inspection without quarantine or deletion, and displayed the empty pending privacy queue. Settlement and refund histories and populated monitoring still require browser evidence. [Administrator job](https://github.com/sasikarankobiga/reqviora-frontend/actions/runs/47629746972/job/146019307373) |

## Follow-up checks for U06 and U07

The [isolated integration workflow](../.github/workflows/isolated-backend-smoke.yml) now exercises these scenarios. The table above records the historical run. Record any follow-up result against the exact workflow run and revisions.

| Checklist ID | Isolated Chrome job | Required evidence |
|---|---|---|
| U06 | Session | After the owner signs out, verify and sign in a distinct disposable account in the same browser. Open the project overview and require the application's project request to return HTTP 404 without the fixture project name. |
| U07 | Browser | Review the published external AI policy version, accept and withdraw consent, and verify server readback after each decision. Submit and cancel a disposable privacy request and verify the displayed status. No AI call is needed for this check. |

The first U07 run found no published policy on the disposable backend. The browser job now publishes a synthetic External AI policy for this test and keeps live providers disabled. [Initial U07 fixture failure](https://github.com/sasikarankobiga/reqviora-frontend/actions/runs/47622313147/job/145995929906)

## Live browser acceptance

Use a fresh database, unique synthetic projects, disposable ordinary and administrator accounts, and an approved HTTPS origin. Sign in using the configured email OTP or administrator MFA. Keep provider credentials in the backend secret store. The existing live backend workflow exercises the adapters on `develop`. Browser acceptance needs an owner-approved isolated stack or an approved change to the credential-bearing workflow.

1. **Gemini (L01).** Set `AI__Enabled=true`, `AI__Provider=Gemini`, `AI__GeminiModel` and the secret `AI__GeminiApiKey`. From Idea & Sources, submit a unique synthetic brief. Ask for a login and booking workflow with two roles. In AI review and the Builder, check that provider output contains project-specific requirements, audiences, roles, features, journeys, screens and navigation. Edit a candidate, reject another, confirm the reviewed results, save, and reopen the project. Compare the confirmed draft with preview, validation and export. Check the project usage counters and administrator usage view for the completed job. Record the provider identifier, job state and export revision without saving provider payloads or tokens.
2. **Stitch (L02).** Set `Stitch__Enabled=true` and the secret `Stitch__ApiKey`. Start with confirmed requirements and two selected screens. Generate from the Builder and require a real provider job and editable imported components on both screens. Edit a component and generate a variant for one screen. Save and reopen, verify the unrelated screen and application theme, follow the configured login link in the prototype, and export the intended revision. Record the provider result state and imported component counts.
3. **Provider failure (L07).** Use dedicated disposable projects and an owner-approved staging fault or controlled provider failure. Verify loading and cancellation, a timeout or failure message, an explicit retry, and absence of duplicate jobs or false completion. Use a separate genuine successful run for the Gemini and Stitch release gates.

## Hosted and LAN prerequisites

| Gate | Required configuration |
|---|---|
| L03 hosted SMTP | `SMTP_HOST`, `SMTP_PORT`, `SMTP_USERNAME`, `SMTP_PASSWORD`, `SMTP_FROM_ADDRESS`, `SMTP_TEST_RECIPIENT`. The test recipient must be an approved disposable inbox. Verify receipt of registration, OTP and password-reset messages in that inbox. |
| L04 hosted OCR and voice | `OCR_ENDPOINT`, `OCR_PROVIDER`, `OCR_MODEL`, `OCR_API_KEY`, `VOICE_ENDPOINT`, `VOICE_MODEL`, `VOICE_API_KEY` and, if required by the approved voice adapter, `VOICE_RESPONSE_FORMAT`. Use synthetic scans and both English and Tamil speech samples. Verify editing and confirmation in the browser. |
| L05 private storage | `SUPABASE_ACCEPTANCE_URL` and `SUPABASE_ACCEPTANCE_SERVICE_KEY` for an approved staging project with a private `reqviora-acceptance` bucket. Check authorized reads, second-account denial, expiry, and removal of only this run's fixture objects. |
| L06 LAN HTTPS | An authorized host assigned `192.168.1.200`, a trusted certificate for its IP, and private Windows Firewall access to `3011` and `5266`. Use a disposable database and [LAN instructions](REQVIORA_FRONTEND_RUN_GUIDE.md#isolated-windows-lan-acceptance). Check live and ready health, exact-origin CORS, cookies, CSRF, SPA reload and OTP login on a separate desktop and mobile device. |

Keep recurring billing disabled pending owner decisions. Development and isolated scoped demo may use the verified fixtures. Full demo and production remain gated on hosted, live browser, LAN and manual sign-off evidence.
