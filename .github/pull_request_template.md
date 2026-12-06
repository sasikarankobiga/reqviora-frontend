## Summary
Describe the problem, implementation and linked issue(s).

## Screens / routes
List affected routes, roles and Builder steps. Describe visible changes or state that there are none.

## Tests and screenshots
List commands, results (passed, failed, skipped), exact commit(s) tested and CI links. Distinguish unit, isolated browser and live-provider evidence. Attach sanitized screenshots when useful.

## API contract changes
List affected endpoints, request/response changes and compatible backend commit. Note migration or configuration requirements, if any.

## Review checklist
Mark only verified items; explain not-applicable items and unresolved checks below.

- [ ] Existing V10 workflows, global theme and concurrent team contributions are preserved.
- [ ] Affected success, failure, loading, retry and permission scenarios are covered.
- [ ] Relevant regression tests are added or updated without weakening existing coverage.
- [ ] Authentication, OTP, MFA, account isolation and session behavior are preserved where affected.
- [ ] User input, errors and sensitive data are handled safely; no credentials or private data are included.
- [ ] English/Tamil localization and accessibility are checked where applicable.
- [ ] Frontend/backend contracts and compatibility are reviewed.
- [ ] Protected demo resources are unchanged; test data and simulated payments are isolated.
- [ ] Applicable analyzer, builds, tests and CI checks are verified against the submitted revision.

## Remaining risks and approvals
List unverified checks, provider prerequisites, configuration changes, business decisions and owner approvals. Do not claim live or production acceptance based only on mocked or isolated tests.

## Rollback / handover
Describe how to revert or disable the change safely, including any data or configuration impact. Do not include secret values.
