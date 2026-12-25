import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wachbuch_mobile/api/api_cache.dart';
import 'package:wachbuch_mobile/api/client.dart';

/// Eintrag nach ADR-0007 (Vertrag im Server-Repo).
Map<String, Object?> taskItem(
  int id,
  String date,
  String title, {
  String status = 'open',
  String repeat = 'daily',
  String? due,
  bool late = false,
  bool canToggle = true,
  String notes = '',
}) =>
    {
      'task_id': id,
      'date': date,
      'title': title,
      'notes': notes,
      'area': 'daily',
      'color': '',
      'repeat': repeat,
      'repeat_label': repeat == 'daily' ? 'Jeden Tag' : 'Einmalig',
      'due_date': due,
      'status': status,
      'is_late_entry': late,
      'completed_at': status == 'done' ? '${date}T09:12:00+01:00' : null,
      'completed_by': status == 'done' ? 'Alex' : '',
      'can_toggle': canToggle,
    };

/// Kleiner Aufgabenserver für Tests: laufender Aufgabentag Freitag, 25.12.2026.
class TasksServer {
  String taskDay = '2026-12-25';
  String role = 'member';
  bool taskBoard = true;
  List<Map<String, Object?>> previous = [
    taskItem(1, '2026-12-24', 'Fahrzeugcheck', status: 'missed'),
    taskItem(4, '2026-12-24', 'Halle fegen', status: 'missed'),
  ];

  /// Alle Einträge außer `previous_open`.
  List<Map<String, Object?>> items = [
    taskItem(3, '2026-12-25', 'Küche', status: 'done'),
    taskItem(1, '2026-12-25', 'Fahrzeugcheck'),
    taskItem(2, '2026-12-25', 'Kühlschrank ablesen', notes: 'In die Liste.'),
  ];

  /// Einmalige Aufgaben mit Frist: Tage mit Häkchen. Wie auf dem Server zählt
  /// ein Häkchen für alle Tage, gelöscht wird nur das des genannten Tages.
  final Map<int, Set<Object?>> onceTicks = {};

  final List<http.Request> requests = [];

  /// Fehler für die nächsten Anfragen; `null` antwortet normal.
  http.Response? Function(http.Request request)? intercept;

  /// Hält Antworten auf POST zurück, bis der Test sie freigibt.
  Completer<void>? holdWrites;

  Iterable<http.Request> get reads =>
      requests.where((r) => r.method == 'GET' && r.url.path == '/api/v1/aufgaben/');
  Iterable<http.Request> get writes => requests.where((r) => r.method == 'POST');
  List<bool> get sentDone =>
      [for (final r in writes) (jsonDecode(r.body) as Map)['done'] as bool];

  static http.Response error(int status, String message) => _json(
        {'ok': false, 'error': {'code': 'forbidden', 'message': message}},
        status,
      );

  static http.Response _json(Object body, [int status = 200]) => http.Response(
        jsonEncode(body),
        status,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );

  WachbuchApi api({ApiCache? cache}) => WachbuchApi(
        baseUrl: 'https://wache.example.org',
        token: 'wb_test',
        cache: cache,
        client: MockClient(_answer),
      );

  Future<http.Response> _answer(http.Request request) async {
    requests.add(request);
    final hold = holdWrites;
    if (request.method == 'POST' && hold != null) await hold.future;
    final failure = intercept?.call(request);
    if (failure != null) return failure;
    final path = request.url.path;
    if (path == '/api/v1/me/') {
      return _json({
        'ok': true,
        'user': {'id': 1, 'username': 'alex'},
        'membership': {
          'role': role,
          'role_label': 'Mitglied',
          'station': {
            'id': 1,
            'name': 'RW Nord',
            'modules': {'tasks': true, if (taskBoard) 'task_board': true},
          },
        },
      });
    }
    if (path == '/api/v1/aufgaben/') return _json(_board(request.url.queryParameters));
    final match = RegExp(r'^/api/v1/aufgaben/(\d+)/status/$').firstMatch(path);
    if (match != null) {
      final body = jsonDecode(request.body) as Map;
      return _json({'item': _set(int.parse(match[1]!), body['date'], body['done'] == true)});
    }
    return _json({'ok': true, 'results': []});
  }

  Map<String, Object?> _set(int id, Object? date, bool done) {
    final item = [...items, ...previous]
        .firstWhere((e) => e['task_id'] == id && e['date'] == date);
    if (item['repeat'] == 'once' && item['due_date'] != null) {
      final ticks = onceTicks[id] ??= {};
      done ? ticks.add(date) : ticks.remove(date);
      for (final e in items.where((e) => e['task_id'] == id)) {
        e['status'] = ticks.isEmpty ? 'open' : 'done';
      }
      return Map.of(item);
    }
    final past = '$date'.compareTo(taskDay) < 0;
    item['status'] = done ? 'done' : past ? 'missed' : 'open';
    item['is_late_entry'] = done && past;
    item['completed_at'] = done ? '2026-12-25T10:00:00+01:00' : null;
    item['completed_by'] = done ? 'Alex' : '';
    return Map.of(item);
  }

  Map<String, Object?> _board(Map<String, String> query) {
    final view = query['view'];
    final day = DateTime.parse('${query['date'] ?? taskDay}T00:00:00Z');
    final (from, to) = switch (view) {
      'week' => (
          day.subtract(Duration(days: day.weekday - 1)),
          day.add(Duration(days: 7 - day.weekday)),
        ),
      'month' => (DateTime.utc(day.year, day.month), DateTime.utc(day.year, day.month + 1, 0)),
      _ => (day, day),
    };
    String text(DateTime d) => d.toIso8601String().substring(0, 10);
    final days = <Map<String, Object?>>[];
    for (var d = from; !d.isAfter(to); d = d.add(const Duration(days: 1))) {
      final own = [
        for (final e in items)
          if (e['date'] == text(d) &&
              (view != 'month' || const {'once', 'monthly'}.contains(e['repeat'])))
            e,
      ];
      if (view == 'month' && own.isEmpty) continue;
      days.add({
        'date': text(d),
        'total': own.length,
        'done': own.where((e) => e['status'] == 'done').length,
        'items': own,
      });
    }
    return {
      'view': view,
      'task_day': taskDay,
      'day_start': '08:00',
      'from': text(from),
      'to': text(to),
      'days': days,
      'previous_open': view == 'day'
          ? [for (final e in previous) if (e['status'] != 'done') e]
          : [],
    };
  }
}
