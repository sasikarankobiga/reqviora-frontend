# REQVIORA V10 administrator manual

This guide describes authorized connected administration. It does not grant permissions or certify production deployment.

## Secure access

Use an approved administrator identity and the administrator MFA workflow. Enroll the authenticator through the displayed provisioning information; keep recovery codes offline and private. Never send MFA secrets to external QR services. A normal user must not be granted administrator access through a URL or browser modification. Sign out when finished.

## Administration responsibilities

| Area | Authorized review |
|---|---|
| Dashboard and accounts | Inspect system summaries, accounts and supported account management actions. |
| AI usage and queue | Review provider/job status, receipts, quotas and reported usage; unknown counts are not zero. |
| Billing | Review server-confirmed transactions, simulated labels, receipts and entitlement evidence. |
| Reconciliation | Review mismatches and use only server-offered, revision-checked actions after verifying evidence. |
| Privacy | Review account requests and eligible deletion approvals; approval hold is not deletion execution. |
| Storage | Review inventory, dry-run results, logical quarantine and transition history; never infer that a missing object is safe to delete. |
| MCP grants | Inspect authorized grants and supported lifecycle actions. |
| Export diagnostics and validation | Inspect reported failures and validation issues; do not bypass approval requirements. |
| Settings, incidents and sessions | Review available controls and security evidence within assigned authority. |

## Operating procedure

1. Confirm the environment, account role and affected project or reference ID.
2. Inspect current server status before taking an action. Verify the reason and expected effect.
3. Use only the supported UI action and explicit confirmation; respect permission denial and conflicts.
4. On HTTP 409, reload and review the current record rather than repeating a stale mutation.
5. Record the outcome and appropriate audit evidence, without copying confidential content or secrets.

Do not create charges or refunds as part of reconciliation. Simulated payments must remain isolated and clearly labeled. Live payment operations require separate authorization.

Do not approve your own deletion request or perform physical storage deletion through undocumented mechanisms. Preserve financial, security and legal records under approved retention policy. Escalate suspected unauthorized access privately to the owner.

## Release and incident safeguards

Use disposable accounts, a separate database and isolated ports 3011/5266 for acceptance. Preserve protected demo ports 3001/5265 and existing demo data. Do not bypass OTP, MFA, CSRF, rate limiting or authorization to resolve an incident.

For incidents, record the UTC time, affected module, sanitized reference, observed status, impact and relevant CI or audit evidence. Report missing provider credentials by configuration name only, never value. Escalate unresolved provider, privacy, security or production decisions to the owner.

The available actions depend on the current server contract and permissions. Hosted-provider, deployment and destructive-operation approvals remain separate gates. See [Studio integration handoff](V10_STUDIO_INTEGRATION_MATRIX.md) and [developer onboarding](DEVELOPER_ONBOARDING.md).
