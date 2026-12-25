import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:wachbuch_mobile/api/api_cache.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/demo/demo_api.dart';
import 'package:wachbuch_mobile/demo/demo_profiles.dart';
import 'package:wachbuch_mobile/demo/demo_tasks.dart';
import 'package:wachbuch_mobile/models/station_task.dart';
import 'package:wachbuch_mobile/screens/tasks_screen.dart' show isoWeek;
import 'package:wachbuch_mobile/state/station_tasks.dart';

import 'station_tasks_server.dart';

class _MemoryCache implements ApiCache {
  final Map<String, Map<String, dynamic>> values = {};

  @override
  Future<void> clear() async => values.clear();
  @override
  Future<Map<String, dynamic>?> readJson(String key) async => values[key];
  @override
  Future<void> writeJson(String key, Map<String, dynamic> value) async =>
      values[key] = value;
  @override
  Future<void> remove(String key) async => values.remove(key);
  @override
  Future<DateTime?> lastUpdatedAt() async => null;
  @override
  Future<DateTime?> oldestOrLatestTimestamp() async => null;
}

void main() {
  group('Vertrag ADR-0007', () {
    test('Lesen: Adresse, Sprache und Inhalt', () async {
      final server = TasksServer();
      final board = await server.api().stationTasks(language: 'de');
      expect(server.reads.single.url.queryParameters, {'view': 'day'});
      expect(server.reads.single.headers['Accept-Language'], 'de');
      expect(board.taskDay, DateTime.utc(2026, 12, 25));
      expect(board.nextDayStart, DateTime(2026, 12, 26, 8));
      expect(board.itemsOf(board.taskDay), hasLength(3));
      expect(board.previousOpen.map((e) => e.status).toSet(), {StationTaskStatus.missed});
      final done = board.itemsOf(board.taskDay).first;
      expect(done.completedBy, 'Alex');
      expect(done.completedAt, DateTime.utc(2026, 12, 25, 8, 12));

      await server.api().stationTasks(
            view: StationTaskView.month,
            date: DateTime.utc(2026, 11),
          );
      expect(
        server.reads.last.url.queryParameters,
        {'view': 'month', 'date': '2026-11-01'},
      );
    });

    test('unbekannte Werte und kaputte Einträge stören nicht', () {
      final board = StationTaskBoard.fromJson({
        'task_day': '2026-12-25',
        'neu': 1,
        'days': [
          {
            'date': '2026-12-25',
            'items': [
              {...taskItem(1, '2026-12-25', 'A'), 'status': 'später', 'repeat': 'yearly'},
              {'title': 'ohne Kennung'},
              'Unsinn',
            ],
          },
          {'date': 'kaputt'},
        ],
      })!;
      expect(board.days.single.items.single.status, StationTaskStatus.open);
      expect(board.nextDayStart, isNull);
      expect(StationTaskBoard.fromJson({'days': []}), isNull);
    });

    test('Zeitpunkt des Servers gilt vor der Uhrzeit am Gerät', () {
      final board = StationTaskBoard.fromJson({
        'task_day': '2026-12-25',
        'day_start': '08:00',
        'next_day_start': '2026-12-26T08:00:00+05:00',
      })!;
      final end = DateTime.utc(2026, 12, 26, 3);
      expect(board.nextDayStart!.isAtSameMomentAs(end), isTrue);
      expect(board.isPast(end.toLocal()), isTrue);
      expect(
        board.isPast(end.subtract(const Duration(minutes: 1)).toLocal()),
        isFalse,
      );
    });

    test('Abhaken: Adresse, Inhalt, einmal gesendet', () async {
      final server = TasksServer();
      final entry = await server
          .api()
          .setStationTaskDone(1, DateTime.utc(2026, 12, 24), done: true);
      expect(server.writes.single.url.path, '/api/v1/aufgaben/1/status/');
      expect(jsonDecode(server.writes.single.body), {'date': '2026-12-24', 'done': true});
      expect(entry.isLateEntry, isTrue);

      server.intercept = (_) => TasksServer.error(500, 'kaputt');
      await expectLater(
        server.api().setStationTaskDone(1, DateTime.utc(2026, 12, 24), done: true),
        throwsA(isA<ApiException>()),
      );
      expect(server.writes, hasLength(2));
    });

    test('Lesen wartet auf ein laufendes Häkchen', () async {
      final server = TasksServer()..holdWrites = Completer();
      final api = server.api();
      final write = api.setStationTaskDone(1, DateTime.utc(2026, 12, 25), done: true);
      final read = api.stationTasks();
      await pumpEventQueue();
      expect(server.reads, isEmpty);
      server.holdWrites!.complete();
      await write;
      final board = await read;
      expect(board.itemsOf(board.taskDay).where((e) => e.isDone), hasLength(2));
    });

    test('fehlendes Recht ist vom Rollenfehler zu unterscheiden', () {
      expect(ApiException(403, 'Scope read:tasks fehlt.').isMissingScope, isTrue);
      expect(ApiException(403, 'Keine Berechtigung.').isMissingScope, isFalse);
      expect(ApiException(401, 'Scope').isMissingScope, isFalse);
    });

    test('nichts landet im Offline-Cache', () async {
      final cache = _MemoryCache();
      final server = TasksServer();
      final api = server.api(cache: cache);
      await api.me();
      await api.stationTasks();
      expect(cache.values.keys, ['me']);
      server.intercept = (_) => throw http.ClientException('offline');
      await expectLater(
        api.stationTasks(),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 0)),
      );
    });
  });

  group('Steuerung', () {
    late TasksServer server;
    late StationTasksController tasks;
    late DateTime clock;

    setUp(() async {
      server = TasksServer();
      clock = DateTime(2026, 12, 25, 10);
      tasks = StationTasksController(api: server.api(), clock: () => clock);
      await tasks.load();
    });
    tearDown(() => tasks.dispose());

    StationTaskEntry entry(int id) => tasks.board!
        .itemsOf(tasks.board!.taskDay)
        .firstWhere((e) => e.taskId == id);

    test('Häkchen steht sofort, der letzte Wunsch gewinnt', () async {
      server.holdWrites = Completer();
      final first = tasks.setDone(entry(1), true);
      expect(tasks.current(entry(1)).isDone, isTrue);
      await pumpEventQueue();
      await tasks.setDone(entry(1), false);
      await tasks.setDone(entry(1), true);
      await tasks.setDone(entry(1), false);
      expect(tasks.current(entry(1)).isDone, isFalse);
      expect(server.writes, hasLength(1));
      server.holdWrites!.complete();
      expect(await first, isNull);
      expect(server.sentDone, [true, false]);
      expect(tasks.current(entry(1)).isDone, isFalse);
      expect(server.items[1]['status'], 'open');
    });

    test('Fehler stellt den alten Stand wieder her', () async {
      server.intercept =
          (r) => r.method == 'POST' ? TasksServer.error(409, 'gilt nicht') : null;
      final error = await tasks.setDone(entry(1), true);
      expect(error!.statusCode, 409);
      expect(tasks.current(entry(1)).isDone, isFalse);
      await pumpEventQueue();
      expect(server.reads, hasLength(2));
    });

    test('Fehler eines überholten Wunsches wird nicht gemeldet', () async {
      server.holdWrites = Completer();
      var calls = 0;
      server.intercept = (r) => r.method == 'POST' && calls++ == 0
          ? TasksServer.error(500, 'kaputt')
          : null;
      final first = tasks.setDone(entry(1), true);
      await tasks.setDone(entry(1), false);
      server.holdWrites!.complete();
      expect(await first, isNull);
      expect(server.sentDone, [true, false]);
    });

    test('Laden während des Abhakens zeigt keinen alten Stand', () async {
      final reload = tasks.load();
      final write = tasks.setDone(entry(1), true);
      await Future.wait([reload, write]);
      await pumpEventQueue();
      expect(tasks.current(entry(1)).isDone, isTrue);
      expect(tasks.doneCount(tasks.board!.itemsOf(tasks.board!.taskDay)), 2);
    });

    test('zweites Tippen in Eile zählt nicht', () {
      expect(tasks.acceptTap(entry(1)), isTrue);
      expect(tasks.acceptTap(entry(1)), isFalse);
      expect(tasks.acceptTap(entry(2)), isTrue);
      clock = clock.add(const Duration(milliseconds: 600));
      expect(tasks.acceptTap(entry(1)), isTrue);
    });

    test('einmalige Aufgabe mit Frist ist an allen Tagen erledigt', () async {
      server.items = [
        for (final day in ['24', '25', '26'])
          taskItem(9, '2026-12-$day', 'Spinde', repeat: 'once', due: '2026-12-28'),
      ];
      await tasks.show(StationTaskView.week);
      final days = tasks.board!.days.expand((d) => d.items).toList();
      expect(days, hasLength(3));
      await tasks.setDone(days[1], true);
      expect(days.map((e) => tasks.current(e).isDone), everyElement(isTrue));
      expect(tasks.current(days[0]).date, DateTime.utc(2026, 12, 24));
    });

    test('Häkchen von einem anderen Tag: Fehler statt „wieder offen“', () async {
      server.items = [
        for (final day in ['24', '25'])
          taskItem(9, '2026-12-$day', 'Spinde', repeat: 'once', due: '2026-12-28'),
      ];
      await tasks.show(StationTaskView.week);
      final days = tasks.board!.days.expand((d) => d.items).toList();
      expect(await tasks.setDone(days[0], true), isNull);
      final reads = server.reads.length;
      expect(await tasks.setDone(days[1], false), isA<TickedOnOtherDay>());
      expect(tasks.current(days[1]).isDone, isTrue);
      await pumpEventQueue();
      expect(server.reads, hasLength(reads + 1));
      // Am Tag des Häkchens geht es.
      expect(await tasks.setDone(days[0], false), isNull);
      expect(tasks.current(days[1]).isDone, isFalse);
    });

    test('Titel und Pfeile bleiben auf dem Weg zurück, auch ohne Netz', () async {
      for (final (view, start) in [
        (StationTaskView.week, DateTime.utc(2026, 12, 21)),
        (StationTaskView.month, DateTime.utc(2026, 12)),
      ]) {
        await tasks.show(view);
        await tasks.move(1);
        server.intercept = (_) => TasksServer.error(409, 'kaputt');
        final back = tasks.move(-1);
        expect(tasks.loading, isTrue);
        expect(tasks.periodStart, start);
        await back;
        expect(tasks.board, isNull);
        expect(tasks.periodStart, start);
        server.intercept = null;
        await tasks.move(-1);
        expect(tasks.board!.from.isBefore(start), isTrue);
      }
    });

    test('Woche und Monat vor und zurück, laufender Zeitraum ohne Datum', () async {
      await tasks.show(StationTaskView.week);
      expect(tasks.board!.from, DateTime.utc(2026, 12, 21));
      await tasks.move(-1);
      expect(server.reads.last.url.queryParameters['date'], '2026-12-14');
      expect(tasks.isCurrentPeriod, isFalse);
      await tasks.move(1);
      expect(server.reads.last.url.queryParameters.containsKey('date'), isFalse);
      expect(tasks.isCurrentPeriod, isTrue);

      await tasks.show(StationTaskView.month);
      await tasks.move(1);
      expect(tasks.board!.from, DateTime.utc(2027));
      await tasks.move(1);
      expect(tasks.board!.from, DateTime.utc(2027, 2));
      await tasks.showCurrentPeriod();
      expect(tasks.board!.from, DateTime.utc(2026, 12));
    });

    test('Häkchen gilt nach Wechsel der Ansicht auch dort', () async {
      await tasks.show(StationTaskView.week);
      await tasks.show(StationTaskView.day);
      await tasks.setDone(entry(1), true);
      await tasks.show(StationTaskView.week);
      expect(tasks.current(entry(1)).isDone, isTrue);
      await tasks.show(StationTaskView.day);
      expect(tasks.current(entry(1)).isDone, isTrue);
    });
  });

  test('Kalenderwoche nach ISO 8601', () {
    expect(isoWeek(DateTime.utc(2026, 12, 21)), 52);
    expect(isoWeek(DateTime.utc(2026, 12, 28)), 53);
    expect(isoWeek(DateTime.utc(2027, 1, 4)), 1);
    expect(isoWeek(DateTime.utc(2024, 12, 30)), 1);
  });

  group('Demo', () {
    for (final service in DemoService.values) {
      test('${service.name}: alle drei Ansichten haben Inhalt', () async {
        final profile = demoProfileFor(service);
        expect(((profile.me['membership'] as Map)['station'] as Map)['modules'],
            containsPair('task_board', true));
        final api = DemoWachbuchApi(profile: profile);
        final day = await api.stationTasks();
        expect(day.previousOpen, hasLength(2));
        final items = day.itemsOf(day.taskDay);
        expect(items.where((e) => e.isDone), hasLength(3));
        expect(items.where((e) => !e.isDone), isNotEmpty);
        final week = await api.stationTasks(view: StationTaskView.week, language: 'en');
        expect(week.days, hasLength(7));
        expect(week.days.first.items.first.repeatLabel, 'Every day');
        final month = await api.stationTasks(view: StationTaskView.month);
        expect(month.days.length, greaterThanOrEqualTo(3));
        expect(
          month.days.expand((d) => d.items).map((e) => e.repeatLabel),
          isNot(contains('Jeden Tag')),
        );
      });
    }

    test('Abhaken, Nachtragen und Zurücknehmen bleiben in der Sitzung', () async {
      final api = DemoWachbuchApi(profile: demoProfileFor(DemoService.ffw));
      final previous = (await api.stationTasks()).previousOpen.first;
      final late =
          await api.setStationTaskDone(previous.taskId, previous.date, done: true);
      expect(late.isLateEntry, isTrue);
      expect(late.completedBy, 'demo-wf');
      final copy = api.copyWithToken('wb_demo_neu');
      expect((await copy.stationTasks()).previousOpen, hasLength(1));
      await copy.setStationTaskDone(previous.taskId, previous.date, done: false);
      expect((await copy.stationTasks()).previousOpen, hasLength(2));
    });

    test('vor 8 Uhr zählt noch der Vortag', () {
      final tasks = DemoStationTasks(
        tasks: demoProfileFor(DemoService.polizei).tasks,
        username: 'demo',
        clock: () => DateTime(2026, 12, 25, 7, 59),
      );
      final board = tasks.board(StationTaskView.day, null, 'de');
      expect(board.taskDay, DateTime.utc(2026, 12, 24));
      expect(board.isBeforeDayStart(DateTime(2026, 12, 25, 7, 59)), isTrue);
      expect(board.isBeforeDayStart(DateTime(2026, 12, 25, 8)), isFalse);
      expect(board.isPast(DateTime(2026, 12, 25, 7, 59)), isFalse);
      expect(board.isPast(DateTime(2026, 12, 25, 8)), isTrue);
    });
  });
}
