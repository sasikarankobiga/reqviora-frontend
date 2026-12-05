import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/administration/presentation/pages/admin_ai_usage_page.dart';
import 'package:reqviora_frontend/features/projects/application/projects_providers.dart';

const _project = '11111111-1111-4111-8111-111111111111';
const _other = '22222222-2222-4222-8222-222222222222';
const _date = '2026-12-05T10:00:00Z';

void main() {
  testWidgets('Paging keeps the applied filters and reuses the summary', (
    tester,
  ) async {
    final requests = <Uri>[];
    final api = ApiClient(
      MockClient((request) async {
        requests.add(request.url);
        final query = request.url.queryParameters;
        final Object data;
        if (request.url.path.endsWith('/summary')) {
          data = {'from': _date, 'to': _date, 'groups': []};
        } else {
          final first = query['offset'] == '0';
          data = List.generate(
            first ? 50 : 1,
            (index) => {
              'id': 'attempt-$index',
              'userId': _other,
              'projectId': _project,
              'requestId': 'request-$index',
              'provider': 'Gemini',
              'operation': 'completion',
              'outcome': 'success',
              'startedAt': _date,
            },
          );
        }
        return http.Response(jsonEncode(data), 200);
      }),
    );
    addTearDown(api.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWithValue(api)],
        child: const MaterialApp(home: AdminAiUsagePage()),
      ),
    );
    await tester.enterText(find.byType(TextField), _project);
    await tester.tap(find.text('Load'));
    await tester.pumpAndSettle();
    expect(requests.length, 2);
    await tester.enterText(find.byType(TextField), _other);
    final next = find.byTooltip('Next page');
    await tester.dragUntilVisible(
      next,
      find.byType(ListView),
      const Offset(0, -600),
    );
    await tester.tap(next);
    await tester.pumpAndSettle();
    expect(requests.length, 3);
    expect(requests.last.path, '/api/admin/ai-usage/attempts');
    expect(requests.last.queryParameters, {
      'days': '30',
      'offset': '50',
      'limit': '50',
      'projectId': _project,
    });
    expect(find.text('51–51'), findsOneWidget);
  });
}
