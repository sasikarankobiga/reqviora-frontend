# Isolated backend HTTP smoke

The isolated-frontend-backend workflow pins a known backend commit and uses disposable GitHub-hosted PostgreSQL and Mailpit services. It applies migrations, starts the actual ASP.NET backend, and runs the real Flutter AuthRepository and HttpProjectsRepository over HTTP. It covers registration, SMTP delivery of the verification link and mandatory login OTP, profile lookup, project creation/listing, draft save/reload, logout and anonymous denial. It is disabled in normal unit-test runs and refuses any non-loopback backend target.

This is real network integration in a disposable environment, not browser UI end-to-end testing, hosted staging, production SMTP, live Gemini/Stitch, PayHere or deployment approval. No provider secrets or customer data are used. The pinned backend must be updated when accepting a new backend revision. Do not weaken production HTTPS or authentication for this test. A workflow run is required before recording a pass.
