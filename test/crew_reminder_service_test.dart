import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/services/crew_reminder_service.dart';

class FakeScheduler implements ReminderScheduler {
  final scheduled = <int, DateTime>{};
  final shown = <int, String>{};
  final bodies = <int, String>{};
  final channels = <int, ReminderChannel>{};
  final cancelled = <int>[];
  var permissionRequests = 0;
  var allowed = true;
  var showSucceeds = true;
  Future<void> Function()? onPermission;
  Future<void> Function()? onSchedule;

  @override
  Future<void> requestPermission() async {
    permissionRequests++;
    await onPermission?.call();
  }

  @override
  Future<bool> notificationsAllowed() async => allowed;

  @override
  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required DateTime at,
  }) async {
    scheduled[id] = at;
    await onSchedule?.call();
  }

  @override
  Future<bool> show({
    required int id,
    required String title,
    required String body,
    ReminderChannel channel = ReminderChannel.vehicleRelease,
  }) async {
    if (!showSucceeds) return false;
    shown[id] = title;
    bodies[id] = body;
    channels[id] = channel;
    return true;
  }

  @override
  Future<void> cancel(int id) async {
    cancelled.add(id);
    scheduled.remove(id);
  }
}

/// Antwortformen von core/api/notifications.py im Server-Repository.
class FakeServer {
  List<Map<String, dynamic>> locks = [];
  List<Map<String, dynamic>> notices = [];
  int statusForLocks = 200;
  int statusForRead = 200;
  int userId = 7;
  final readIds = <int>[];
  final noticeQueries = <String?>[];

  http.Client get client => MockClient((request) async {
        if (request.url.path == '/api/v1/me/') {
          return http.Response(
            jsonEncode({
              'ok': true,
              'user': {'id': userId, 'username': 'user$userId'},
              'membership': {'role': 'member'},
            }),
            200,
          );
        }
        final read = RegExp(r'^/api/v1/benachrichtigungen/(\d+)/gelesen/$')
            .firstMatch(request.url.path);
        if (read != null && request.method == 'POST') {
          readIds.add(int.parse(read.group(1)!));
          if (statusForRead != 200) return http.Response('{}', statusForRead);
          return http.Response(jsonEncode({'ok': true, 'read': true}), 200);
        }
        if (request.url.path == '/api/v1/fahrzeuge/sperren/') {
          if (statusForLocks != 200) return http.Response('{}', statusForLocks);
          return http.Response(jsonEncode({'ok': true, 'results': locks}), 200);
        }
        if (request.url.path == '/api/v1/benachrichtigungen/') {
          noticeQueries.add(request.url.queryParameters['kinds']);
          // Wie der Server: UTF-8 (Umlaute, Anführungszeichen in Texten).
          return http.Response.bytes(
            utf8.encode(jsonEncode(
                {'ok': true, 'unread_count': notices.length, 'results': notices})),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return http.Response('{}', 404);
      });
}

void main() {
  final now = DateTime.utc(2026, 10, 22, 18, 0);
  late FakeServer server;
  late FakeScheduler scheduler;

  CrewReminderService service({String token = 'wb_x', String namespace = 'test'}) =>
      CrewReminderService(
        api: WachbuchApi(baseUrl: 'https://wache.test', token: token, client: server.client),
        scheduler: scheduler,
        store: ReminderStore(namespace: namespace),
        clock: () => now,
      );

  Map<String, dynamic> lock(String key, DateTime until) => {
        'vehicle_id': 2,
        'call_sign': 'RTW 2',
        'locked_until': until.toIso8601String(),
        'key': key,
        'title': 'RTW 2: Einwirkzeit abgelaufen',
        'body': 'Bitte Fahrzeug prüfen und den Status selbst freigeben.',
      };

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    server = FakeServer();
    scheduler = FakeScheduler();
  });

  test('schedules a local reminder at the end of the contact time', () async {
    final until = now.add(const Duration(minutes: 12));
    server.locks = [lock('vehicle_ready:2:a', until)];
    await service().sync();

    expect(scheduler.scheduled[reminderIdFor('vehicle_ready:2:a')], until);
    expect(scheduler.permissionRequests, 1);
    expect(scheduler.shown, isEmpty);
  });

  test('cancels a pending reminder when the lock disappears early', () async {
    server.locks = [lock('vehicle_ready:2:a', now.add(const Duration(minutes: 12)))];
    await service().sync();
    server.locks = [];
    await service().sync();

    expect(scheduler.cancelled, [reminderIdFor('vehicle_ready:2:a')]);
  });

  test('shows a server notice once if it was not reminded locally', () async {
    server.notices = [
      {'id': 7, 'kind': 'vehicle_ready', 'key': 'vehicle_ready:2:b', 'title': 'RTW 2: Einwirkzeit abgelaufen', 'body': 'x', 'read': false},
    ];
    await service().sync();
    await service().sync();

    expect(scheduler.shown.length, 1);
    expect(scheduler.shown.values.single, contains('RTW 2'));
    expect(scheduler.channels.values.single, ReminderChannel.vehicleRelease);
  });

  test('angezeigte Hinweise werden beim Server als gelesen markiert', () async {
    server.notices = [
      {'id': 7, 'kind': 'vehicle_ready', 'key': 'vehicle_ready:2:f', 'title': 'RTW 2', 'body': 'x', 'read': false},
      {'id': 8, 'kind': 'vehicle_ready', 'key': 'vehicle_ready:3:f', 'title': 'RTW 3', 'body': 'x', 'read': true},
    ];
    await service().sync();

    expect(scheduler.shown, hasLength(1));
    expect(server.readIds, [7]);
  });

  test('„schon angezeigt“ gilt pro Benutzer, nicht pro Token', () async {
    server.statusForRead = 500; // Hinweis bleibt serverseitig ungelesen
    server.notices = [
      {'id': 9, 'kind': 'vehicle_ready', 'key': 'vehicle_ready:2:g', 'title': 'RTW 2', 'body': 'x', 'read': false},
    ];
    await service(token: 'wb_alt', namespace: 'token-a').sync();
    expect(scheduler.shown, hasLength(1));

    // Neue Anmeldung desselben Benutzers mit neuem Token: nicht erneut zeigen.
    scheduler.shown.clear();
    await service(token: 'wb_neu', namespace: 'token-b').sync();
    expect(scheduler.shown, isEmpty);

    // Anderer Benutzer auf demselben Gerät bekommt den Hinweis.
    server.userId = 8;
    await service(token: 'wb_anderer', namespace: 'token-c').sync();
    expect(scheduler.shown, hasLength(1));
  });

  test('does not repeat a notice that the local reminder already showed', () async {
    // Erster Lauf vor Ablauf: Erinnerung geplant.
    final until = now.subtract(const Duration(minutes: 1));
    final store = ReminderStore(namespace: 'test');
    await store.writeScheduled({'vehicle_ready:2:c': until});
    server.notices = [
      {'id': 8, 'kind': 'vehicle_ready', 'key': 'vehicle_ready:2:c', 'title': 'RTW 2', 'body': 'x', 'read': false},
    ];
    await service().sync();

    expect(scheduler.shown, isEmpty);
  });

  Map<String, dynamic> readyNotice(String key) => {
        'id': 7,
        'kind': 'vehicle_ready',
        'key': key,
        'title': 'RTW 2',
        'body': 'x',
        'read': false,
      };

  test('ohne Erlaubnis bleibt der Hinweis ungelesen und erscheint später',
      () async {
    scheduler.allowed = false;
    server.notices = [readyNotice('vehicle_ready:2:p')];
    await service().sync();
    expect(scheduler.shown, isEmpty);
    expect(server.readIds, isEmpty);

    scheduler.allowed = true;
    await service().sync();
    expect(scheduler.shown, hasLength(1));
    expect(server.readIds, [7]);
  });

  test('ohne Erlaubnis gilt eine geplante Erinnerung nicht als gezeigt',
      () async {
    await ReminderStore(namespace: 'test').writeScheduled({
      'vehicle_ready:2:q': now.subtract(const Duration(minutes: 1)),
    });
    scheduler.allowed = false;
    server.locks = [lock('vehicle_ready:3:q', now.add(const Duration(minutes: 5)))];
    server.notices = [readyNotice('vehicle_ready:2:q')];
    await service().sync();
    expect(scheduler.scheduled, isEmpty);
    expect(server.readIds, isEmpty);

    scheduler.allowed = true;
    await service().sync();
    expect(scheduler.scheduled, hasLength(1));
    expect(scheduler.shown, hasLength(1));
    expect(server.readIds, [7]);
  });

  test('fehlgeschlagene Anzeige meldet den Hinweis nicht als gelesen', () async {
    scheduler.showSucceeds = false;
    server.notices = [readyNotice('vehicle_ready:2:r')];
    await service().sync();
    expect(server.readIds, isEmpty);

    scheduler.showSucceeds = true;
    await service().sync();
    expect(server.readIds, [7]);
  });

  group('LocalNotificationScheduler', () {
    const channel = MethodChannel('dexterous.com/flutter/local_notifications');
    for (final enabled in [true, false]) {
      test('fragt die Android-Erlaubnis ab ($enabled)', () async {
        TestWidgetsFlutterBinding.ensureInitialized();
        AndroidFlutterLocalNotificationsPlugin.registerWith();
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(
          channel,
          (call) async => switch (call.method) {
            'initialize' => true,
            'areNotificationsEnabled' => enabled,
            _ => null,
          },
        );
        addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

        expect(
          await LocalNotificationScheduler().notificationsAllowed(),
          enabled,
        );
      });
    }
  });

  test('Abmelden während des Abgleichs lässt keine Erinnerung zurück', () async {
    server.locks = [lock('vehicle_ready:2:z', now.add(const Duration(minutes: 12)))];
    server.notices = [
      {'id': 7, 'kind': 'vehicle_ready', 'key': 'vehicle_ready:3:z', 'title': 'RTW 3', 'body': 'x', 'read': false},
    ];
    // Abmelden beendet die Sitzung und räumt auf, bevor die Antwort da ist.
    final early = service();
    scheduler.onPermission = () async {
      early.api.endSession();
      await early.clear();
    };
    await early.sync();
    expect(scheduler.scheduled, isEmpty);

    // Dasselbe, während gerade geplant wird.
    final late = service();
    scheduler.onPermission = null;
    scheduler.onSchedule = () async {
      late.api.endSession();
      await late.clear();
    };
    await late.sync();
    expect(scheduler.scheduled, isEmpty);
    expect(await late.store.readScheduled(), isEmpty);
    expect(scheduler.shown, isEmpty);
    expect(server.readIds, isEmpty);
  });

  test('older servers without the endpoint are handled quietly', () async {
    server.statusForLocks = 404;
    await service().sync();

    expect(scheduler.scheduled, isEmpty);
    expect(scheduler.shown, isEmpty);
  });

  test('401 wird nicht still geschluckt und verwirft geplante Erinnerungen', () async {
    server.locks = [lock('vehicle_ready:2:e', now.add(const Duration(minutes: 5)))];
    final reminders = service();
    await reminders.sync();
    expect(scheduler.scheduled, isNotEmpty);

    server.statusForLocks = 401;
    await expectLater(
      reminders.sync(),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 401)),
    );
    expect(scheduler.scheduled, isEmpty);
  });

  test('clear removes all planned reminders', () async {
    server.locks = [lock('vehicle_ready:2:d', now.add(const Duration(minutes: 5)))];
    final reminders = service();
    await reminders.sync();
    await reminders.clear();

    expect(scheduler.scheduled, isEmpty);
    expect(await ReminderStore(namespace: 'test').readScheduled(), isEmpty);
  });

  test('unbekannte Hinweisart wird weder angezeigt noch als gelesen gemeldet',
      () async {
    // Ein älterer Server ignoriert ?kinds= und liefert alles; die App filtert
    // selbst und lässt Arten späterer Server ungelesen.
    server.notices = [
      {
        'id': 20,
        'kind': 'shift_swap',
        'key': 'shift_swap:1',
        'title': 'Künftige Hinweisart',
        'body': 'Inhalt, den App 1.2 nicht kennt.',
        'read': false,
      },
      {'id': 21, 'key': 'ohne_art:1', 'title': 'Ohne Art', 'body': 'x', 'read': false},
    ];
    await service().sync();

    expect(scheduler.shown, isEmpty);
    expect(server.readIds, isEmpty);
  });

  test('Posteingang fragt genau die bekannten Arten ab (?kinds=)', () async {
    await service().sync();

    expect(server.noticeQueries.single!.split(','), {
      'vehicle_ready',
      'coffee_due',
      'system_health',
      'mpg_training_missing',
      'deadline_due',
      'sop_due',
      'chat_security',
    });
  });

  test('Arten von 0.28 erscheinen und genau diese werden gelesen gemeldet',
      () async {
    server.notices = [
      {
        'id': 30,
        'kind': 'deadline_due',
        'key': 'deadline:stk:4:7:2026-11-16',
        'title': 'Frist in 7 Tagen: STK RTW 1',
        'body': 'Bitte Termin vereinbaren.',
        'url': '/fuhrpark/v/rtw-1/',
        'read': false,
      },
      {
        'id': 31,
        'kind': 'deadline_due',
        'key': 'deadline_weekly_digest:3:2026-W46',
        'title': 'Wochenübersicht KW 46: 2 Fristen',
        'body': 'STK RTW 1 · HU KTW 2',
        'url': '/fristen/',
        'read': false,
      },
      {
        'id': 32,
        'kind': 'sop_due',
        'key': 'deadline:sop:5:7:7:2026-11-16',
        'title': 'Lesefrist Dienstanweisung DA-5',
        'body': 'Bitte bestätigen.',
        'url': '/orga/sop/da-5/',
        'read': false,
      },
      {
        'id': 33,
        'kind': 'mpg_training_missing',
        'key': 'mpg_training:1:7',
        'title': 'MPG: Fehlende Einweisung',
        'body': 'Defi 2',
        'read': false,
      },
      {
        'id': 34,
        'kind': 'system_health',
        'key': 'host_health:disk',
        'title': 'Staffeta: technische Störung',
        'body': 'Speicher fast voll.',
        'read': false,
      },
      {
        'id': 35,
        'kind': 'shift_swap',
        'key': 'shift_swap:2',
        'title': 'Künftige Art',
        'body': 'x',
        'read': false,
      },
    ];
    await service().sync();

    expect(scheduler.shown.values, containsAll([
      'Frist in 7 Tagen: STK RTW 1',
      'Wochenübersicht KW 46: 2 Fristen',
      'Lesefrist Dienstanweisung DA-5',
      'MPG: Fehlende Einweisung',
      'Staffeta: technische Störung',
    ]));
    expect(scheduler.shown.values, isNot(contains('Künftige Art')));
    expect(server.readIds, [30, 31, 32, 33, 34]);
    // Eigener Kanal, damit sich Fristen getrennt von der Fahrzeugfreigabe
    // stummschalten lassen.
    expect(scheduler.channels.values.toSet(), {ReminderChannel.stationNotices});
  });

  test('Kaffeekasse-Hinweis (coffee_due) wird angezeigt', () async {
    server.notices = [
      {
        'id': 22,
        'kind': 'coffee_due',
        'key': 'coffee_due:2026-10',
        'title': 'Kaffeekasse: Beitrag offen',
        'body': 'Oktober ist noch offen.',
        'read': false,
      },
    ];
    await service().sync();

    expect(scheduler.shown.values.single, 'Kaffeekasse: Beitrag offen');
    expect(server.readIds, [22]);
  });

  test('MPG-Einweisung: Name der Person erscheint nicht auf dem Gerät',
      () async {
    server.notices = [
      {
        'id': 40,
        'kind': 'mpg_training_missing',
        'key': 'mpg_training_missing:3:9:7',
        'title': 'Funktionskontrolle ohne Einweisung: Defi 2',
        'body': 'Alex Muster hat eine Funktionskontrolle an „Defi 2“ '
            'durchgeführt, ohne dass eine gültige Geräteeinweisung vorliegt.',
        'read': false,
      },
      {
        'id': 41,
        'kind': 'deadline_due',
        'key': 'deadline:stk:4:7:2026-11-16',
        'title': 'Frist in 7 Tagen: STK RTW 1',
        'body': 'Bitte Termin vereinbaren.',
        'read': false,
      },
    ];
    await service().sync();

    final mpg = reminderIdFor('mpg_training_missing:3:9:7');
    expect(scheduler.shown[mpg], 'Funktionskontrolle ohne Einweisung: Defi 2');
    expect(scheduler.bodies[mpg], isNot(contains('Alex')));
    expect(scheduler.bodies[mpg], deviceLocalizations().noticePrivateBody);
    // Andere Arten behalten ihren Text.
    expect(
      scheduler.bodies[reminderIdFor('deadline:stk:4:7:2026-11-16')],
      'Bitte Termin vereinbaren.',
    );
    expect(server.readIds, [40, 41]);
  });

  test('reminder ids are stable and positive', () {
    expect(reminderIdFor('vehicle_ready:2:a'), reminderIdFor('vehicle_ready:2:a'));
    expect(reminderIdFor('vehicle_ready:2:a'), isNot(reminderIdFor('vehicle_ready:3:a')));
    expect(reminderIdFor('x') >= 0, isTrue);
  });
}
