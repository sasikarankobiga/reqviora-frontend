import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/prebuilder/presentation/ai_extraction_panel.dart';
import 'package:reqviora_frontend/features/projects/application/projects_providers.dart';
import 'package:reqviora_frontend/features/workspace/domain/workspace.dart';
import 'package:reqviora_frontend/l10n/language_settings.dart';

void main() {
  for (final language in ['en', 'ta']) {
    testWidgets('Batch recovery retains partial failure and prevents overlap ($language)',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(900, 1500);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      authSession.signIn('test-session');
      addTearDown(authSession.signOut);

      const workspace = Workspace(
        projectId: '11111111-1111-4111-8111-111111111111',
        draftId: 'draft',
        version: 1,
        projectName: 'Library',
        designTargets: [],
        sections: {
          'aiCandidates': [
            {'id': 'REQ-001', 'title': 'First requirement'},
            {'id': 'REQ-002', 'title': 'Second requirement'},
          ],
        },
      );
      final requests = <String>[];
      final release = Completer<void>();
      final api = ApiClient(MockClient((request) async {
        final id = request.url.pathSegments.last;
        requests.add(id);
        expect(request.method, 'GET');
        if (id == 'REQ-001') return http.Response('{}', 503);
        expect(id, 'REQ-002');
        await release.future;
        return http.Response(jsonEncode({
          'id': id,
          'status': 'Confirmed',
          'revision': 1,
        }), 200);
      }));
      addTearDown(api.dispose);
      final tamil = language == 'ta';
      await tester.pumpWidget(ProviderScope(
        overrides: [apiClientProvider.overrideWithValue(api)],
        child: MaterialApp(
          locale: Locale(language),
          supportedLocales: const [Locale('en'), Locale('ta')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const Scaffold(
            body: SingleChildScrollView(
              child: AiExtractionPanel(workspace: workspace),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      final recover = find.widgetWithText(
        OutlinedButton,
        localizedLabel(tester.element(find.byType(AiExtractionPanel)),
            'Recover saved server reviews'),
      );
      await tester.ensureVisible(recover);
      await tester.tap(recover);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(requests, ['REQ-001', 'REQ-002']);
      expect(tester.widget<OutlinedButton>(recover).onPressed, isNull);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      release.complete();
      await tester.pumpAndSettle();
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(tester.widget<OutlinedButton>(recover).onPressed, isNotNull);
      expect(find.text(tamil
          ? '2 சேவையக மதிப்பாய்வுகளில் 1 மீட்கப்பட்டன.'
          : 'Recovered 1 of 2 server reviews.'), findsOneWidget);
      expect(find.text(tamil
          ? 'AI வழங்குநர் கிடைக்கவில்லை அல்லது அனுமதிக்காகக் காத்திருக்கிறார்.'
          : 'The AI provider is unavailable or awaiting approval.'), findsOneWidget);
      expect(find.text(tamil ? 'சேவையக நிலை: உறுதிப்படுத்தப்பட்டது'
          : 'Server status: Confirmed'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
