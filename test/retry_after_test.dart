import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/core/network/retry_after.dart';

void main() {
  final now = DateTime.utc(2026, 12, 4, 10);

  test('Retry-After decodes delay-seconds and UTC dates', () {
    expect(parseRetryAfter('45', now: now), const Duration(seconds: 45));
    expect(
      parseRetryAfter('Fri, 04 Dec 2026 10:01:00 GMT', now: now),
      const Duration(minutes: 1),
    );
    expect(
      parseRetryAfter('Fri, 04 Dec 2026 09:59:00 GMT', now: now),
      Duration.zero,
    );
    for (final value in [
      null,
      '',
      '-1',
      '0x20',
      'garbage',
      '9999999999999999',
    ]) {
      expect(parseRetryAfter(value, now: now), isNull);
    }
  });

  test('API errors carry Retry-After without replaying the request', () async {
    var requests = 0;
    final api = ApiClient(
      MockClient((request) async {
        requests++;
        return http.Response(
          '{"code":"rate_limited"}',
          429,
          headers: {'Retry-After': '30'},
        );
      }),
    );
    addTearDown(api.dispose);

    await expectLater(
      api.post('/api/ai/jobs', {}),
      throwsA(
        isA<ApiException>()
            .having((error) => error.statusCode, 'status', 429)
            .having(
              (error) => error.retryAfter,
              'delay',
              const Duration(seconds: 30),
            ),
      ),
    );
    expect(requests, 1);
  });
}
