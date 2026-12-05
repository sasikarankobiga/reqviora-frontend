part of 'reqviora_app.dart';

List<RouteBase> _authenticationRoutes() => [
    GoRoute(
      path: '/login',
      builder: (_, state) => isLocalDemo
          ? const FrontendAuthPage(mode: 'login')
          : AuthPage(
              showRegistrationSuccess:
                  state.uri.queryParameters['registered'] == '1',
              postSignInPath: safeLocalDestination(
                state.uri.queryParameters['from'],
              ),
            ),
    ),

    GoRoute(
      path: '/register',
      builder: (_, _) => isLocalDemo
          ? const FrontendAuthPage(mode: 'register')
          : const AuthPage(register: true),
    ),

    GoRoute(
      path: '/forgot-password',
      builder: (_, _) => isLocalDemo
          ? const FrontendAuthPage(mode: 'forgot')
          : const AccountSecurityPage(action: AccountAction.forgotPassword),
    ),

    GoRoute(
      path: '/reset-password',
      builder: (_, state) => isLocalDemo
          ? const FrontendAuthPage(mode: 'reset')
          : AccountSecurityPage(
              action: AccountAction.resetPassword,
              token: state.uri.queryParameters['token'] ?? '',
            ),
    ),

    GoRoute(
      path: '/verify-email',
      builder: (_, state) => isLocalDemo
          ? const FrontendAuthPage(mode: 'verify')
          : AccountSecurityPage(
              action: AccountAction.verifyEmail,
              token: verificationTokenFromUri(state.uri),
            ),
    ),

    GoRoute(
      path: '/account',
      builder: (_, _) => isLocalDemo
          ? const FrontendProfilePage()
          : const AccountProfilePage(),
    ),
];
