import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/state/open_conversation.dart';

/// Aktualisiert eine geöffnete Unterhaltung regelmäßig.
///
/// Der Takt läuft nur, solange die Seite die oberste Route und die App im
/// Vordergrund ist. Beim Zurückkehren in die App wird sofort aktualisiert.
/// Vorübergehende Netzfehler bleiben still; der nächste Takt versucht es neu,
/// dann im langsamen Takt, bis der Server wieder antwortet.
mixin ForegroundPolling<T extends StatefulWidget>
    on State<T>, WidgetsBindingObserver {
  static const interval = Duration(seconds: 15);

  /// Takt, solange nur der Stand gefragt wird (Server ab 0.30, ADR-0005).
  static const fastInterval = Duration(seconds: 3);

  Timer? _timer;
  Duration? _timerInterval;
  bool _failed = false;
  bool _polling = false;
  bool _foreground = true;
  bool _routeCurrent = true;

  /// `false`, solange nichts geladen werden darf (z. B. gesperrter Schlüssel).
  bool get canPoll;

  /// Der Server nennt den Stand einer Unterhaltung, ohne sie zu laden.
  bool get canPollFast;

  /// Adresse der Unterhaltung auf dem Server; solange sie oben liegt, zeigt das
  /// Gerät keine Push-Meldung für sie an. `null` in der Übersicht.
  String? get conversationPath;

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
    final path = conversationPath;
    if (_routeCurrent && path != null) {
      OpenConversation.enter(this, path);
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

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    _foreground = state == AppLifecycleState.resumed;
    _syncTimer();
    if (_foreground) unawaited(_tick());
  }

  /// Passt den Takt an; aufzurufen, wenn sich [canPollFast] ändern kann.
  void syncPolling() => _syncTimer();

  void _syncTimer() {
    final wanted = !_foreground || !_routeCurrent
        ? null
        : canPollFast && !_failed
            ? fastInterval
            : interval;
    if (wanted == _timerInterval) return;
    _timer?.cancel();
    _timerInterval = wanted;
    _timer = wanted == null
        ? null
        : Timer.periodic(wanted, (_) => unawaited(_tick()));
  }

  Future<void> _tick() async {
    if (!mounted || !_foreground || !_routeCurrent) return;
    if (!canPoll || _polling) return;
    _polling = true;
    try {
      await poll();
      _failed = false;
    } on ApiException catch (error) {
      _failed = true;
      if (mounted && (error.statusCode == 403 || error.statusCode == 404)) {
        onPollDenied(error);
      }
    } on Object {
      // Still bleiben: Der Verlauf bleibt stehen, der nächste Takt folgt.
      _failed = true;
    } finally {
      _polling = false;
      if (mounted) _syncTimer();
    }
  }
}
