import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

const _name = 'reqviora-browser-session-v1';
web.BroadcastChannel? _channel;
bool _watching = false;

bool get sharedBrowserCookieJar => true;

web.BroadcastChannel? _openChannel() {
  if (!globalContext.hasProperty('BroadcastChannel'.toJS).toDart) return null;
  return _channel ??= web.BroadcastChannel(_name);
}

void watchBrowserSession(void Function(bool signedIn) onChange) {
  final channel = _openChannel();
  if (_watching || channel == null) return;
  _watching = true;
  channel.onmessage =
      ((web.MessageEvent event) {
        final data = event.data;
        if (!data.isA<JSString>()) return;
        switch ((data as JSString).toDart) {
          case 'login':
            onChange(true);
          case 'logout':
            onChange(false);
        }
      }).toJS;
}

void notifyBrowserSession({required bool signedIn}) {
  _openChannel()?.postMessage((signedIn ? 'login' : 'logout').toJS);
}

Future<T> withBrowserCookieLock<T>(Future<T> Function() action) async {
  final navigator = web.window.navigator;
  if (!navigator.hasProperty('locks'.toJS).toDart) return action();

  // Keep the lock until the cookie response is processed. Retain Dart errors
  // inside the zone instead of converting API exceptions into JS rejections.
  late T result;
  Object? failure;
  StackTrace? trace;
  await navigator.locks
      .request(
        _name,
        ((JSAny? _) {
          return (() async {
            try {
              result = await action();
            } catch (error, stack) {
              failure = error;
              trace = stack;
            }
            return null as JSAny?;
          })().toJS;
        }).toJS,
      )
      .toDart;
  if (failure != null) Error.throwWithStackTrace(failure!, trace!);
  return result;
}
