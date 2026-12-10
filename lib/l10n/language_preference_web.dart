import 'package:web/web.dart' as web;

const _key = 'reqviora.language.v1';

String? readLanguagePreference() {
  try {
    final value = web.window.localStorage.getItem(_key);
    return value == 'en' || value == 'ta' ? value : null;
  } catch (_) {
    return null;
  }
}

void saveLanguagePreference(String language) {
  if (language != 'en' && language != 'ta') return;
  try {
    web.window.localStorage.setItem(_key, language);
  } catch (_) {
    // Language switching remains available for this session.
  }
}

void clearLanguagePreference() {
  try {
    web.window.localStorage.removeItem(_key);
  } catch (_) {
    // Storage access may be disabled by the browser.
  }
}
