import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/models/station_task.dart';

/// Das Häkchen einer einmaligen Aufgabe gehört zu einem anderen Tag: Der Server
/// nimmt es nur dort zurück und meldet die Aufgabe weiter als erledigt.
class TickedOnOtherDay extends ApiException {
  TickedOnOtherDay() : super(200, 'An einem anderen Tag abgehakt.');
}

/// Aufgabenseite: gewählte Ansicht, Zeitraum und Häkchen.
///
/// Ein Häkchen steht sofort. Je Aufgabe ist höchstens eine Anfrage unterwegs;
/// wer inzwischen anders tippt, dessen letzter Wunsch geht danach raus. So
/// können Antworten einander nicht überholen.
class StationTasksController extends ChangeNotifier {
  StationTasksController({required this.api, DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final WachbuchApi api;
  final DateTime Function() _clock;

  /// Zweites Tippen in dieser Zeit ist ein Versehen (Handschuhe, Eile).
  static const doubleTap = Duration(milliseconds: 500);

  /// Sprache für `repeat_label` und Fehlertexte.
  String? language;

  StationTaskView get view => _view;
  StationTaskView _view = StationTaskView.day;

  /// Erster Tag des gewählten Zeitraums; `null` ist der laufende.
  DateTime? _anchor;
  bool get isCurrentPeriod => _anchor == null;

  bool get loading => _loading;
  bool _loading = false;

  ApiException? get error => _error;
  ApiException? _error;
  bool get offline => _error?.statusCode == 0;

  /// Nur im Speicher und nur, solange die Seite offen ist.
  final Map<StationTaskView, StationTaskBoard> _boards = {};

  /// Antworten auf Häkchen seit dem letzten Laden, je [StationTaskEntry.key].
  final Map<String, StationTaskEntry> _saved = {};

  /// Gewünschter Stand, solange der Server ihn nicht bestätigt hat.
  final Map<String, bool> _wanted = {};
  final Set<String> _sending = {};
  final Map<String, DateTime> _lastTap = {};

  DateTime? _taskDay;
  int _generation = 0;
  int _writes = 0;
  bool _disposed = false;

  /// Geladener Stand des gewählten Zeitraums. Häkchen seitdem liefert
  /// [current]; die Reihenfolge bleibt bis zum nächsten Laden stehen, damit
  /// beim schnellen Tippen keine andere Aufgabe unter den Finger rutscht.
  StationTaskBoard? get board {
    final board = _boards[_view];
    return board != null && board.covers(_anchor ?? board.taskDay) ? board : null;
  }

  /// Zuletzt geladene Tafel dieser Ansicht, auch aus einem anderen Zeitraum.
  StationTaskBoard? get latest => _boards[_view];

  /// Auch bekannt, solange der laufende Zeitraum noch nicht geladen ist.
  DateTime? get periodStart {
    final today = _taskDay;
    final start = _anchor ?? board?.from;
    if (start != null || today == null) return start;
    return switch (_view) {
      StationTaskView.day => today,
      StationTaskView.week => today.subtract(Duration(days: today.weekday - 1)),
      StationTaskView.month => DateTime.utc(today.year, today.month),
    };
  }

  StationTaskEntry current(StationTaskEntry entry) {
    final taskDay = _taskDay ?? entry.date;
    final saved = _saved[entry.key];
    final known = saved == null ? entry : entry.adopt(saved, taskDay: taskDay);
    final wanted = _wanted[entry.key];
    return wanted == null || wanted == known.isDone
        ? known
        : known.marked(wanted, taskDay: taskDay);
  }

  int doneCount(Iterable<StationTaskEntry> items) =>
      items.where((entry) => current(entry).isDone).length;

  Future<void> show(StationTaskView view) {
    if (view == _view) return Future.value();
    _view = view;
    _anchor = null;
    // Andere Ansichten kennen die Häkchen von hier nicht.
    if (_saved.isNotEmpty) {
      _saved.clear();
      _boards.clear();
    }
    return load();
  }

  /// Eine Woche oder einen Monat vor ([step] 1) oder zurück (-1).
  Future<void> move(int step) async {
    final start = periodStart;
    if (start == null || _view == StationTaskView.day) return;
    final week = _view == StationTaskView.week;
    final target = week
        ? start.add(Duration(days: 7 * step))
        : DateTime.utc(start.year, start.month + step);
    final end = week
        ? target.add(const Duration(days: 6))
        : DateTime.utc(target.year, target.month + 1, 0);
    final today = _taskDay;
    final isCurrent =
        today != null && !today.isBefore(target) && !today.isAfter(end);
    _anchor = isCurrent ? null : target;
    await load();
  }

  Future<void> showCurrentPeriod() async {
    if (_anchor == null) return;
    _anchor = null;
    await load();
  }

  Future<void> load() async {
    final generation = ++_generation;
    final view = _view;
    _loading = true;
    _notify();
    try {
      StationTaskBoard loaded;
      int writes;
      do {
        writes = _writes;
        loaded = await api.stationTasks(
          view: view,
          date: _anchor,
          language: language,
        );
        if (generation != _generation) return;
        // Inzwischen gespeicherte Häkchen fehlen in dieser Antwort womöglich.
      } while (writes != _writes);
      _boards[view] = loaded;
      _taskDay = loaded.taskDay;
      _saved.clear();
      _error = null;
    } on ApiException catch (error) {
      if (generation != _generation) return;
      _error = error;
    } finally {
      if (generation == _generation) {
        _loading = false;
        _notify();
      }
    }
  }

  /// `false`, wenn das Tippen als versehentliche Wiederholung gilt.
  bool acceptTap(StationTaskEntry entry) {
    final now = _clock();
    final last = _lastTap[entry.key];
    if (last != null && now.difference(last).abs() < doubleTap) return false;
    _lastTap[entry.key] = now;
    return true;
  }

  /// Hakt [entry] ab oder öffnet sie wieder. Liefert den Fehler, wenn der
  /// letzte Wunsch nicht gespeichert wurde; der alte Stand steht dann wieder da.
  Future<ApiException?> setDone(StationTaskEntry entry, bool done) async {
    final key = entry.key;
    _wanted[key] = done;
    _boards.removeWhere((view, _) => view != _view);
    _notify();
    if (!_sending.add(key)) return null;
    ApiException? failure;
    try {
      bool? sent;
      while (sent != _wanted[key]) {
        sent = _wanted[key]!;
        failure = null;
        try {
          final saved = await api.setStationTaskDone(
            entry.taskId,
            entry.date,
            done: sent,
            language: language,
          );
          _saved[key] = saved;
          if (!sent && saved.isDone && entry.isDoneOnce) {
            failure = TickedOnOtherDay();
          }
        } on ApiException catch (error) {
          failure = error;
        }
        _writes++;
      }
    } finally {
      _sending.remove(key);
      _wanted.remove(key);
      _notify();
      api.taskChanges.add(this);
    }
    // Der Stand auf dem Server ist jetzt unklar oder ein anderer.
    if (failure != null && !_disposed) unawaited(load());
    return failure;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose();
  }
}
