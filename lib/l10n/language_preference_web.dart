// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;

const _key = 'reqviora.language.v1';

String? readLanguagePreference() {
  try {
    final value = html.window.localStorage[_key];
    return value == 'en' || value == 'ta' ? value : null;
  } catch (_) {
    return null;
  }
}

void saveLanguagePreference(String language) {
  if (language != 'en' && language != 'ta') return;
  try {
    html.window.localStorage[_key] = language;
  } catch (_) {
    // Language switching remains available for this session.
  }
}

void clearLanguagePreference() {
  try {
    html.window.localStorage.remove(_key);
  } catch (_) {
    // Storage access may be disabled by the browser.
  }
}
