import 'demo_storage_stub.dart'
    if (dart.library.js_interop) 'demo_storage_web.dart'
    as store;

/// Local browser-only REQVIORA preview. Never store authentication credentials.
String? demoRead(String key) => store.demoRead(key);
void demoWrite(String key, String value) => store.demoWrite(key, value);
void demoRemove(String key) => store.demoRemove(key);
