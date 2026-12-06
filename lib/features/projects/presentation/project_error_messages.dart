import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../l10n/language_settings.dart';

/// Presents safe localized errors without exposing server or transport details.
String projectErrorMessage(BuildContext context, Object error) {
  final status = error is ApiException ? error.statusCode : null;

  return switch (status) {
    0 => uiText(
      context,
      'Unable to complete the request. Check your connection and retry.',
      'கோரிக்கையை முடிக்க முடியவில்லை. இணைப்பைச் சரிபார்த்து மீண்டும் முயலவும்.',
    ),
    401 => uiText(
      context,
      'Authentication is required. Check your session and retry.',
      'அங்கீகாரம் தேவை. அமர்வைச் சரிபார்த்து மீண்டும் முயலவும்.',
    ),
    403 => uiText(
      context,
      'You do not have permission to access this project.',
      'இந்தத் திட்டத்தை அணுக உங்களுக்கு அனுமதி இல்லை.',
    ),
    404 => uiText(
      context,
      'The requested project could not be found.',
      'கோரப்பட்ட திட்டத்தைக் கண்டுபிடிக்க முடியவில்லை.',
    ),
    409 => uiText(
      context,
      'The project state has changed. Refresh before retrying.',
      'திட்டத்தின் நிலை மாறியுள்ளது. மீண்டும் முயலும் முன் புதுப்பிக்கவும்.',
    ),
    429 => uiText(
      context,
      'Too many requests. Please try again later.',
      'அதிக கோரிக்கைகள் அனுப்பப்பட்டுள்ளன. பின்னர் முயலவும்.',
    ),
    503 => uiText(
      context,
      'The service is temporarily unavailable. Please try again later.',
      'சேவை தற்காலிகமாகக் கிடைக்கவில்லை. பின்னர் முயலவும்.',
    ),
    _ => uiText(
      context,
      'Unable to load project information. Please retry.',
      'திட்டத் தகவல்களை ஏற்ற முடியவில்லை. மீண்டும் முயலவும்.',
    ),
  };
}
