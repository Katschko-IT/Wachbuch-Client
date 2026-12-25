import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wachbuch_mobile/screens/chat_list_screen.dart';
import 'package:wachbuch_mobile/screens/chat_message_actions.dart';
import 'package:wachbuch_mobile/screens/chat_screen.dart';
import 'package:wachbuch_mobile/screens/groups_screen.dart';
import 'package:wachbuch_mobile/screens/home_shell.dart';
import 'package:wachbuch_mobile/screens/private_chats_screen.dart';
import 'package:wachbuch_mobile/security/chat_biometrics.dart';
import 'package:wachbuch_mobile/state/chat_history_store.dart';
import 'package:wachbuch_mobile/state/crypto_session.dart';
import 'package:wachbuch_mobile/theme/app_theme.dart';
import 'package:wachbuch_mobile/ui/chat_background.dart';
import 'package:wachbuch_mobile/ui/chat_message_list.dart';

import 'chat_plus_server.dart';
import 'test_localization.dart';

void main() {
  late ChatPlusServer server;

  setUp(() {
    ChatHistoryStore.root = Directory.systemTemp.createTempSync('chat-ui-test');
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    server = ChatPlusServer();
  });
  tearDown(() {
    ChatHistoryStore.clearAll();
    ChatBackgroundChoice.available = chatBackgrounds;
    ChatBackgroundChoice.selected.value = null;
    CryptoSession.instance.lock();
  });

  Map<String, dynamic> entry(String scope, String title, {int unread = 0, bool blocked = false}) => {
        'scope': scope,
        'title': title,
        'unread': unread,
        'blocked': blocked,
        'last_message': server.messages.lastOrNull,
      };

  Future<void> pump(
    WidgetTester tester,
    Widget Function(CryptoSession session) screen, {
    bool unlocked = true,
    Size size = const Size(400, 800),
    double textScale = 1,
    ThemeData? theme,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final session = CryptoSession();
    if (unlocked) session.unlockWith(ownPrivateJwk);
    await tester.pumpWidget(localizedApp(
      theme: theme,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: screen(session),
    ));
    await tester.pumpAndSettle();
  }

  Future<void> openStation(WidgetTester tester) async {
    final api = server.api();
    await api.me();
    await pump(tester, (session) => ChatScreen(api: api, session: session));
  }

  Future<void> openPrivate(WidgetTester tester, {bool blocked = false}) async {
    final api = server.api();
    await api.me();
    await pump(
      tester,
      (session) => PrivateThreadScreen(
        api: api,
        conversationId: 8,
        otherId: 2,
        title: 'Alex',
        blocked: blocked,
        session: session,
      ),
    );
  }

  Future<void> openList(
    WidgetTester tester, {
    bool unlocked = true,
    String? scope,
    Key? key,
  }) async {
    final api = server.api();
    await api.me();
    await pump(
      tester,
      (session) => ChatListScreen(key: key, api: api, session: session, openScope: scope),
      unlocked: unlocked,
    );
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  group('Chatliste', () {
    testWidgets('alle Unterhaltungen mit Ungelesen-Zahl und letzter Nachricht',
        (tester) async {
      server.receive('Kaffee ist fertig');
      server.overview.addAll([
        entry('station', '', unread: 99),
        entry('group:3', 'Tour', unread: 2),
        entry('private:8', 'Alex', blocked: true),
      ]);
      await openList(tester);
      expect(find.text('Wachenchat'), findsOneWidget);
      expect(find.text('99+'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.textContaining('Alex: Kaffee ist fertig'), findsNWidgets(2));
      expect(find.textContaining('Blockiert'), findsOneWidget);

      await tester.tap(find.text('Tour'));
      await tester.pumpAndSettle();
      expect(find.byType(GroupThreadScreen), findsOneWidget);

      // Zurück in der Liste ist die Zahl neu geladen.
      server.overview[1] = entry('group:3', 'Tour');
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('2'), findsNothing);
    });

    testWidgets('gesperrt zeigt keinen Wortlaut', (tester) async {
      server.receive('Geheim');
      server.overview.add(entry('station', ''));
      await openList(tester, unlocked: false);
      expect(find.textContaining('Geheim'), findsNothing);
      expect(find.textContaining('Gesperrt.'), findsOneWidget);
    });

    testWidgets('blockierter Einzelchat öffnet ohne Eingabefeld', (tester) async {
      server.overview.add(entry('private:8', 'Alex', blocked: true));
      await openList(tester);
      await tester.tap(find.text('Alex'));
      await tester.pumpAndSettle();
      expect(find.byType(PrivateThreadScreen), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Freigeben'), findsOneWidget);
    });

    testWidgets('neuer Chat und neue Gruppe über einen Knopf', (tester) async {
      await openList(tester);
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(find.text('Gruppe erstellen'), findsOneWidget);
      await tester.tap(find.text('P2'));
      await tester.pumpAndSettle();
      expect(find.byType(PrivateThreadScreen), findsOneWidget);
    });

    testWidgets('unbekannte Unterhaltung aus einer Meldung', (tester) async {
      server.overview.add(entry('station', ''));
      await openList(tester, scope: 'group:99');
      expect(find.text('Diese Unterhaltung gibt es nicht mehr.'), findsOneWidget);
    });

    testWidgets('Meldung bei schlechtem Netz: öffnet, sobald die Liste lädt',
        (tester) async {
      server.overview.add(entry('station', ''));
      await openList(tester);
      server
        ..overview.add(entry('private:8', 'Alex'))
        ..fail['GET chat/overview/'] = 503;
      // Dieselbe Anmeldung: Die alte Liste steht sofort da.
      await openList(tester, scope: 'private:8', key: UniqueKey());
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      expect(find.text('Wachenchat'), findsOneWidget);
      expect(find.text('Diese Unterhaltung gibt es nicht mehr.'), findsNothing);
      expect(find.text('Fehler 503'), findsOneWidget);
      server.fail.clear();
      await tester.pump(const Duration(seconds: 15));
      await tester.pumpAndSettle();
      expect(find.byType(PrivateThreadScreen), findsOneWidget);

      // Nur einmal: Zurück heißt zurück.
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(PrivateThreadScreen), findsNothing);
    });
  });

  testWidgets('Push öffnet mit Server 0.30 die Unterhaltung über der Liste',
      (tester) async {
    server.overview.addAll([
      entry('station', ''),
      entry('group:3', 'Tour'),
      entry('private:8', 'Alex'),
    ]);
    CryptoSession.instance.unlockWith(ownPrivateJwk);
    final url = ValueNotifier<String?>(null);
    addTearDown(url.dispose);
    final api = server.api();
    await pump(
      tester,
      (_) => HomeShell(api: api, notificationUrl: url, onLogout: () async {}, onChangeServer: () async {}),
    );
    for (final (path, screen) in [
      ('/chat/privat/8/', PrivateThreadScreen),
      ('/chat/gruppe/3/', GroupThreadScreen),
      ('/chat/', ChatScreen),
    ]) {
      url.value = path;
      await tester.pumpAndSettle();
      expect(find.byType(screen), findsOneWidget, reason: path);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(ChatListScreen), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(ChatListScreen), findsNothing);
    }
  });

  group('Verlauf', () {
    testWidgets('eigene Nachricht steht sofort da, erst Uhr, dann Haken',
        (tester) async {
      await openStation(tester);
      final answer = Completer<void>();
      server.holdSend = answer.future;
      await tester.enterText(find.byType(TextField), 'Bin da');
      await tester.tap(find.byIcon(Icons.send));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Bin da'), findsOneWidget);
      expect(find.byIcon(Icons.schedule), findsOneWidget);
      expect(find.text('Wartet auf Verbindung'), findsNothing);
      answer.complete();
      await tester.pumpAndSettle();
      expect(find.text('Bin da'), findsOneWidget);
      expect(find.byIcon(Icons.schedule), findsNothing);
      expect(find.byIcon(Icons.check), findsOneWidget);
    });

    testWidgets('ohne Verbindung wartet sie sichtbar', (tester) async {
      await openStation(tester);
      server.online = false;
      await tester.enterText(find.byType(TextField), 'Später');
      await tester.tap(find.byIcon(Icons.send));
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      expect(find.text('Wartet auf Verbindung'), findsOneWidget);
      expect(find.text('Verwerfen'), findsOneWidget);

      // Zurück am Netz geht sie ohne Zutun ab.
      server.online = true;
      await tester.pump(const Duration(minutes: 5));
      await tester.pumpAndSettle();
      expect(find.text('Wartet auf Verbindung'), findsNothing);
      expect(server.sent, hasLength(1));
    });

    testWidgets('Uhrzeit und Tageslinien', (tester) async {
      final now = DateTime.now();
      for (final (text, date) in [
        ('alt', DateTime(2025, 3, 4, 9, 5)),
        ('gestern früh', DateTime(now.year, now.month, now.day - 1, 6, 7)),
        ('heute', DateTime(now.year, now.month, now.day, 0, 1)),
        ('auch heute', DateTime(now.year, now.month, now.day, 0, 2)),
      ]) {
        server.receive(text);
        server.messages.last['created_at'] = date.toUtc().toIso8601String();
      }
      await openStation(tester);
      expect(find.text('Dienstag, 4. März 2025'), findsOneWidget);
      expect(find.text('09:05'), findsOneWidget);
      expect(find.text('Gestern'), findsOneWidget);
      expect(find.text('Heute'), findsOneWidget);
    });

    testWidgets('ältere laden ohne Sprung, nur Nahes ist gebaut', (tester) async {
      for (var i = 0; i < 200; i++) {
        server.receive('Nachricht $i');
      }
      await openStation(tester);
      expect(find.text('Nachricht 199').hitTestable(), findsOneWidget);
      expect(find.text('Nachricht 125', skipOffstage: false), findsNothing);
      expect(server.count('GET chat/'), 1);

      double? place;
      for (var i = 0; i < 40 && server.count('GET chat/') < 2; i++) {
        await tester.drag(find.byType(ChatMessageList), const Offset(0, 300));
        await tester.pump();
        final row = find.text('Nachricht 135', skipOffstage: false);
        if (row.evaluate().isNotEmpty) place = tester.getTopLeft(row).dy;
      }
      expect(server.count('GET chat/'), 2);
      expect(place, isNotNull);
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('Nachricht 135', skipOffstage: false)).dy,
        place,
      );

      await tester.tap(find.byTooltip('Zu den neuesten Nachrichten'));
      await tester.pumpAndSettle();
      expect(find.text('Nachricht 199').hitTestable(), findsOneWidget);
    });

    group('zurückgeblättert bleibt die Stelle', () {
      Future<double> scrollBack(WidgetTester tester) async {
        for (var i = 0; i < 20; i++) {
          if (find.text('Nachricht 15').hitTestable().evaluate().isNotEmpty) break;
          await tester.drag(find.byType(ChatMessageList), const Offset(0, 100));
          await tester.pumpAndSettle();
        }
        expect(find.text('Nachricht 15').hitTestable(), findsOneWidget);
        return tester.getTopLeft(find.text('Nachricht 15')).dy;
      }

      double place(WidgetTester tester) =>
          tester.getTopLeft(find.text('Nachricht 15')).dy;

      setUp(() {
        for (var i = 0; i < 40; i++) {
          server.receive('Nachricht $i');
        }
      });

      testWidgets('wartende Nachricht wird zugestellt', (tester) async {
        await openStation(tester);
        server.online = false;
        await tester.enterText(find.byType(TextField), 'Später');
        await tester.tap(find.byIcon(Icons.send));
        await tester.pump(const Duration(seconds: 10));
        await tester.pumpAndSettle();
        expect(find.text('Später').hitTestable(), findsOneWidget);
        final before = await scrollBack(tester);
        server.online = true;
        await tester.pump(const Duration(minutes: 5));
        await tester.pumpAndSettle();
        expect(server.sent, hasLength(1));
        expect(place(tester), before);
        // Selbst senden springt weiter ans Ende.
        await tester.enterText(find.byType(TextField), 'Jetzt');
        await tester.tap(find.byIcon(Icons.send));
        await tester.pumpAndSettle();
        expect(find.text('Jetzt').hitTestable(), findsOneWidget);
      });

      testWidgets('eigene Nachricht von einem anderen Gerät', (tester) async {
        await openStation(tester);
        final before = await scrollBack(tester);
        server.receive('Aus dem Web');
        server.messages.last['is_own'] = true;
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();
        expect(find.text('Aus dem Web').hitTestable(), findsNothing);
        expect(place(tester), before);
      });

      for (final (name, id) in [('neueste', 40), ('mittlere', 35)]) {
        testWidgets('$name darunter wird gelöscht', (tester) async {
          await openStation(tester);
          final before = await scrollBack(tester);
          server.messages.removeWhere((m) => m['id'] == id);
          await tester.pump(const Duration(seconds: 3));
          await tester.pumpAndSettle();
          expect(place(tester), before);
          // Auch mit schon gesetztem Nullpunkt.
          server
            ..receive('Neu')
            ..messages.removeWhere((m) => m['id'] == 30);
          await tester.pump(const Duration(seconds: 3));
          await tester.pumpAndSettle();
          expect(place(tester), before);
          await tester.tap(find.byTooltip('Zu den neuesten Nachrichten'));
          await tester.pumpAndSettle();
          expect(find.text('Neu').hitTestable(), findsOneWidget);
        });
      }
    });

    testWidgets('Antwort auf Gelöschtes: kopieren oder ohne Zitat senden',
        (tester) async {
      final copied = <Object?>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text']);
          }
          return null;
        },
      );
      addTearDown(() => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null));
      server.receive('Frage');
      await openStation(tester);
      await tester.longPress(find.text('Frage'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Antworten');
      server.messages.clear();
      await tester.enterText(find.byType(TextField), 'Lange Antwort');
      await tester.tap(find.byIcon(Icons.send));
      await tester.pumpAndSettle();
      expect(find.text('Bezug fehlt.'), findsOneWidget);
      await tapText(tester, 'Text kopieren');
      expect(copied, ['Lange Antwort']);
      await tapText(tester, 'Ohne Zitat senden');
      expect(server.sent.single, isNot(contains('reply_to')));
      expect(find.text('Ohne Zitat senden'), findsNothing);
      expect(find.text('Lange Antwort'), findsOneWidget);
    });

    testWidgets('Zitat springt auch zu einer noch nicht geladenen Nachricht',
        (tester) async {
      final first = server.receive('Ganz am Anfang');
      for (var i = 0; i < 199; i++) {
        server.receive('Nachricht $i');
      }
      server.receive('Dazu noch', replyTo: first);
      await openStation(tester);
      await tester.tap(find.text('Ältere Nachricht. Tippe, um sie zu laden.'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Ganz am Anfang').hitTestable(), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 1));

      await tester.tap(find.byTooltip('Zu den neuesten Nachrichten'));
      await tester.pumpAndSettle();
      expect(find.text('Dazu noch').hitTestable(), findsOneWidget);
      // Jetzt steht der Wortlaut im Zitat.
      expect(find.text('Ganz am Anfang').hitTestable(), findsOneWidget);
    });

    testWidgets('Zitat einer gelöschten Nachricht', (tester) async {
      final gone = server.receive('Weg');
      server.receive('Dazu', replyTo: gone);
      server.messages.removeAt(0);
      await openStation(tester);
      expect(find.text('Nachricht nicht mehr vorhanden'), findsOneWidget);
    });
  });

  group('Aktionen', () {
    testWidgets('antworten, mit Abbrechen', (tester) async {
      final id = server.receive('Wer hat Dienst?');
      await openStation(tester);
      await tester.longPress(find.text('Wer hat Dienst?'));
      await tester.pumpAndSettle();
      expect(find.text('Löschen'), findsNothing);
      await tapText(tester, 'Antworten');
      expect(find.text('Antwort an Alex'), findsOneWidget);
      await tester.tap(find.byTooltip('Nicht antworten'));
      await tester.pumpAndSettle();
      expect(find.text('Antwort an Alex'), findsNothing);

      await tester.longPress(find.text('Wer hat Dienst?'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Antworten');
      await tester.enterText(find.byType(TextField), 'Ich');
      await tester.tap(find.byIcon(Icons.send));
      await tester.pumpAndSettle();
      expect(server.sent.single['reply_to'], id);
      expect(find.text('Antwort an Alex'), findsNothing);
      expect(find.text('Wer hat Dienst?'), findsNWidgets(2));
    });

    testWidgets('kopieren', (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null));
      server.receive('Nummer 0815');
      await openStation(tester);
      await tester.longPress(find.text('Nummer 0815'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Text kopieren');
      expect(copied, 'Nummer 0815');
      expect(find.text('Text kopiert'), findsOneWidget);
    });

    testWidgets('eigene löschen, erst nach Rückfrage', (tester) async {
      await openStation(tester);
      await tester.enterText(find.byType(TextField), 'Tippfehler');
      await tester.tap(find.byIcon(Icons.send));
      await tester.pumpAndSettle();
      await tester.longPress(find.text('Tippfehler'));
      await tester.pumpAndSettle();
      expect(find.text('Melden'), findsNothing);
      await tapText(tester, 'Löschen');
      await tapText(tester, 'Abbrechen');
      expect(server.posted, isNot(contains('chat/delete/')));

      await tester.longPress(find.text('Tippfehler'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Löschen');
      await tapText(tester, 'Löschen');
      expect(server.posted, contains('chat/delete/'));
      expect(find.text('Tippfehler'), findsNothing);
    });

    testWidgets('melden zeigt vorher, was übermittelt wird', (tester) async {
      final id = server.receive('Du Idiot');
      await openStation(tester);
      await tester.longPress(find.text('Du Idiot'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Melden');
      expect(find.textContaining('die Admins deiner Wache und wer den Server betreibt'), findsOneWidget);
      expect(find.text('Du Idiot'), findsNWidgets(2));
      // Ohne Grund geht nichts ab.
      await tapText(tester, 'Meldung absenden');
      expect(server.posted, isNot(contains('chat/report/')));
      await tapText(tester, 'Beleidigung oder Bedrohung');
      await tapText(tester, 'Meldung absenden');
      expect(
        server.posted['chat/report/'],
        containsPair('message_id', id),
      );
      expect(server.posted['chat/report/'], containsPair('reason', 'harassment'));
      expect(server.posted['chat/report/'], containsPair('text', 'Du Idiot'));
      expect(find.textContaining('Gemeldet.'), findsOneWidget);
    });

    testWidgets('Server 0.29: nur kopieren', (tester) async {
      server
        ..chatPlus = false
        ..receive('Hallo');
      await openStation(tester);
      await tester.longPress(find.text('Hallo'));
      await tester.pumpAndSettle();
      expect(find.text('Text kopieren'), findsOneWidget);
      expect(find.text('Antworten'), findsNothing);
      expect(find.text('Melden'), findsNothing);
    });
  });

  group('Chat-Einstellungen', () {
    testWidgets('blockieren und freigeben', (tester) async {
      await openPrivate(tester);
      await tester.tap(find.byTooltip('Chat-Einstellungen'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Alex blockieren');
      expect(find.text('Alex blockieren?'), findsOneWidget);
      await tapText(tester, 'Blockieren');
      expect(server.posted['chat/block/'], {'user_id': 2, 'blocked': true});
      expect(find.byType(TextField), findsNothing);

      await tapText(tester, 'Freigeben');
      expect(server.posted['chat/block/'], {'user_id': 2, 'blocked': false});
      expect(find.byType(TextField), findsOneWidget);
    });

    testWidgets('Schalter für Biometrie', (tester) async {
      var enabled = false;
      tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(ChatBiometrics.channel, (call) async {
        switch (call.method) {
          case 'available':
            return true;
          case 'enabled':
            return enabled;
          case 'save':
            enabled = true;
          case 'clear':
            enabled = false;
        }
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(ChatBiometrics.channel, null));
      await openStation(tester);
      await tester.tap(find.byTooltip('Chat-Einstellungen'));
      await tester.pumpAndSettle();
      expect(find.text('Wachenchat blockieren'), findsNothing);
      final toggle = find.byKey(const Key('chat-biometrics'));
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(enabled, isTrue);
      expect(tester.widget<SwitchListTile>(toggle).value, isTrue);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(enabled, isFalse);
    });

    testWidgets('ohne Biometrie ist der Schalter aus und erklärt', (tester) async {
      tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(ChatBiometrics.channel, (_) async => false);
      addTearDown(() => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(ChatBiometrics.channel, null));
      await openStation(tester);
      await tester.tap(find.byTooltip('Chat-Einstellungen'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<SwitchListTile>(find.byKey(const Key('chat-biometrics')))
            .onChanged,
        isNull,
      );
      expect(find.textContaining('keine sichere Biometrie'), findsOneWidget);
    });

    testWidgets('gewählter Hintergrund bleibt und passt zum Farbschema',
        (tester) async {
      ChatBackgroundChoice.available = [ChatBackground('probe', (_) => 'Probe')];
      await openStation(tester);
      await tester.tap(find.byTooltip('Chat-Einstellungen'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Probe');
      expect(ChatBackgroundChoice.selected.value?.name, 'probe');
      expect(find.byType(ChatBackgroundImage), findsWidgets);

      ChatBackgroundChoice.selected.value = null;
      await ChatBackgroundChoice.load();
      expect(ChatBackgroundChoice.selected.value?.asset(Brightness.dark),
          'assets/chat/probe-dunkel.webp');
      // Ein Bild, das es nicht mehr gibt, zählt wie „Ohne“.
      ChatBackgroundChoice.available = const [];
      await ChatBackgroundChoice.load();
      expect(ChatBackgroundChoice.selected.value, isNull);
    });
  });

  test('Meldetext: nimmt der Server immer an', () {
    expect(chatReportText('a\u0000b\uD800c😀'), 'a\uFFFDb\uFFFDc😀');
    expect(chatReportText('😀' * 2001).runes, hasLength(2000));
  });

  test('jedes Hintergrundbild liegt hell und dunkel bei', () {
    expect(chatBackgrounds, isNotEmpty);
    final pubspec = File('pubspec.yaml').readAsStringSync();
    for (final background in chatBackgrounds) {
      expect(pubspec, contains('- assets/chat/'));
      for (final brightness in Brightness.values) {
        final path = background.asset(brightness);
        expect(File(path).existsSync(), isTrue, reason: path);
      }
    }
  });

  for (final (name, size, scale) in [
    ('schmal', const Size(320, 568), 1.0),
    ('schmal, große Schrift', const Size(320, 568), 2.0),
    ('breit', const Size(1200, 800), 1.0),
    ('breit, große Schrift', const Size(1200, 800), 2.0),
  ]) {
    for (final dark in [false, true]) {
      testWidgets('passt: $name, ${dark ? 'dunkel' : 'hell'}', (tester) async {
        final theme = buildWachbuchTheme(dark ? Brightness.dark : Brightness.light);
        final first = server.receive('Kannst du morgen den Frühdienst übernehmen?');
        server.receive('Ja, mache ich gern. ${'Langer Text. ' * 20}', replyTo: first);
        server.overview.addAll([
          entry('station', '', unread: 12),
          entry('private:8', 'Alexandra Mustermann-Beispielhausen', unread: 99, blocked: true),
        ]);
        final api = server.api();
        await api.me();
        await pump(
          tester,
          (session) => ChatListScreen(api: api, session: session),
          size: size,
          textScale: scale,
          theme: theme,
        );
        expect(tester.takeException(), isNull);

        await pump(
          tester,
          (session) => PrivateThreadScreen(
            key: UniqueKey(),
            api: api,
            conversationId: 8,
            otherId: 2,
            title: 'Alexandra Mustermann-Beispielhausen',
            session: session,
          ),
          size: size,
          textScale: scale,
          theme: theme,
        );
        expect(tester.takeException(), isNull);
        final bubble = find.textContaining('Langer Text.');
        expect(tester.getSize(bubble).width, lessThanOrEqualTo(480));

        server.refuseSend = 403;
        await tester.enterText(find.byType(TextField), 'Wird abgelehnt');
        await tester.tap(find.byIcon(Icons.send));
        await tester.pumpAndSettle();
        expect(find.text('Erneut senden'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.byTooltip('Chat-Einstellungen'));
        await tester.pumpAndSettle();
        expect(find.text('Hintergrund'), findsOneWidget);
        expect(tester.takeException(), isNull);
        Navigator.of(tester.element(find.text('Hintergrund'))).pop();
        await tester.pumpAndSettle();

        await tester.longPressAt(tester.getCenter(find.byType(ChatMessageList)));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        if (find.text('Melden').evaluate().isNotEmpty) {
          await tapText(tester, 'Melden');
          expect(find.text('Nachricht melden'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      });
    }
  }
}
