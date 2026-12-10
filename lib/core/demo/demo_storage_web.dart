import 'package:web/web.dart' as web;

final Map<String, String> _fallback = {};
String _name(String key) => 'reqviora-demo-v7:$key';

String? demoRead(String key) {
  try {
    return web.window.localStorage.getItem(_name(key)) ?? _fallback[key];
  } catch (_) {
    return _fallback[key];
  }
}

void demoWrite(String key, String value) {
  _fallback[key] = value;
  try {
    web.window.localStorage.setItem(_name(key), value);
  } catch (_) {
    /* private mode: in-memory preview, cannot persist across reload */
  }
}

void demoRemove(String key) {
  _fallback.remove(key);
  try {
    web.window.localStorage.removeItem(_name(key));
  } catch (_) {
    /* no-op */
  }
}
