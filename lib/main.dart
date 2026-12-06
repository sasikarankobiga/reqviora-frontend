import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'app/session_provider_scope.dart';
import 'app/reqviora_app.dart';
import 'l10n/language_settings.dart';
import 'core/config/app_config.dart';
import 'core/auth/auth_session.dart';
import 'core/auth/browser_session_sync.dart';
import 'core/network/api_client.dart';
import 'core/network/session_http_client.dart';
import 'core/auth/session_tab_sync.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  restoreAppLocalePreference();
  // Enables clean /admin and /projects URLs on Flutter Web.
  // Production hosts must rewrite unknown paths to index.html.
  usePathUrlStrategy();
  if (kIsWeb && !isLocalDemo) {
 feature/thikal-v4-frontend-development
    final api = ApiClient(
      createSessionHttpClient(),
      requestTimeout: const Duration(seconds: 5),
    );
    try {
      await restoreWithSessionTabSync(api.restoreBrowserSession);
    } finally {
      api.dispose();
    }

    watchBrowserSession((signedIn) {
      authSession.signOut();
      if (signedIn) _restoreSession();
    });
    await _restoreSession();
 develop
  }

  runApp(const SessionProviderScope(child: ReqvioraApp()));
}

Future<void> _restoreSession() async {
  final api = ApiClient(
    createSessionHttpClient(),
    requestTimeout: const Duration(seconds: 5),
  );
  try {
    await api.restoreBrowserSession();
  } finally {
    api.dispose();
  }
}
