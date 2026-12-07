import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/features/studio_v7/data/studio_input_repository.dart';

const id = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';

void main() {
  test('Orders document text by sequence and accepts GUID case differences', () {
    expect(
      validateStudioDocumentText({
        'uploadedFileId': id.toUpperCase(),
        'segments': [
          {'sequence': 1, 'text': 'Second'},
          {'sequence': 0, 'text': 'First'},
        ],
      }, id),
      'First\n\nSecond',
    );
  });

  test('Empty extraction remains available for OCR fallback', () {
    expect(
      validateStudioDocumentText({'uploadedFileId': id, 'segments': []}, id),
      isEmpty,
    );
  });

  test('Rejects oversized segment lists', () {
    expect(
      () => validateStudioDocumentText({
        'uploadedFileId': id,
        'segments': List.filled(100001, null),
      }, id),
      throwsFormatException,
    );
  });

  test('Rejects wrong document identity and duplicate sequences', () {
    expect(
      () => validateStudioDocumentText({
        'uploadedFileId': 'another-document',
        'segments': [],
      }, id),
      throwsFormatException,
    );
    expect(
      () => validateStudioDocumentText({
        'uploadedFileId': id,
        'segments': [
          {'sequence': 0, 'text': 'First'},
          {'sequence': 0, 'text': 'Second'},
        ],
      }, id),
      throwsFormatException,
    );
  });
}
