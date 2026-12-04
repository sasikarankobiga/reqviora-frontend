import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/ai_usage/presentation/project_ai_usage_page.dart';
import 'package:reqviora_frontend/features/projects/application/projects_providers.dart';

const _project = '22222222-2222-4222-8222-222222222222';

Widget _app(ApiClient api) => ProviderScope(
  overrides: [apiClientProvider.overrideWithValue(api)],
  child: const MaterialApp(home: ProjectAiUsagePage(projectId: _project)),
);

void main() {
  testWidgets('rate-limited project usage waits for manual retry', (
    tester,
  ) async {
    var calls = 0;
    final api = ApiClient(
      MockClient((request) async {
        calls++;
        return http.Response('{}', 429, headers: {'retry-after': '60'});
      }),
    );
    addTearDown(api.dispose);
    await tester.pumpWidget(_app(api));
    await tester.pumpAndSettle();
    final retry = find.widgetWithText(TextButton, 'Retry');
    expect(tester.widget<TextButton>(retry).onPressed, isNull);
    final refresh = tester.widget<RefreshIndicator>(
      find.byType(RefreshIndicator),
    );
    await refresh.onRefresh();
    expect(calls, 2);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('project token remainder is rendered only when supplied', (
    tester,
  ) async {
    final api = ApiClient(
      MockClient((request) async {
        final payload =
            request.url.path.endsWith('/quota')
                ? {
                  'partition': 'project',
                  'windowSeconds': 60,
                  'apiRequests': 120,
                  'aiSubmissions': 10,
                  'stitchRequests': 6,
                  'rateLimitMode': 'local',
                  'projectTokenLimit': 800,
                  'remainingProjectTokens': 125,
                }
                : {
                  'from': '2026-12-01T00:00:00Z',
                  'to': '2026-12-04T00:00:00Z',
                  'groups': [],
                };
        return http.Response(jsonEncode(payload), 200);
      }),
    );
    addTearDown(api.dispose);
    await tester.pumpWidget(_app(api));
    await tester.pumpAndSettle();
    expect(find.text('Remaining project tokens'), findsOneWidget);
    expect(find.text('125'), findsOneWidget);
  });
}
