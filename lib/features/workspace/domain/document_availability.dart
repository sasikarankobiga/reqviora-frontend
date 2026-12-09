import '../../../core/network/api_client.dart';

const documentScanningUnavailable =
    'Document security scanning is unavailable. Upload was not confirmed. Try again later or enter text manually.';
const documentUploadUnavailable =
    'Document upload is temporarily unavailable. Upload was not confirmed. Try again later or enter text manually.';
const documentExtractionUnavailable =
    'Document extraction service is temporarily unavailable. Existing source text is unchanged. Try again later.';

/// Display-only failure classification. Does not retry, accept, or store a file.
String? documentUploadAvailabilityMessage(Object failure) {
  if (failure is! ApiException || failure.statusCode != 503) return null;
  final message = failure.message;
  if (message == 'Document security scanning is unavailable.' ||
      message == 'Document security scanning is unavailable. (HTTP 503)') {
    return documentScanningUnavailable;
  }
  return documentUploadUnavailable;
}

String? documentExtractionAvailabilityMessage(Object failure) =>
    failure is ApiException && failure.statusCode == 503
        ? documentExtractionUnavailable
        : null;
