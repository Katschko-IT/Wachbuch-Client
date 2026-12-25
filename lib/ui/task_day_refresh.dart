import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/models/station_task.dart';

/// Hält Aufgaben aktuell: lädt beim Öffnen, bei der Rückkehr auf die Seite oder
/// in die App, wenn anderswo abgehakt wurde und wenn der Aufgabentag wechselt.
///
/// Es läuft höchstens ein einzelner Wecker bis zum nächsten Wechsel, und nur,
/// solange die Seite oben und die App im Vordergrund ist.
mixin TaskDayRefresh<T extends StatefulWidget>
    on State<T>, WidgetsBindingObserver {
  /// Kennt der Server den neuen Tag noch nicht (abweichende Uhren) oder war er
  /// nicht erreichbar, fragt die App in diesem Abstand nach.
  static const retry = Duration(minutes: 1);

  Timer? _timer;
  StreamSubscription<Object>? _changes;
  bool _foreground = true;
  bool _routeCurrent = false;

  DateTime now() => DateTime.now();

  WachbuchApi tasksApiOf(T widget);

  /// Zuletzt geladene Tafel; bestimmt den nächsten Wechsel.
  StationTaskBoard? get latestTasks;

  /// Fehler des letzten Ladens.
  ApiException? get tasksError;

  /// Eigene Häkchen stehen schon da und laden nichts neu.
  Object? get ownTaskSource => null;

  Future<void> refreshTasks();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _listen();
  }

  @override
  void didUpdateWidget(covariant T oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (tasksApiOf(oldWidget) != tasksApiOf(widget)) _listen();
  }

  void _listen() {
    unawaited(_changes?.cancel());
    _changes = tasksApiOf(widget).taskChanges.stream.listen((source) {
      if (source != ownTaskSource) unawaited(refreshNow());
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final current = ModalRoute.isCurrentOf(context) ?? true;
    if (current == _routeCurrent) return;
    _routeCurrent = current;
    // Nicht mitten im Aufbau melden, dass geladen wird.
    scheduleMicrotask(refreshNow);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    final foreground = state == AppLifecycleState.resumed;
    if (foreground == _foreground) return;
    _foreground = foreground;
    unawaited(refreshNow());
  }

  @override
  void dispose() {
    _timer?.cancel();
    unawaited(_changes?.cancel());
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  bool get _active => mounted && _foreground && _routeCurrent;

  /// Lädt und stellt den Wecker neu; auch für Knöpfe und „Ziehen zum Laden“.
  Future<void> refreshNow() async {
    _timer?.cancel();
    if (!_active) return;
    await refreshTasks();
    scheduleRefresh();
  }

  /// Stellt den Wecker nach dem, was zuletzt geladen wurde.
  void scheduleRefresh() {
    _timer?.cancel();
    if (!_active) return;
    final status = tasksError?.statusCode;
    if (status != null && (status == 0 || status >= 500)) {
      _timer = Timer(retry, refreshNow);
      return;
    }
    final next = latestTasks?.nextDayStart;
    if (next == null) return;
    final wait = next.difference(now()) + const Duration(seconds: 5);
    _timer = Timer(wait > Duration.zero ? wait : retry, refreshNow);
  }
}
