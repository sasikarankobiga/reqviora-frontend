# REQVIORA V10 — User acceptance testing checklist

This is a reusable manual acceptance record, not a claim that tests have been executed. It supplements the historical [E2E matrix](REQVIORA_FRONTEND_E2E_TEST_MATRIX.md) and the [user manual](USER_MANUAL.md).

## Run details

- Run ID / date / tester:
- Frontend commit / backend commit:
- Environment and exact origins:
- Browser, OS, viewport and language:
- Authorized disposable user, second user and administrator references:
- Configured provider names (no credentials):
- Reviewer / release owner:

Use isolated ports 3011 and 5266, a separate database and synthetic project data. Do not change protected demo ports 3001/5265 or their resources. Use simulated payment only; live provider calls require prior authorization. Do not record OTPs, cookies, tokens, card details, private documents or secrets.

## Execution rules

Record the actual result, evidence link and status for each row. Status values: NOT RUN, PASS, FAIL, BLOCKED, or N/A (with reviewer-approved reason). PASS requires observed expected behavior. Unit, isolated browser, hosted provider and deployment evidence are distinct. Never promote an isolated result to a live result. Record the exact tested revisions. Retest fixes and retain the original failure reference.

## A. User, account and project

| ID | Action | Expected result | Status | Actual / evidence |
|---|---|---|---|---|
| U01 | Register disposable user and follow email link | Verified account; invalid or reused link rejected | NOT RUN | |
| U02 | Sign in, enter wrong then valid OTP | Invalid code denied; valid code opens My Projects | NOT RUN | |
| U03 | Request password reset and use link once | New password works; reused link rejected | NOT RUN | |
| U04 | Edit profile, switch English/Tamil | Saved profile and supported labels display correctly | NOT RUN | |
| U05 | Create, reopen and edit project | Server persists correct project and permitted changes | NOT RUN | |
| U06 | Use second account to open first account's restricted project | Access denied; no private data displayed | NOT RUN | |
| U07 | Review policy/consent and privacy request status | Current decisions and server status displayed accurately | NOT RUN | |

## B. Idea & Sources and Studio

| ID | Action | Expected result | Status | Actual / evidence |
|---|---|---|---|---|
| S01 | Enter idea and edit requirements | Confirmed requirements persist | NOT RUN | |
| S02 | Upload synthetic PDF/DOCX/TXT | Supported source parsed; extraction review available | NOT RUN | |
| S03 | Record, pause, resume, play and transcribe audio where offered | Authorized audio workflow and editable transcript | NOT RUN | |
| S04 | Step 1: define identity and audience | Selected values persist | NOT RUN | |
| S05 | Step 2: select screens and features | Selected screens/features persist | NOT RUN | |
| S06 | Step 3: configure navigation | Valid routes connect intended screens | NOT RUN | |
| S07 | Step 4: customize branding | Project-only theme/assets; global UI unchanged | NOT RUN | |
| S08 | Step 5: customize components | Component choices persist in supported preview | NOT RUN | |
| S09 | Step 6: configure interactions | Supported actions/states behave as configured | NOT RUN | |
| S10 | Step 7: edit canvas/layers | Supported edits appear in preview and persist on save | NOT RUN | |
| S11 | Step 8: review, validate and export | Blocking issues shown; supported export matches draft/revision | NOT RUN | |
| S12 | Revisit earlier steps and reopen project | Saved data and dependent preview remain consistent | NOT RUN | |
| S13 | Open prototype and follow all configured links | Intended screens reachable; no invalid navigation | NOT RUN | |
| S14 | Approve valid revision and attempt prohibited edit | Server enforces approval and immutability | NOT RUN | |

## C. Session and usability

| ID | Action | Expected result | Status | Actual / evidence |
|---|---|---|---|---|
| R01 | Refresh dashboard, settings and project pages | Valid session and intended route restored | NOT RUN | |
| R02 | Refresh each of eight Studio steps | Exact project, step and saved draft restored | NOT RUN | |
| R03 | Reload two tabs simultaneously | Separate routes restored without unauthorized access | NOT RUN | |
| R04 | Restart browser within valid session policy | Authorized session restores | NOT RUN | |
| R05 | Expire/revoke test session | Protected data inaccessible; sign-in required | NOT RUN | |
| R06 | Sign out in one tab | Peer tab loses authenticated access | NOT RUN | |
| R07 | Check desktop and narrow viewport, keyboard and localization | Essential controls usable; no blocked navigation | NOT RUN | |

## D. Simulated payment and administration

| ID | Action | Expected result | Status | Actual / evidence |
|---|---|---|---|---|
| P01 | Decline and cancel simulated checkout | No paid entitlement or real charge | NOT RUN | |
| P02 | Approve simulated checkout and reopen billing | Server-confirmed receipt, history and entitlement | NOT RUN | |
| P03 | Retry same attempt; access receipt with another account | No duplicate charge/entitlement; unauthorized receipt denied | NOT RUN | |
| A01 | Authorized administrator MFA enrollment/sign-in | Valid factor required; invalid factor denied | NOT RUN | |
| A02 | Ordinary user opens administrator route | Administrative access and data denied | NOT RUN | |
| A03 | Review simulated transaction and reconciliation | Correct labels and server-authorized actions only | NOT RUN | |
| A04 | Review AI usage, privacy, storage and audit | Accurate status; no unsupported destructive action | NOT RUN | |

## E. Separate live and hosting gates

| ID | Action | Expected result | Status | Actual / evidence |
|---|---|---|---|---|
| L01 | Authorized Gemini browser extraction and review | Genuine output reviewed, confirmed and persisted | NOT RUN | |
| L02 | Authorized Stitch generation/import/edit/navigation/export | Genuine assets and editable mapping; supported export | NOT RUN | |
| L03 | Hosted SMTP verification, OTP and recovery | Authorized recipient receives intended email | NOT RUN | |
| L04 | Hosted OCR and English/Tamil transcription | Real provider returns reviewable output | NOT RUN | |
| L05 | Authorized private storage round trip | Authorized access succeeds; cross-account access denied | NOT RUN | |
| L06 | LAN/HTTPS browser and API health checks | Trusted certificate, exact origins, live/ready and valid sessions | NOT RUN | |
| L07 | Provider error, cancellation and retry | Honest status; no fabricated result or duplicate submission | NOT RUN | |

PayHere sandbox and recurring subscription acceptance are separately scoped decisions. This checklist does not authorize real transactions, production deployment or destructive operations.

## Defect record

For every FAIL or BLOCKED row, record test ID, severity, reproducible steps, expected/actual behavior, sanitized evidence, owner, fix reference or missing prerequisite, and retest status. Use the repository bug report template. Escalate security findings privately.

## Sign-off

- Counts: PASS / FAIL / BLOCKED / NOT RUN / N/A:
- Unresolved defects and external dependencies:
- Development decision:
- Scoped demo decision:
- Full demo decision:
- Production decision:
- Reviewer / owner / date:

A decision applies only to its explicitly tested scope. Missing authorization, required provider evidence or unresolved blocking defects prevent approval of the affected release scope.
