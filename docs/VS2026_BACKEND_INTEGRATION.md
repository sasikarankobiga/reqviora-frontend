# Historical Visual Studio 2026 integration note

This file describes an earlier starter integration and is retained for historical
reference only. Its routes, ports, authentication assumptions and startup
instructions do not describe the current connected REQVIORA V10 application.

Do not use the legacy `5310` frontend or `5265` backend commands from this
document. Those ports are reserved for the protected demo environment.

For current connected development, follow
[REQVIORA Frontend Run Guide](REQVIORA_FRONTEND_RUN_GUIDE.md) and
[Developer Onboarding](DEVELOPER_ONBOARDING.md). The isolated local origins are:

- Frontend: `https://localhost:3011`
- Backend: `https://localhost:5266`

The integrated Flutter Web application uses the .NET 10 REST API. It is not a
Visual Studio XAML or Blazor application. Preserve the existing Studio workflow
and use the current API contracts and release evidence for all implementation
and acceptance decisions.
