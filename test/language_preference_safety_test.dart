import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/l10n/language_settings.dart';
import 'package:reqviora_frontend/l10n/language_preference_stub.dart'
    as preference;

void main() {
  setUp(resetAppLocalePreference);
  tearDown(resetAppLocalePreference);

  test('Explicit Tamil selection is saved', () {
    selectAppLocale(const Locale('ta'));
    expect(preference.readLanguagePreference(), 'ta');
    expect(appLocale.value, const Locale('ta'));
  });

  test('English selection replaces Tamil preference', () {
    selectAppLocale(const Locale('ta'));
    selectAppLocale(const Locale('en'));
    expect(preference.readLanguagePreference(), 'en');
    expect(appLocale.value, const Locale('en'));
  });

  test('Unsupported locale cannot replace valid preference', () {
    selectAppLocale(const Locale('ta'));
    selectAppLocale(const Locale('fr'));
    expect(preference.readLanguagePreference(), 'ta');
    expect(appLocale.value, const Locale('ta'));
  });

  test('Supported regional locale becomes canonical language', () {
    selectAppLocale(const Locale('ta', 'LK'));
    expect(appLocale.value, const Locale('ta'));
    expect(preference.readLanguagePreference(), 'ta');
  });

  test('Saved preference restores explicit language selection', () {
    preference.saveLanguagePreference('ta');
    restoreAppLocalePreference();

    expect(
      effectiveAppLocale(appLocale.value, [const Locale('en')]),
      const Locale('ta'),
    );
  });

  test('Without saved preference browser language is respected', () {
    restoreAppLocalePreference();

    expect(
      effectiveAppLocale(appLocale.value, [const Locale('ta')]),
      const Locale('ta'),
    );
  });

  test('Reset clears the stored preference', () {
    selectAppLocale(const Locale('ta'));
    resetAppLocalePreference();

    expect(preference.readLanguagePreference(), isNull);
    expect(appLocale.value, const Locale('en'));
  });

  test('Storage rejects unsupported language codes', () {
    preference.saveLanguagePreference('en');
    preference.saveLanguagePreference('invalid');
    expect(preference.readLanguagePreference(), 'en');
  });
}
