import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/workspace/domain/document_availability.dart';

void main() {
  test('Mandatory scanner unavailability is explicitly described', () {
    expect(
      documentUploadAvailabilityMessage(
        const ApiException(503, 'Document security scanning is unavailable. (HTTP 503)'),
      ),
      documentScanningUnavailable,
    );
  });

  test('Other upload unavailability does not claim a scanner failure', () {
    expect(
      documentUploadAvailabilityMessage(const ApiException(503, 'Request failed')),
      documentUploadUnavailable,
    );
  });

  test('Does not mask rejected files or authorization errors', () {
    for (final status in [400, 401, 403, 409, 422]) {
      expect(documentUploadAvailabilityMessage(ApiException(status, 'Rejected')), isNull);
      expect(documentExtractionAvailabilityMessage(ApiException(status, 'Rejected')), isNull);
    }
  });

  test('Unavailable extraction preserves existing source guidance', () {
    expect(
      documentExtractionAvailabilityMessage(const ApiException(503, 'External OCR is unavailable.')),
      documentExtractionUnavailable,
    );
  });
}
