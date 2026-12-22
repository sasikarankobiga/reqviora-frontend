import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/core/config/app_config.dart';

void main() {
  test('defaults to the isolated local development backend', () {
    expect(apiBaseUrl, 'https://localhost:5266');
    expect(isLocalDemo, isFalse);
  });
}
