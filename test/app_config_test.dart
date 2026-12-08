import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/core/config/app_config.dart';

void main() {
  test('defaults to the authorized local staging backend', () {
    expect(apiBaseUrl, 'http://127.0.0.1:5265');
    expect(isLocalDemo, isFalse);
  });
}
