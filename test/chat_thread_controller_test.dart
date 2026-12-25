import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/security/chat_biometrics.dart';
import 'package:wachbuch_mobile/security/secure_storage.dart';
import 'package:wachbuch_mobile/state/chat_history_store.dart';
import 'package:wachbuch_mobile/state/chat_outbox.dart';
import 'package:wachbuch_mobile/state/chat_room.dart';
import 'package:wachbuch_mobile/state/chat_thread_controller.dart';
import 'package:wachbuch_mobile/state/crypto_session.dart';

import 'chat_plus_server.dart';

class _FakeBiometrics extends ChatBiometrics {
  Map<String, dynamic>? stored;
  ChatBiometricProblem? problem;
  void Function()? duringPrompt;

  @override
  Future<bool> enabled() async => stored != null;

  @override
  Future<void> save(Map<String, dynamic> privateJwk, ChatBiometricPrompt prompt) async {
    duringPrompt?.call();
    stored = privateJwk;
  }

  @override
  Future<Map<String, dynamic>> read(ChatBiometricPrompt prompt) async =>
      problem == null ? stored! : throw ChatBiometricException(problem!);

  @override
  Future<void> clear() async => stored = null;
}

const _prompt = ChatBiometricPrompt(title: 't', cancel: 'c');
const _station = ChatRoom.station();
const _private = ChatRoom.private(4, otherId: 2);
const _group = ChatRoom.group(3);

/// Lässt angestoßene Abläufe zu Ende laufen: Ohne Netz versucht der Client es
/// erst einige Male, bevor er aufgibt.
Future<void> _settle([ChatThreadController? chat]) async {
  await Future<void>.delayed(const Duration(milliseconds: 100));
  while (chat?.pending.any((p) => p.message.state == PendingState.sending) ?? false) {
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ChatPlusServer server;
  late WachbuchApi api;
  late CryptoSession session;
  final open = <ChatThreadController>[];

  setUp(() async {
    ChatHistoryStore.root = Directory.systemTemp.createTempSync('verlauf-test');
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    server = ChatPlusServer();
    api = server.api();
    // Wie in der App: Die Startseite fragt das Konto zuerst.
    await api.me();
    session = CryptoSession()..unlockWith(ownPrivateJwk);
  });

  tearDown(() {
    // Beendet auch wartende Wiederholungen der Warteschlange.
    api.endSession();
    for (final controller in open) {
      controller.dispose();
    }
    open.clear();
    if (ChatHistoryStore.root.existsSync()) {
      ChatHistoryStore.root.deleteSync(recursive: true);
    }
  });

  ChatThreadController controller([
    ChatRoom room = _station,
    ChatBiometrics biometrics = const ChatBiometrics(),
  ]) {
    final chat = ChatThreadController(
      api: api,
      session: session,
      room: room,
      biometrics: biometrics,
    );
    open.add(chat);
    return chat;
  }

  /// Neuer Start der App mit derselben Anmeldung und demselben Gerät.
  void restartApp() {
    api = server.api();
    session = CryptoSession()..unlockWith(ownPrivateJwk);
  }

  List<String?> texts(ChatThreadController chat) =>
      [for (final message in chat.messages) message.content?.text];

  List<PendingState> states(ChatThreadController chat) =>
      [for (final pending in chat.pending) pending.message.state];

  String storedFiles() => [
        for (final file in ChatHistoryStore.root.listSync(recursive: true))
          if (file is File) file.readAsStringSync(),
      ].join();

  group('Laden', () {
    for (final (name, room, path) in [
      ('Wachenchat', _station, 'chat/'),
      ('Einzelchat', _private, 'chat/private/4/'),
      ('Gruppe', _group, 'chat/groups/3/'),
    ]) {
      test('$name: öffnen, senden und nur bei neuem Stand neu laden', () async {
        server.receive('Hallo');
        final chat = controller(room);
        await chat.open();
        expect(chat.phase, ChatPhase.ready);
        expect(texts(chat), ['Hallo']);

        final loads = server.count('GET $path');
        await chat.poll();
        await chat.poll();
        expect(server.count('GET $path'), loads);

        server.receive('Neu');
        await chat.poll();
        expect(texts(chat), ['Hallo', 'Neu']);
        expect(server.count('GET $path'), loads + 1);

        expect(await chat.send('Antwort', replyTo: 1), isTrue);
        await _settle();
        expect(texts(chat), ['Hallo', 'Neu', 'Antwort']);
        expect(chat.pending, isEmpty);
        expect(server.sent.single['client_id'], hasLength(36));
        expect(server.sent.single['reply_to'], 1);
        expect((server.sent.single['key_wraps'] as Map).keys, ['1', '2']);
      });
    }

    test('Server 0.29: kein Aufruf der neuen Adressen, Verlauf bei jedem Takt',
        () async {
      server.chatPlus = false;
      await api.me();
      final chat = controller();
      await chat.open();
      await chat.poll();
      expect(server.count('GET chat/'), 2);
      expect(await chat.send('Hallo'), isTrue);
      expect(server.sent.single.keys, isNot(contains('client_id')));
      expect(texts(chat), ['Hallo']);

      server.online = false;
      expect(await chat.send('Entwurf'), isFalse);
      expect(chat.issue!.problem, ChatProblem.server);
      expect(chat.pending, isEmpty);
      expect(
        server.requests.where((r) => r.contains(RegExp('state|read|overview'))),
        isEmpty,
      );
    });

    test('ältere Nachrichten; Gelöschtes verschwindet auch dort', () async {
      for (var i = 1; i <= 100; i++) {
        server.receive('$i');
      }
      final chat = controller();
      await chat.open();
      expect(chat.messages, hasLength(80));
      expect(chat.hasMore, isTrue);
      await chat.loadOlder();
      expect(chat.messages, hasLength(100));
      expect(chat.hasMore, isFalse);

      server.messages.removeWhere((m) => m['id'] == 5 || m['id'] == 1);
      server.receive('101');
      await chat.poll();
      expect(texts(chat), [
        for (var i = 2; i <= 101; i++)
          if (i != 5) '$i',
      ]);
    });

    test('Neues lädt ältere Abschnitte nur selten mit', () async {
      addTearDown(() => ChatThreadController.olderCheckInterval =
          const Duration(minutes: 1));
      for (var i = 1; i <= 300; i++) {
        server.receive('$i');
      }
      final chat = controller();
      await chat.open();
      expect(await chat.loadMessage(1), isTrue);
      expect(chat.messages, hasLength(300));

      server.receive('301');
      await chat.poll();
      final loads = server.count('GET chat/');
      server.receive('302');
      await chat.poll();
      expect(server.count('GET chat/'), loads + 1);
      expect(texts(chat), [for (var i = 1; i <= 302; i++) '$i']);
      expect(chat.hasMore, isFalse);

      // Löschung zusammen mit Neuem: spätestens beim nächsten Abgleich weg.
      server.messages.removeWhere((m) => m['id'] == 5);
      server.receive('303');
      await chat.poll();
      expect(chat.messages, hasLength(303));
      await chat.poll();
      expect(server.count('GET chat/'), loads + 2);
      ChatThreadController.olderCheckInterval = Duration.zero;
      await chat.poll();
      expect(texts(chat), isNot(contains('5')));
      expect(chat.messages, hasLength(302));
      final after = server.count('GET chat/');
      await chat.poll();
      expect(server.count('GET chat/'), after);
    });

    test('scheitert ein älterer Abschnitt, erscheint das Neueste trotzdem', () async {
      for (var i = 1; i <= 200; i++) {
        server.receive('$i');
      }
      final chat = controller();
      await chat.open();
      await chat.loadMessage(1);
      server
        ..failOlder = 429
        ..receive('201');
      await chat.poll();
      expect(texts(chat), [for (var i = 1; i <= 201; i++) '$i']);

      // Mehr als ein Abschnitt neu und keine Verbindung dorthin: lieber kürzer
      // als mit Lücke.
      for (var i = 202; i <= 300; i++) {
        server.receive('$i');
      }
      await chat.poll();
      expect(texts(chat), [for (var i = 221; i <= 300; i++) '$i']);
      expect(chat.hasMore, isTrue);
      server.failOlder = null;
      await chat.loadOlder();
      expect(texts(chat).first, '141');
    });

    test('Lesestand: Überlast ist keine Ablehnung', () async {
      server
        ..fail['POST chat/read/'] = 429
        ..receive('eins');
      final chat = controller();
      await chat.open();
      await _settle();
      expect(server.read, isEmpty);
      server.fail.clear();
      await chat.poll();
      await _settle();
      expect(server.read, [1]);
    });

    test('Lesestand: neueste angezeigte Nachricht, je Nachricht einmal', () async {
      server.receive('eins');
      final chat = controller();
      await chat.open();
      await _settle();
      await chat.poll();
      server.receive('zwei');
      await chat.poll();
      await _settle();
      expect(server.read, [1, 2]);
    });

    test('Löschen, Melden und Sperren', () async {
      server.receive('Hallo');
      final chat = controller(_private);
      await chat.open();
      expect(await chat.reportMessage(1, reason: 'spam', text: 'Hallo'), isTrue);
      expect(await chat.setBlocked(blocked: true), isTrue);
      expect(server.posted['chat/block/'], {'user_id': 2, 'blocked': true});
      expect(await chat.deleteMessage(1), isTrue);
      expect(chat.messages, isEmpty);
    });
  });

  group('Gespeicherter Verlauf', () {
    test('nur Umschläge; nach dem Neustart sofort da', () async {
      server.receive('Vertraulich');
      server.messages.add({
        'id': 99,
        'author_id': 2,
        'is_encrypted': false,
        'legacy_body': 'Altbestand',
      });
      await controller().open();
      expect(storedFiles(), contains('ciphertext'));
      expect(storedFiles(), isNot(contains('Vertraulich')));
      expect(storedFiles(), isNot(contains('Altbestand')));

      restartApp();
      await api.me();
      server.online = false;
      final chat = controller();
      final opening = chat.open();
      expect(chat.phase, ChatPhase.ready);
      expect(texts(chat), ['Vertraulich']);
      await opening;
      expect(chat.loadError, isNotNull);
      expect(texts(chat), ['Vertraulich']);
    });

    test('ohne bestätigte Sitzung und nach dem Abmelden nichts', () async {
      server.receive('Vertraulich');
      await controller().open();
      restartApp();
      expect(chatStorageNamespace(api), isNull);
      await api.me();
      expect(chatStorageNamespace(api), isNotNull);
      api.endSession();
      expect(chatStorageNamespace(api), isNull);
      ChatHistoryStore.clearAll();
      expect(ChatHistoryStore.root.existsSync(), isFalse);
    });

    for (final status in [403, 404]) {
      test('$status: Verlauf verschwindet, auch vom Gerät', () async {
        server.receive('Nur für Mitglieder');
        final chat = controller(_group);
        await chat.open();
        expect(storedFiles(), isNotEmpty);
        server.fail['GET chat/state/'] = status;
        try {
          await chat.poll();
          fail('Zugriff müsste scheitern');
        } on ApiException catch (error) {
          chat.pollDenied(error);
        }
        expect(chat.messages, isEmpty);
        expect(storedFiles(), isEmpty);
        // Wieder aufgenommen: Der nächste Takt holt alles zurück.
        server.fail.clear();
        await chat.poll();
        expect(texts(chat), ['Nur für Mitglieder']);

        server.fail['GET chat/groups/3/'] = status;
        await chat.refresh();
        expect(chat.phase, ChatPhase.error);
        expect(chat.messages, isEmpty);
        expect(storedFiles(), isEmpty);
      });
    }

    test('andere Wache: nur Fremdes wird gelöscht', () async {
      api.onIdentityChanged =
          () => ChatHistoryStore.keepOnly(chatStorageNamespace(api));
      server.receive('Wache 7');
      await controller().open();
      await api.me();
      expect(storedFiles(), isNotEmpty);
      server.station = 8;
      await api.me();
      expect(storedFiles(), isEmpty);
    });

    test('Sperren verwirft alles Entschlüsselte', () async {
      server.receive('Hallo');
      final chat = controller();
      await chat.open();
      session.lock();
      expect(chat.phase, ChatPhase.locked);
      expect(chat.messages, isEmpty);
      expect(chat.members, isEmpty);
    });
  });

  group('Warteschlange', () {
    test('ohne Netz verschlüsselt ablegen, später genau einmal senden', () async {
      final chat = controller();
      await chat.open();
      server.online = false;
      expect(await chat.send('Geheimer Text'), isTrue);
      await _settle(chat);
      expect(states(chat), [PendingState.waiting]);
      expect(chat.pending.single.content!.text, 'Geheimer Text');
      final stored = await createWachbuchSecureStorage().readAll();
      final raw = stored.entries.singleWhere((e) => e.key.contains('outbox')).value;
      expect(raw, isNot(contains('Geheimer Text')));
      expect((jsonDecode(raw) as List).single, isNot(contains('key_wraps')));

      // Auch nach einem Neustart noch da.
      restartApp();
      server.online = true;
      final again = controller();
      await again.open();
      await _settle(again);
      await again.poll();
      expect(texts(again), ['Geheimer Text']);
      expect(again.pending, isEmpty);
      expect(server.sent, hasLength(1));
      expect(
        (await createWachbuchSecureStorage().readAll()).keys,
        isNot(contains(contains('outbox'))),
      );
    });

    test('verlorene Antwort: Wiederholen ergibt kein Doppel', () async {
      final chat = controller();
      await chat.open();
      server.loseAnswer = true;
      await chat.send('Einmal');
      await _settle(chat);
      expect(states(chat), [PendingState.waiting]);
      await chat.retryPending(chat.pending.single.message);
      expect(server.sent, hasLength(2));
      expect(server.sent.first['client_id'], server.sent.last['client_id']);
      expect(texts(chat), ['Einmal']);
      expect(chat.pending, isEmpty);
    });

    test('verlorene Antwort: Der Verlauf ersetzt die wartende', () async {
      final chat = controller();
      await chat.open();
      server.loseAnswer = true;
      await chat.send('Einmal');
      await _settle(chat);
      expect(states(chat), [PendingState.waiting]);
      await chat.poll();
      expect(texts(chat), ['Einmal']);
      expect(chat.pending, isEmpty);
      await _settle(chat);
      expect(server.sent, hasLength(1));
      expect(
        (await createWachbuchSecureStorage().readAll()).keys,
        isNot(contains(contains('outbox'))),
      );
    });

    test('Wachenwechsel mit wartender Nachricht: nichts geht an die neue', () async {
      final chat = controller();
      await chat.open();
      server.online = false;
      await chat.send('Nur für Wache 7');
      await _settle(chat);
      server
        ..station = 8
        ..keys.remove(2)
        ..keys[3] = maraJwk
        ..online = true;
      await chat.poll();
      await _settle(chat);
      expect(server.sent, isEmpty);
      await chat.outbox.flush();
      expect(server.sent, isEmpty);
      expect(chat.pending, isEmpty);
    });

    test('Bezug inzwischen gelöscht: „Erneut senden“ geht ohne ihn', () async {
      final target = server.receive('Frage');
      final chat = controller();
      await chat.open();
      server.online = false;
      await chat.send('Antwort', replyTo: target);
      await _settle(chat);
      server
        ..messages.clear()
        ..online = true;
      await chat.poll();
      await _settle(chat);
      expect(states(chat), [PendingState.failed]);
      expect(chat.pending.single.message.replyRefused, isTrue);

      restartApp();
      await api.me();
      final again = controller();
      await again.open();
      await _settle(again);
      expect(again.pending.single.message.replyRefused, isTrue);
      await again.retryPending(again.pending.single.message);
      expect(texts(again), ['Antwort']);
      expect(server.sent.single, isNot(contains('reply_to')));
    });

    for (final (name, change) in [
      ('neue Person', () => server.keys[3] = maraJwk),
      ('geänderter Schlüssel', () => server.keys[2] = maraJwk),
      ('fremder eigener Schlüssel', () => server.keys[1] = maraJwk),
    ]) {
      test('$name: Wartendes wird nie von selbst gesendet', () async {
        final chat = controller();
        await chat.open();
        server.online = false;
        await chat.send('Nur für Alex');
        await _settle(chat);
        change();
        server.online = true;
        await chat.poll();
        await _settle(chat);
        expect(states(chat), [PendingState.needsCheck]);
        expect(server.sent, isEmpty);
        // Auch „Erneut senden“ umgeht die Prüfung nicht.
        await chat.retryPending(chat.pending.single.message);
        expect(states(chat), [PendingState.needsCheck]);
        expect(server.sent, isEmpty);
        // Neues wird gar nicht erst angenommen.
        expect(await chat.send('Noch etwas'), isFalse);
        expect(chat.issue!.problem, ChatProblem.checkFirst);
        expect(chat.pending, hasLength(1));
      });
    }

    test('nach der Entscheidung sendet erst „Erneut senden“', () async {
      final chat = controller();
      await chat.open();
      server.online = false;
      await chat.send('Nur für Alex');
      await _settle(chat);
      server.keys[3] = maraJwk;
      server.online = true;
      await chat.poll();
      await _settle(chat);
      await chat.checker.welcome(chat.members);
      await chat.refresh();
      await _settle(chat);
      expect(server.sent, isEmpty);
      await chat.retryPending(chat.pending.single.message);
      expect((server.sent.single['key_wraps'] as Map).keys, ['1', '2', '3']);
    });

    test('unbekannte Empfänger: ohne Netz wird nichts angenommen', () async {
      server.online = false;
      final chat = controller();
      await chat.open();
      expect(chat.phase, ChatPhase.error);
      expect(await chat.send('Hallo'), isFalse);
      expect(chat.pending, isEmpty);
    });

    test('Ablehnung hält an und lässt sich verwerfen', () async {
      final chat = controller(_private);
      await chat.open();
      server.refuseSend = 403;
      await chat.send('Hallo');
      await _settle(chat);
      expect(states(chat), [PendingState.failed]);
      expect(chat.pending.single.message.error, 'Abgelehnt.');
      await chat.discardPending(chat.pending.single.message);
      expect(chat.pending, isEmpty);
      expect(server.sent, isEmpty);
    });

    test('Verworfenes geht nicht mehr raus, auch wenn schon gesendet wird', () async {
      final chat = controller();
      await chat.open();
      server.online = false;
      await chat.send('eins');
      await chat.send('zwei');
      await _settle(chat);
      expect(states(chat), [PendingState.waiting, PendingState.waiting]);
      server.online = true;
      final second = chat.pending.last.message;
      var discarded = false;
      chat.addListener(() {
        if (discarded || states(chat).first != PendingState.sending) return;
        discarded = true;
        chat.discardPending(second);
      });
      await chat.outbox.flush();
      expect(discarded, isTrue);
      expect(server.sent, hasLength(1));
    });

    test('Überlast wartet, Reihenfolge bleibt', () async {
      final chat = controller();
      await chat.open();
      server.refuseSend = 503;
      await chat.send('eins');
      await _settle(chat);
      await chat.send('zwei');
      await _settle(chat);
      expect(texts(chat), ['eins', 'zwei']);
    });

    test('Abmelden löscht Wartendes und sendet nichts mehr', () async {
      final chat = controller();
      await chat.open();
      server.online = false;
      await chat.send('Hallo');
      await _settle(chat);
      session.lock();
      api.endSession();
      await ChatOutbox.clearAll();
      server.online = true;
      await ChatOutbox.of(api, session).flush();
      expect(server.sent, isEmpty);
      expect(await createWachbuchSecureStorage().readAll(), isEmpty);
    });
  });

  group('Biometrie', () {
    late _FakeBiometrics biometrics;
    setUp(() => biometrics = _FakeBiometrics());

    test('einschalten, sperren, entsperren', () async {
      server.receive('Hallo');
      final chat = controller(_station, biometrics);
      await chat.open();
      expect(await chat.enableBiometrics(_prompt), isTrue);
      session.lock();
      await chat.open();
      expect(chat.phase, ChatPhase.locked);
      expect(chat.biometricsEnabled, isTrue);
      expect(await chat.unlockWithBiometrics(_prompt), isTrue);
      expect(texts(chat), ['Hallo']);
    });

    test('Hinweis auf schwache Passphrase bleibt bis zum Wechsel', () async {
      session.weakPassphrase = true;
      final chat = controller(_station, biometrics);
      await chat.open();
      expect(await chat.enableBiometrics(_prompt), isTrue);
      session.lock();
      await chat.open();
      expect(await chat.unlockWithBiometrics(_prompt), isTrue);
      expect(session.weakPassphrase, isTrue);
      expect(session.privateJwk, ownPrivateJwk);

      // Neue Passphrase, auch anderswo gesetzt: neues Salz.
      server.kdfSalt = 'AAAAAAAAAAAAAAAAAAAAAA';
      session.lock();
      final later = controller(_station, biometrics);
      await later.open();
      expect(await later.unlockWithBiometrics(_prompt), isTrue);
      expect(session.weakPassphrase, isFalse);
    });

    test('anderer Schlüssel auf dem Server: verwerfen, Passphrase nötig', () async {
      session.lock();
      biometrics.stored = {...alexJwk, 'd': '${'A' * 42}E'}; // d = 1
      final chat = controller(_station, biometrics);
      await chat.open();
      expect(await chat.unlockWithBiometrics(_prompt), isFalse);
      expect(session.isUnlocked, isFalse);
      expect(biometrics.stored, isNull);
      expect(chat.issue!.problem, ChatProblem.biometricsInvalid);
      expect(chat.biometricsEnabled, isFalse);
    });

    test('Abbruch bleibt still', () async {
      session.lock();
      biometrics
        ..stored = ownPrivateJwk
        ..problem = ChatBiometricProblem.cancelled;
      final chat = controller(_station, biometrics);
      await chat.open();
      expect(await chat.unlockWithBiometrics(_prompt), isFalse);
      expect(chat.issue, isNull);
      expect(chat.biometricsEnabled, isTrue);
    });

    test('während der Abfrage abgemeldet: nichts bleibt liegen', () async {
      final chat = controller(_station, biometrics);
      await chat.open();
      biometrics.duringPrompt = session.lock;
      expect(await chat.enableBiometrics(_prompt), isFalse);
      expect(biometrics.stored, isNull);
    });
  });
}
