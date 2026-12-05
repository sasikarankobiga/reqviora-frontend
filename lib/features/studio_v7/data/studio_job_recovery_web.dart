import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

String? read(String key) =>
    web.window.localStorage.getItem(key) ??
    web.window.sessionStorage.getItem(key);

void write(String key, String value) =>
    web.window.localStorage.setItem(key, value);

void remove(String key) {
  web.window.sessionStorage.removeItem(key);
  web.window.localStorage.removeItem(key);
}

Stream<void> watch(String jobKey, String pendingKey) => web
    .EventStreamProviders
    .storageEvent
    .forTarget(web.window)
    .where(
      (event) =>
          event.key == null || event.key == jobKey || event.key == pendingKey,
    )
    .map<void>((_) {});

Future<bool?> withLock(String name, Future<void> Function() action) async {
  final runInCallerZone = Zone.current.bindCallback(action);
  Object? failure;
  StackTrace? stack;
  var acquired = false;
  Future<JSAny?> run(web.Lock? lock) async {
    if (lock == null) return null;
    acquired = true;
    try {
      await runInCallerZone();
    } catch (error, trace) {
      failure = error;
      stack = trace;
    }
    return null;
  }

  try {
    await web.window.navigator.locks
        .request(
          name,
          web.LockOptions(ifAvailable: true),
          ((web.Lock? lock) => run(lock).toJS).toJS,
        )
        .toDart;
  } catch (_) {
    // Unsupported or blocked browser coordination cannot safely submit.
    return null;
  }
  if (failure != null) Error.throwWithStackTrace(failure!, stack!);
  return acquired;
}
