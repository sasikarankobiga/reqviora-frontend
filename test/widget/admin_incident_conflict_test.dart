import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/administration/presentation/pages/admin_settings_incidents_page.dart';
import 'package:reqviora_frontend/features/projects/application/projects_providers.dart';

import '../admin_settings_incidents_repository_test.dart' show incident, token;

void main() {
  testWidgets('Incident conflict displays recovery and prevents stale writes', (
    tester,
  ) async {
    authSession.signIn('incident-session-fixture');
    addTearDown(authSession.signOut);
    var attempts = 0;
    final api = ApiClient(
      MockClient((request) async {
        final path = request.url.path;
        if (request.method == 'PUT') {
          attempts++;
          expect(path, endsWith('/status'));
          expect(jsonDecode(request.body)['expectedConcurrencyToken'], token);
          return http.Response('{"message":"Internal incident detail"}', 409);
        }
        final Object body;
        if (path.endsWith('/summary')) {
          body = {
            'open': 1,
            'inProgress': 0,
            'resolved': 0,
            'closed': 0,
            'critical': 0,
            'unassigned': 1,
            'total': 1,
          };
        } else if (path.endsWith('/incidents')) {
          body = {
            'items': [incident()],
            'page': 1,
            'pageSize': 20,
            'total': 1,
          };
        } else if (path.endsWith('/history')) {
          body = [];
        } else {
          body = incident();
        }
        return http.Response(jsonEncode(body), 200);
      }),
    );
    addTearDown(api.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWithValue(api)],
        child: const MaterialApp(
          locale: Locale('ta'),
          supportedLocales: [Locale('en'), Locale('ta')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: AdminSettingsIncidentsPage(),
        ),
      ),
    );
    await tester.tap(find.text('சம்பவங்கள்'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('incidents-load')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('INC-20261128-ABC · AI queue'));
    await tester.pumpAndSettle();

    final submit = find.widgetWithText(
      FilledButton,
      'நிலை மாற்றத்தை உறுதிப்படுத்து',
    );
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(attempts, 1);
    expect(
      find.text(
        'பதிவு மாறியுள்ளது. உரையாடலை மூடி, சம்பவத்தை மீண்டும் திறக்கவும்.',
      ),
      findsOneWidget,
    );
    expect(find.text('Internal incident detail'), findsNothing);
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    authSession.signOut();
    await tester.pumpAndSettle();
    expect(find.text('INC-20261128-ABC · AI queue'), findsNothing);
    expect(find.text('கணக்கு அமர்வு மாறிவிட்டது.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
