import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/state/open_conversation.dart';

/// Aktualisiert eine geöffnete Unterhaltung regelmäßig.
///
/// Der Takt läuft nur, solange die Seite die oberste Route und die App im
/// Vordergrund ist. Beim Zurückkehren in die App wird sofort aktualisiert.
/// Vorübergehende Netzfehler bleiben still; der nächste Takt versucht es neu.
mixin ForegroundPolling<T extends StatefulWidget>
    on State<T>, WidgetsBindingObserver {
  static const interval = Duration(seconds: 15);

  Timer? _timer;
  bool _foreground = true;
  bool _routeCurrent = true;
  Completer<void>? _inFlight;

  /// `false`, solange nichts geladen werden darf (z. B. gesperrter Schlüssel).
  bool get canPoll;

  /// Adresse der Unterhaltung auf dem Server; solange sie oben liegt, zeigt das
  /// Gerät keine Push-Meldung für sie an.
  String get conversationPath;

  /// Lädt still nach, ohne Ladeanzeige.
  Future<void> poll();

  /// Der Server lehnt den Zugriff dauerhaft ab (403/404).
  void onPollDenied(ApiException error);

  @override
  void initState() {
    super.initState();
    final state = WidgetsBinding.instance.lifecycleState;
    _foreground = state == null || state == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _routeCurrent = ModalRoute.isCurrentOf(context) ?? true;
    if (_routeCurrent) {
      OpenConversation.enter(this, conversationPath);
    } else {
      OpenConversation.leave(this);
    }
    _syncTimer();
  }

  @override
  void dispose() {
    OpenConversation.leave(this);
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Führt [load] erst aus, wenn keine andere Aktualisierung mehr läuft.
  Future<void> exclusively(Future<void> Function() load) async {
    while (_inFlight != null) {
      await _inFlight!.future;
    }
    if (!mounted) return;
    final gate = _inFlight = Completer<void>();
    try {
      await load();
    } finally {
      _inFlight = null;
      gate.complete();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    _foreground = state == AppLifecycleState.resumed;
    _syncTimer();
    if (_foreground) unawaited(_tick());
  }

  void _syncTimer() {
    if (_foreground && _routeCurrent) {
      _timer ??= Timer.periodic(interval, (_) => unawaited(_tick()));
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  Future<void> _tick() async {
    if (!mounted || !_foreground || !_routeCurrent) return;
    if (!canPoll || _inFlight != null) return;
    try {
      await exclusively(poll);
    } on ApiException catch (error) {
      if (mounted && (error.statusCode == 403 || error.statusCode == 404)) {
        onPollDenied(error);
      }
    } on Object {
      // Still bleiben: Der Verlauf bleibt stehen, der nächste Takt folgt.
    }
  }
}
