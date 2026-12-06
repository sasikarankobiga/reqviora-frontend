bool get sharedBrowserCookieJar => false;

Future<T> withBrowserCookieLock<T>(Future<T> Function() action) => action();

void watchBrowserSession(void Function(bool signedIn) onChange) {}

void notifyBrowserSession({required bool signedIn}) {}
