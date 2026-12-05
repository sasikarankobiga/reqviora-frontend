import 'dart:async';

import 'auth_session.dart';
import 'session_tab_transport_stub.dart'
    if (dart.library.js_interop) 'session_tab_transport_web.dart'
    as transport;

/// Coordinates session invalidation without sharing credentials.
class SessionTabSync {
  SessionTabSync({
    required AuthSession session,
    required Stream<void> incoming,
    required void Function() publish,
  }) : _session = session,
       _publish = publish,
       _generation = session.generation,
       _confirmedLogouts = session.confirmedBrowserLogouts {
    _subscription = incoming.listen((_) => _invalidate());
    _session.addListener(_sessionChanged);
  }

  final AuthSession _session;
  final void Function() _publish;
  late final StreamSubscription<void> _subscription;
  int _generation;
  int _confirmedLogouts;
  bool _receiving = false;
  bool _restoring = false;

  void _sessionChanged() {
    final next = _session.generation;
    final logoutCount = _session.confirmedBrowserLogouts;

    final generationChanged = next != _generation;
    final logoutConfirmed = logoutCount != _confirmedLogouts;

    _generation = next;
    _confirmedLogouts = logoutCount;

    if (_receiving || _restoring) return;

    final browserLogin =
        generationChanged &&
        _session.authenticated &&
        _session.browserUserId != null;

    if (browserLogin || logoutConfirmed) {
      _publish();
    }
  }

  void _invalidate() {
    _receiving = true;
    try {
      // Also invalidates pending restore and login responses.
      _session.signOut();
    } finally {
      _receiving = false;
    }
  }

  /// Listen during startup without broadcasting normal cookie restoration.
  Future<void> runInitialRestore(Future<void> Function() restore) async {
    _restoring = true;
    try {
      await restore();
    } finally {
      _restoring = false;
    }
  }

  Future<void> dispose() async {
    _session.removeListener(_sessionChanged);
    await _subscription.cancel();
  }
}

SessionTabSync? _browserSync;

void initializeSessionTabSync() {
  _browserSync ??= SessionTabSync(
    session: authSession,
    incoming: transport.sessionChanges(),
    publish: transport.publishSessionChange,
  );
}

Future<void> restoreWithSessionTabSync(Future<void> Function() restore) async {
  initializeSessionTabSync();
  await _browserSync!.runInitialRestore(restore);
}
