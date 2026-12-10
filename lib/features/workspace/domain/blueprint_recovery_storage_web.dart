import 'package:web/web.dart' as web;

/// Session storage persists through refresh in the same tab.
String? read(String key) {
  return web.window.sessionStorage.getItem(key);
}

void write(String key, String value) {
  web.window.sessionStorage.setItem(key, value);
}

void remove(String key) {
  web.window.sessionStorage.removeItem(key);
}
