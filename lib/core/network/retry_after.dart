import 'package:http_parser/http_parser.dart';

/// Decodes either delay-seconds or an HTTP date. Past dates permit immediate retry.
Duration? parseRetryAfter(String? header, {required DateTime now}) {
  final value = header?.trim();
  if (value == null || value.isEmpty || value.length > 64) return null;
  if (RegExp(r'^\d+$').hasMatch(value)) {
    final seconds = int.tryParse(value);
    // Ignore delays outside a signed 32-bit second count.
    if (seconds == null || seconds > 2147483647) return null;
    return Duration(seconds: seconds);
  }
  try {
    final remaining = parseHttpDate(value).difference(now);
    return remaining.isNegative ? Duration.zero : remaining;
  } on FormatException {
    return null;
  }
}
