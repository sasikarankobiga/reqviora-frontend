String? _language;

String? readLanguagePreference() => _language;

void saveLanguagePreference(String language) {
  if (language == 'en' || language == 'ta') {
    _language = language;
  }
}

void clearLanguagePreference() {
  _language = null;
}
