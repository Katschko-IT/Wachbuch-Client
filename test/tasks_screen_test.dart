import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:wachbuch_mobile/demo/demo_api.dart';
import 'package:wachbuch_mobile/demo/demo_profiles.dart';
import 'package:wachbuch_mobile/screens/home_shell.dart';
import 'package:wachbuch_mobile/screens/tasks_screen.dart';
import 'package:wachbuch_mobile/theme/app_theme.dart';

import 'station_tasks_server.dart';
import 'test_localization.dart';

const _row1 = Key('task-1-2026-12-25');
const _row2 = Key('task-2-2026-12-25');

void main() {
  late TasksServer server;
  late DateTime clock;

  setUp(() {
    server = TasksServer();
    clock = DateTime(2026, 12, 25, 10);
  });

  void size(WidgetTester tester, Size value) {
    tester.view.physicalSize = value;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> open(
    WidgetTester tester, {
    Size view = const Size(400, 1400),
    double scale = 1,
    Locale locale = const Locale('de'),
  }) async {
    size(tester, view);
    await tester.pumpWidget(localizedApp(
      locale: locale,
      theme: buildWachbuchTheme(Brightness.light),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: TasksScreen(api: server.api(), clock: () => clock),
    ));
    await tester.pumpAndSettle();
  }

  bool checked(WidgetTester tester, Key row) => tester
      .widget<CheckboxListTile>(
        find.descendant(of: find.byKey(row), matching: find.byType(CheckboxListTile)),
      )
      .value!;

  testWidgets('Heute: Vortag, dann offen, dann erledigt', (tester) async {
    await open(tester);
    expect(find.text('Freitag, 25. Dezember'), findsOneWidget);
    expect(find.text('1 von 3 erledigt'), findsOneWidget);
    double top(String text) => tester.getTopLeft(find.text(text).first).dy;
    expect(top('Vom Vortag nicht erledigt'), lessThan(top('Offen')));
    expect(top('Offen'), lessThan(top('Erledigt')));
    expect(find.text('nicht erledigt'), findsNWidgets(2));
    expect(find.text('Donnerstag, 24. Dezember · Jeden Tag'), findsNWidgets(2));
    expect(find.byKey(const Key('tasks-before-start')), findsNothing);
  });

  testWidgets('vor der Startzeit steht der Aufgabentag da', (tester) async {
    server.taskDay = '2026-12-24';
    clock = DateTime(2026, 12, 25, 3);
    await open(tester);
    expect(
      find.text('Es zählt noch der Aufgabentag Donnerstag, 24. Dezember. '
          'Der neue beginnt um 08:00 Uhr.'),
      findsOneWidget,
    );
  });

  testWidgets('ein Tipp hakt sofort ab, die Zeile bleibt stehen', (tester) async {
    await open(tester);
    expect(tester.getSize(find.byKey(_row1)).height, greaterThanOrEqualTo(48));
    final before = tester.getTopLeft(find.byKey(_row1));
    final next = tester.getTopLeft(find.byKey(_row2));
    server.holdWrites = Completer();
    await tester.tap(find.byKey(_row1));
    await tester.pump();
    expect(checked(tester, _row1), isTrue);
    expect(find.text('2 von 3 erledigt'), findsOneWidget);
    // Doppelt getippt: nichts kippt zurück, keine andere Aufgabe ist betroffen.
    await tester.tapAt(before + const Offset(100, 20));
    await tester.pump();
    server.holdWrites!.complete();
    await tester.pumpAndSettle();
    expect(checked(tester, _row1), isTrue);
    expect(checked(tester, _row2), isFalse);
    expect(tester.getTopLeft(find.byKey(_row1)), before);
    expect(tester.getTopLeft(find.byKey(_row2)), next);
    expect(server.sentDone, [true]);
    expect(find.text('erledigt'), findsOneWidget);
    // Nach dem Laden stehen Uhrzeit und Name dabei.
    await tester.tap(find.byTooltip('Aktualisieren'));
    await tester.pumpAndSettle();
    expect(find.textContaining('erledigt · '), findsNWidgets(2));
  });

  testWidgets('Rückgängig nimmt das Häkchen zurück', (tester) async {
    await open(tester);
    await tester.tap(find.byKey(_row1));
    await tester.pumpAndSettle();
    expect(find.text('„Fahrzeugcheck“ erledigt'), findsOneWidget);
    await tester.tap(find.text('Rückgängig'));
    await tester.pumpAndSettle();
    expect(checked(tester, _row1), isFalse);
    expect(server.sentDone, [true, false]);
  });

  testWidgets('Rückgängig wirkt auch nach dem Verlassen der Seite', (tester) async {
    size(tester, const Size(400, 1400));
    await tester.pumpWidget(localizedApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => TasksScreen(api: server.api(), clock: () => clock),
            )),
            child: const Text('auf'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('auf'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(_row1));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Zurück'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rückgängig'));
    await tester.pumpAndSettle();
    expect(server.sentDone, [true, false]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Nachtrag für den Vortag steht als Text da', (tester) async {
    await open(tester);
    await tester.tap(find.byKey(const Key('task-1-2026-12-24')));
    await tester.pumpAndSettle();
    expect(find.text('nachgetragen'), findsOneWidget);
    expect(find.text('nicht erledigt'), findsOneWidget);
  });

  testWidgets('Fehler beim Speichern: zurück mit Meldung', (tester) async {
    await open(tester);
    server.intercept =
        (r) => r.method == 'POST' ? throw http.ClientException('weg') : null;
    await tester.tap(find.byKey(_row1));
    await tester.pumpAndSettle();
    expect(checked(tester, _row1), isFalse);
    expect(
      find.text('Keine Verbindung: „Fahrzeugcheck“ ist nicht gespeichert.'),
      findsOneWidget,
    );
  });

  testWidgets('ohne Verbindung lässt sich nichts abhaken', (tester) async {
    await open(tester);
    server.intercept = (_) => throw http.ClientException('weg');
    await tester.tap(find.byTooltip('Aktualisieren'));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Erneut'), findsOneWidget);
    await tester.tap(find.byKey(_row1));
    await tester.pumpAndSettle();
    expect(server.writes, isEmpty);
    expect(checked(tester, _row1), isFalse);
    expect(find.text('Ohne Verbindung kannst du nichts abhaken.'), findsOneWidget);
  });

  testWidgets('altes App-Token: Bitte neu anmelden', (tester) async {
    server.intercept = (_) => TasksServer.error(403, 'Scope read:tasks fehlt.');
    await open(tester);
    expect(
      find.text('Bitte melde dich einmal neu an, um die Aufgaben zu sehen.'),
      findsOneWidget,
    );
  });

  testWidgets('ohne can_toggle ist das Kästchen gesperrt', (tester) async {
    server.items = [taskItem(1, '2026-12-25', 'Fremd', canToggle: false)];
    await open(tester);
    await tester.tap(find.byKey(_row1));
    await tester.pumpAndSettle();
    expect(server.writes, isEmpty);
  });

  testWidgets('Woche: Leiste mit Zahlen, Tag wählen, Woche wechseln', (tester) async {
    server.items.add(taskItem(5, '2026-12-22', 'Material bestellen', status: 'missed'));
    await open(tester);
    await tester.tap(find.byKey(const Key('tasks-view-week')));
    await tester.pumpAndSettle();
    expect(find.text('KW 52'), findsOneWidget);
    expect(find.text('1/3'), findsOneWidget);
    expect(find.text('0/1'), findsOneWidget);
    expect(find.text('Freitag, 25. Dezember'), findsOneWidget);
    await tester.tap(find.byKey(const Key('tasks-day-2026-12-22')));
    await tester.pumpAndSettle();
    expect(find.text('Dienstag, 22. Dezember'), findsOneWidget);
    expect(find.text('Nicht erledigt'), findsOneWidget);
    await tester.tap(find.byKey(const Key('tasks-next')));
    await tester.pumpAndSettle();
    expect(find.text('KW 53'), findsOneWidget);
    expect(find.text('Montag, 28. Dezember'), findsOneWidget);
    await tester.tap(find.byKey(const Key('tasks-current')));
    await tester.pumpAndSettle();
    expect(find.text('Freitag, 25. Dezember'), findsOneWidget);
  });

  testWidgets('Woche: Vergangenes heißt nur nach Auskunft des Servers versäumt', (tester) async {
    server.items
      ..add(taskItem(5, '2026-12-22', 'Material bestellen', status: 'missed'))
      ..add(taskItem(6, '2026-12-22', 'Neu angelegt'))
      ..add(taskItem(8, '2026-12-22', 'Jacken', repeat: 'once', due: '2026-12-27'));
    await open(tester);
    await tester.tap(find.byKey(const Key('tasks-view-week')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tasks-day-2026-12-22')));
    await tester.pumpAndSettle();
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(top('Nicht erledigt'), lessThan(top('Material bestellen')));
    expect(top('Material bestellen'), lessThan(top('Offen')));
    expect(top('Offen'), lessThan(top('Neu angelegt')));
    expect(top('Offen'), lessThan(top('Jacken')));
  });

  testWidgets('Monat: nach Datum, ohne tägliche Aufgaben', (tester) async {
    server.items.add(
      taskItem(7, '2026-12-28', 'Reifen abholen', repeat: 'once', due: '2026-12-28'),
    );
    await open(tester);
    await tester.tap(find.byKey(const Key('tasks-view-month')));
    await tester.pumpAndSettle();
    expect(find.text('Dezember 2026'), findsOneWidget);
    expect(find.text('Montag, 28. Dezember'), findsOneWidget);
    expect(find.text('Reifen abholen'), findsOneWidget);
    expect(find.text('Küche'), findsNothing);
    await tester.tap(find.byKey(const Key('tasks-previous')));
    await tester.pumpAndSettle();
    expect(find.text('November 2026'), findsOneWidget);
    expect(find.text('Keine Aufgaben'), findsOneWidget);
  });

  testWidgets('lädt bei Rückkehr in die App neu', (tester) async {
    await open(tester);
    expect(server.reads, hasLength(1));
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.paused);
    // Im Hintergrund läuft kein Wecker.
    await tester.pump(const Duration(days: 2));
    expect(server.reads, hasLength(1));
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(server.reads, hasLength(2));
  });

  testWidgets('lädt beim Wechsel des Aufgabentags neu', (tester) async {
    clock = DateTime(2026, 12, 26, 7, 59);
    await open(tester);
    clock = DateTime(2026, 12, 26, 8, 1);
    // Der Server hängt nach: Die App fragt später noch einmal.
    await tester.pump(const Duration(seconds: 66));
    await tester.pumpAndSettle();
    expect(server.reads, hasLength(2));
    server.taskDay = '2026-12-26';
    server.items = [taskItem(1, '2026-12-26', 'Fahrzeugcheck')];
    await tester.pump(const Duration(seconds: 61));
    await tester.pumpAndSettle();
    expect(server.reads, hasLength(3));
    expect(find.text('Samstag, 26. Dezember'), findsOneWidget);
  });

  testWidgets('Aufgabe von einem anderen Tag: Meldung statt „wieder offen“',
      (tester) async {
    server.items = [
      for (final day in ['24', '25'])
        taskItem(1, '2026-12-$day', 'Spinde',
            repeat: 'once', due: '2026-12-28', status: 'done'),
    ];
    server.onceTicks[1] = {'2026-12-24'};
    await open(tester);
    await tester.tap(find.byKey(_row1));
    await tester.pumpAndSettle();
    expect(server.sentDone, [false]);
    expect(checked(tester, _row1), isTrue);
    expect(find.text('„Spinde“ wieder offen'), findsNothing);
    expect(
      find.text('„Spinde“ wurde an einem anderen Tag abgehakt und lässt sich '
          'nur dort wieder öffnen.'),
      findsOneWidget,
    );
  });

  testWidgets('Tageswechsel auch nach Fehler und Wechsel der Ansicht', (tester) async {
    clock = DateTime(2026, 12, 26, 7, 59);
    server.intercept = (_) => TasksServer.error(400, 'kaputt');
    await open(tester);
    server.intercept = null;
    await tester.tap(find.byKey(const Key('tasks-view-week')));
    await tester.pumpAndSettle();
    expect(find.text('Freitag, 25. Dezember'), findsOneWidget);
    server.taskDay = '2026-12-26';
    clock = DateTime(2026, 12, 26, 8, 1);
    await tester.pump(const Duration(seconds: 66));
    await tester.pumpAndSettle();
    expect(find.text('Samstag, 26. Dezember'), findsOneWidget);
  });

  testWidgets('nach einem Serverfehler lädt die Seite von selbst nach', (tester) async {
    server.intercept = (_) => TasksServer.error(503, 'gleich wieder da');
    await open(tester);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Gerade nicht abrufbar'), findsOneWidget);
    server.intercept = null;
    await tester.pump(const Duration(seconds: 61));
    await tester.pumpAndSettle();
    expect(find.text('1 von 3 erledigt'), findsOneWidget);
  });

  testWidgets('fehlende Rechte werden nicht von selbst wiederholt', (tester) async {
    server.intercept = (_) => TasksServer.error(403, 'Scope read:tasks fehlt.');
    await open(tester);
    final reads = server.reads.length;
    await tester.pump(const Duration(minutes: 10));
    expect(server.reads, hasLength(reads));
  });

  testWidgets('alte Liste nach der Startzeit: als alt gekennzeichnet', (tester) async {
    await open(tester);
    clock = DateTime(2026, 12, 26, 10);
    server.intercept = (_) => TasksServer.error(400, 'kaputt');
    await tester.tap(find.byTooltip('Aktualisieren'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('tasks-before-start')), findsNothing);
    expect(
      find.text('Stand vom Freitag, 25. Dezember. Bitte neu laden.'),
      findsOneWidget,
    );
    server.intercept = null;
    server.taskDay = '2026-12-26';
    await tester.tap(find.byTooltip('Aktualisieren'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('tasks-outdated')), findsNothing);
  });

  testWidgets('Woche zurück ohne Antwort: Titel und Pfeile bleiben', (tester) async {
    await open(tester);
    await tester.tap(find.byKey(const Key('tasks-view-week')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tasks-next')));
    await tester.pumpAndSettle();
    server.intercept = (_) => TasksServer.error(400, 'kaputt');
    await tester.tap(find.byKey(const Key('tasks-previous')));
    await tester.pumpAndSettle();
    expect(find.text('KW 52'), findsOneWidget);
    for (final key in ['tasks-previous', 'tasks-next']) {
      expect(tester.widget<IconButton>(find.byKey(Key(key))).onPressed, isNotNull);
    }
  });

  testWidgets('Vorleser: Kästchen mit Zustand, Tag mit ganzem Text', (tester) async {
    final handle = tester.ensureSemantics();
    await open(tester);
    expect(
      tester.getSemantics(find.text('Küche')),
      isSemantics(hasCheckedState: true, isChecked: true, hasTapAction: true),
    );
    expect(tester.getSemantics(find.text('Küche')).label, contains('erledigt'));
    await tester.tap(find.byKey(const Key('tasks-view-week')));
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel('Heute, Freitag, 25. Dezember, 1 von 3 erledigt'),
      findsOneWidget,
    );
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  });

  for (final (view, scale) in [
    (const Size(320, 700), 2.0),
    (const Size(320, 700), 1.0),
    (const Size(1200, 800), 1.3),
  ]) {
    testWidgets('kein Überlauf bei ${view.width.toInt()} px, Schrift $scale', (tester) async {
      server.items.add(taskItem(8, '2026-12-25', 'Verfallsdaten im Lager und Desinfektionsmittel prüfen',
          repeat: 'monthly', status: 'done', notes: 'Bitte alles notieren.'));
      for (final locale in const [Locale('de'), Locale('en')]) {
        await tester.pumpWidget(const SizedBox());
        await open(tester, view: view, scale: scale, locale: locale);
        for (final name in ['week', 'month', 'day']) {
          await tester.tap(find.byKey(Key('tasks-view-$name')));
          await tester.pumpAndSettle();
          if (name != 'day') {
            await tester.tap(find.byKey(const Key('tasks-next')));
            await tester.pumpAndSettle();
          }
          await tester.drag(find.byType(ListView), const Offset(0, -600));
          await tester.pumpAndSettle();
          await tester.drag(find.byType(ListView), const Offset(0, 2000));
          await tester.pumpAndSettle();
        }
        expect(tester.takeException(), isNull);
      }
    });
  }

  group('Startseite', () {
    Future<void> home(WidgetTester tester) async {
      size(tester, const Size(420, 2000));
      await tester.pumpWidget(localizedApp(
        home: HomeShell(
          api: server.api(),
          onLogout: () async {},
          onChangeServer: () async {},
        ),
      ));
      await tester.pumpAndSettle();
    }

    testWidgets('zeigt den Stand und lädt nach der Rückkehr neu', (tester) async {
      await home(tester);
      expect(find.text('1 von 3 erledigt'), findsOneWidget);
      expect(find.text('2 vom Vortag nicht erledigt'), findsOneWidget);
      await tester.tap(find.byKey(const Key('module-tile-tasks')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_row1));
      await tester.pump();
      await tester.tap(find.byTooltip('Zurück'));
      await tester.pumpAndSettle();
      expect(find.text('2 von 3 erledigt'), findsOneWidget);
      await tester.tap(find.byKey(const Key('overview-tasks')));
      await tester.pumpAndSettle();
      expect(find.byType(TasksScreen), findsOneWidget);
    });

    testWidgets('„Rückgängig“ nach dem Zurückgehen aktualisiert die Karte',
        (tester) async {
      await home(tester);
      await tester.tap(find.byKey(const Key('overview-tasks')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_row1));
      await tester.pump();
      await tester.tap(find.byTooltip('Zurück'));
      await tester.pumpAndSettle();
      expect(find.text('2 von 3 erledigt'), findsOneWidget);
      await tester.tap(find.text('Rückgängig'));
      await tester.pumpAndSettle();
      expect(server.sentDone, [true, false]);
      expect(find.text('1 von 3 erledigt'), findsOneWidget);
    });

    testWidgets('„Rückgängig“ erreicht auch eine neu geöffnete Aufgabenseite',
        (tester) async {
      await home(tester);
      await tester.tap(find.byKey(const Key('overview-tasks')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_row1));
      await tester.pump();
      await tester.tap(find.byTooltip('Zurück'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('overview-tasks')));
      await tester.pumpAndSettle();
      expect(checked(tester, _row1), isTrue);
      await tester.tap(find.text('Rückgängig'));
      await tester.pumpAndSettle();
      expect(checked(tester, _row1), isFalse);
    });

    testWidgets('Aussetzer: Die Karte fragt von selbst wieder nach', (tester) async {
      server.intercept = (r) => r.url.path == '/api/v1/aufgaben/'
          ? TasksServer.error(503, 'gleich wieder da')
          : null;
      await home(tester);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('Gerade nicht abrufbar'), findsOneWidget);
      server.intercept = null;
      await tester.pump(const Duration(seconds: 61));
      await tester.pumpAndSettle();
      expect(find.text('1 von 3 erledigt'), findsOneWidget);
    });

    testWidgets('ohne task_board oder als Prüfer kein Eintrag', (tester) async {
      for (final change in [
        () => server.taskBoard = false,
        () => server
          ..taskBoard = true
          ..role = 'auditor',
      ]) {
        change();
        await tester.pumpWidget(const SizedBox());
        await home(tester);
        expect(find.byKey(const Key('overview-tasks')), findsNothing);
        expect(find.byKey(const Key('module-tile-tasks')), findsNothing);
        expect(server.reads, isEmpty);
      }
    });

    testWidgets('altes App-Token: Hinweis auf der Startseite', (tester) async {
      server.intercept = (r) => r.url.path == '/api/v1/aufgaben/'
          ? TasksServer.error(403, 'Scope read:tasks fehlt.')
          : null;
      await home(tester);
      expect(
        find.text('Bitte melde dich einmal neu an, um die Aufgaben zu sehen.'),
        findsOneWidget,
      );
    });

    testWidgets('Demo zeigt den Eintrag', (tester) async {
      size(tester, const Size(420, 2000));
      await tester.pumpWidget(localizedApp(
        home: HomeShell(
          api: DemoWachbuchApi(profile: demoProfileFor(DemoService.feuerwehr)),
          onLogout: () async {},
          onChangeServer: () async {},
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.textContaining('3 von '), findsOneWidget);
      expect(find.text('2 vom Vortag nicht erledigt'), findsOneWidget);
    });
  });
}
