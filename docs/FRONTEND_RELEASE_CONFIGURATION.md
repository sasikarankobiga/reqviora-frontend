# Frontend release configuration handoff

Connected local development defaults to the isolated API origin
`https://localhost:5266`. The protected demo origin `http://127.0.0.1:5265`
must not be used by the local launcher. Public releases must always be built
with an explicitly approved HTTPS backend origin; never inherit the local
development default. The manual Flutter Web release-candidate workflow validates
the supplied origin, passes it as `REQVIORA_API_BASE_URL`, and forces
`REQVIORA_LOCAL_DEMO=false`. It creates an artifact, not a deployment.

## Required operator inputs (not committed)

- Approved backend HTTPS origin and frontend HTTPS origin; no API secrets in the Flutter build.
- Exact final frontend/backend commit pair.
- Backend `AccountLinks__BaseUrl` and explicit `Cors__AllowedOrigins__0` matching the frontend origin.
- Approved hosting, DNS, certificates, database identity, migration history, private storage, SMTP and other enabled provider settings. Use backend secret storage only.

## Release gate

1. Restore normal automatic CI on both existing branches. Do not merge temporary implementation-mode workflow guards.
2. Verify the complete automated suites and isolated integration against the final pinned backend.
3. Dispatch the manual release candidate workflow with the approved origin; record commit and artifact identity.
4. Confirm DNS/TLS, backend readiness, CORS and account/session behavior in authorized staging. A syntactically valid origin does not establish connectivity or ownership.
5. Obtain deployment approval. Keep live payment and destructive account deletion disabled under existing holds.

The origin validator performs no network calls. Its focused standard-library regression suite can be run with `python3 -m unittest discover -s scripts/deployment -p 'test_*.py'`. No real URL or credentials have been configured by this change.
