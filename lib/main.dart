import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'app/session_provider_scope.dart';
import 'app/reqviora_app.dart';

void main() {
  // Enables clean /admin and /projects URLs on Flutter Web.
  // Production hosts must rewrite unknown paths to index.html.
  usePathUrlStrategy();
  runApp(const SessionProviderScope(child: ReqvioraApp()));
}
