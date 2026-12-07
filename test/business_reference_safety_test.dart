import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/core/business_reference.dart';

void main() {
  test('Accepts supported server reference formats', () {
    for (final prefix in [
      'USR',
      'PRJ',
      'REQ',
      'FTR',
      'SCR',
      'DOC',
      'AIJ',
      'PAY',
      'TXN',
      'EXP',
      'VER',
      'INV',
    ]) {
      final value = '$prefix-000001';
      expect(readBusinessReference(value, prefix), value);
    }
  });

  test('Preserves reference numbers longer than six digits', () {
    expect(readBusinessReference('PRJ-1234567', 'PRJ'), 'PRJ-1234567');
  });

  test('Rejects missing and malformed references', () {
    for (final value in [
      null,
      '',
      123456,
      'PRJ-123',
      'PRJ-ABCDEF',
      'PRJ-000001 ',
    ]) {
      expect(readBusinessReference(value, 'PRJ'), isNull);
    }
  });

  test('Rejects references belonging to another entity type', () {
    expect(readBusinessReference('USR-000001', 'PRJ'), isNull);
    expect(readBusinessReference('PAY-000001', 'EXP'), isNull);
  });

  test('Does not convert internal UUIDs into business references', () {
    expect(
      readBusinessReference('11111111-1111-4111-8111-111111111111', 'PRJ'),
      isNull,
    );
  });

  test('Does not confuse blueprint IDs with business references', () {
    expect(readBusinessReference('SCR-1', 'SCR'), isNull);
    expect(readBusinessReference('REQ-ABC123', 'REQ'), isNull);
  });
}
