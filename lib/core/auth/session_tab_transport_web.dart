import 'dart:math';

import 'package:web/web.dart' as web;

const _key = 'reqviora.auth.session-change.v1';

Stream<void> sessionChanges() => web.EventStreamProviders.storageEvent
    .forTarget(web.window)
    .where((event) => event.key == _key && event.newValue != null)
    .map<void>((_) {});

void publishSessionChange() {
  try {
    // Random notification marker only. No credentials or identity data.
    final marker =
        '${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 30)}';
    web.window.localStorage.setItem(_key, marker);
  } catch (_) {
    // Storage can be unavailable under browser privacy restrictions.
    // Existing server-side authorization remains authoritative.
  }
}
