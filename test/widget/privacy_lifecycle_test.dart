import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/administration/presentation/pages/admin_privacy_page.dart';
import 'package:reqviora_frontend/features/privacy/domain/privacy_models.dart';
import 'package:reqviora_frontend/features/privacy/presentation/privacy_center_widgets.dart';
import 'package:reqviora_frontend/features/projects/application/projects_providers.dart';

const _request = '11111111-1111-4111-8111-111111111111';
const _account = '22222222-2222-4222-8222-222222222222';
const _revision = '33333333-3333-4333-8333-333333333333';
const _date = '2026-12-05T10:00:00Z';

Map<String, dynamic> _receipt(String status) => {
  'id': _request,
  'userId': _account,
  'revision': _revision,
  'kind': 'deletion',
  'status': status,
  'requestedAt': _date,
  'updatedAt': _date,
  'executeAfterAt': status == 'approved_waiting' ? _date : null,
  'executionEnabled': false,
};

void main() {
  test('Deletion lifecycle permits cancellation only before execution', () {
    for (final entry
        in {
          'pending_review': true,
          'approved_hold': true,
          'approved_waiting': true,
          'executing': false,
          'completed': false,
          'failed': false,
          'rejected': false,
          'cancelled': false,
        }.entries) {
      final receipt = PrivacyReceipt.fromJson(_receipt(entry.key));
      expect(receipt.canCancel, entry.value, reason: entry.key);
      expect(receipt.canDownload, isFalse);
    }
    final retry = PrivacyReceipt.fromJson({
      ..._receipt('approved_waiting'),
      'executionAttempts': 1,
    });
    expect(retry.canCancel, isFalse);
  });

  testWidgets('Waiting status and cancellation fit at 320px in Tamil', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    var cancelled = false;
    await tester.pumpWidget(
      MaterialApp(
        supportedLocales: const [Locale('en'), Locale('ta')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        locale: const Locale('ta'),
        home: Scaffold(
          body: PrivacyReceiptCard(
            receipt: PrivacyReceipt.fromJson(_receipt('approved_waiting')),
            busy: false,
            onDownload: () {},
            onCancel: () => cancelled = true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('அங்கீகரிக்கப்பட்டது · காத்திருப்பு காலம்'),
      findsOneWidget,
    );
    await tester.tap(find.text('கோரிக்கையை ரத்து செய்'));
    expect(cancelled, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Admin shows the returned waiting state after revision-aware approval',
    (tester) async {
      final requests = <String>[];
      final api = ApiClient(
        MockClient((request) async {
          requests.add(request.method);
          if (request.method == 'POST') {
            expect(
              request.url.path,
              '/api/admin/privacy/deletions/$_request/approve',
            );
            expect(jsonDecode(request.body), {'expectedRevision': _revision});
            return http.Response(jsonEncode(_receipt('approved_waiting')), 200);
          }
          return http.Response(
            jsonEncode(
              requests.length == 1 ? [_receipt('pending_review')] : [],
            ),
            200,
          );
        }),
      );
      addTearDown(api.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [apiClientProvider.overrideWithValue(api)],
          child: const MaterialApp(home: AdminPrivacyPage()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Approve request'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Approve request').last);
      await tester.pumpAndSettle();
      expect(requests, ['GET', 'POST', 'GET']);
      expect(find.text('Approved. A waiting period applies.'), findsOneWidget);
      expect(find.text('No pending deletion requests.'), findsOneWidget);
    },
  );
}
