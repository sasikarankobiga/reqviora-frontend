// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;

final Map<String, String> _fallback = {};
String _name(String key) => 'reqviora-demo-v7:$key';

String? demoRead(String key) {
  try { return html.window.localStorage[_name(key)] ?? _fallback[key]; }
  catch (_) { return _fallback[key]; }
}

void demoWrite(String key, String value) {
  _fallback[key] = value;
  try { html.window.localStorage[_name(key)] = value; }
  catch (_) { /* private mode: in-memory preview, cannot persist across reload */ }
}

void demoRemove(String key) {
  _fallback.remove(key);
  try { html.window.localStorage.remove(_name(key)); } catch (_) { /* no-op */ }
}
