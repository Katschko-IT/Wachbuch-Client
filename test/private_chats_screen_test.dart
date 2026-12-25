import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/crypto/e2ee.dart';
import 'package:wachbuch_mobile/models/chat.dart';
import 'package:wachbuch_mobile/screens/chat_screen.dart';
import 'package:wachbuch_mobile/screens/groups_screen.dart';
import 'package:wachbuch_mobile/screens/private_chats_screen.dart';
import 'package:wachbuch_mobile/state/crypto_session.dart';
import 'package:wachbuch_mobile/state/verified_keys_store.dart';
import 'package:wachbuch_mobile/ui/chat_message_list.dart';

import 'test_localization.dart';

const _server = 'https://wache.example.org';

/// Vom Server angenommen, aber keine gültige Koordinate.
final _brokenJwk = <String, dynamic>{
  'kty': 'EC',
  'crv': 'P-256',
  'x': '_' * 43,
  'y': '_' * 43,
};

// Zwei echte Schlüsselpaare; die Ableitung dauert, daher einmal für alle Tests.
late final E2eeIdentity _me;
late final E2eeIdentity _alex;
const _passphrase = 'geheime-passphrase-123';

/// Neue Schlüssel verlangen mehr als das bekannte Beispiel oben.
const _newPassphrase = 'gelber Bagger fährt nachts';

/// Server mit einer Unterhaltung zwischen Person 1 (ich) und Person 2 (Alex).
/// Speichert wie der echte Server nur verschlüsselte Umschläge.
class _FakeServer {
  final stored = <({int author, Map<String, dynamic> payload})>[];

  ChatFeedItem itemFor(int index, int viewer) {
    final row = stored[index];
    final wrap = (row.payload['key_wraps'] as Map)['$viewer'];
    return ChatFeedItem(
      id: index + 1,
      authorId: row.author,
      authorName: row.author == 1 ? 'Kim' : 'Alex',
      isOwn: row.author == viewer,
      isEncrypted: true,
      ciphertext: row.payload['ciphertext'] as String,
      nonce: row.payload['nonce'] as String,
      wrap: wrap == null ? null : Map<String, dynamic>.from(wrap as Map),
    );
  }
}

class _FakeApi extends WachbuchApi {
  _FakeApi({_FakeServer? server, this.viewer = 1})
      : server = server ?? _FakeServer(),
        super(baseUrl: _server, token: 'wb_test');

  final _FakeServer server;
  final int viewer;
  int loads = 0;
  int? started;
  int identityCalls = 0;
  bool configured = true;
  bool conversationsEmpty = false;
  Map<String, dynamic>? registeredPublicJwk;
  ApiException? loadError;
  ApiException? sendError;
  Completer<void>? hold;
  late List<ChatMemberKey> peerKeys = [
    _key(1, 'Kim', _me.publicJwk),
    _key(2, 'Alex', _alex.publicJwk),
  ];

  int get _other => viewer == 1 ? 2 : 1;

  @override
  Future<Map<String, dynamic>> me() async => {
        'user': {'id': viewer, 'username': 'ich'},
      };

  @override
  Future<Map<String, dynamic>> chatIdentity() async {
    identityCalls++;
    return configured
        ? {
            'configured': true,
            'wrapped_private_jwk': _me.wrappedPrivateJwk,
            'kdf_salt': _me.kdfSalt,
            'kdf_iterations': _me.kdfIterations,
          }
        : {'configured': false};
  }

  @override
  Future<void> registerChatIdentity({
    required Map<String, dynamic> publicJwk,
    required String wrappedPrivateJwk,
    required String kdfSalt,
    required int kdfIterations,
    required String kdf,
    bool replace = false,
    bool rewrap = false,
    String? expectedSalt,
    String? currentPassword,
  }) async {
    registeredPublicJwk = publicJwk;
    peerKeys = [_key(1, 'Kim', publicJwk), peerKeys[1]];
  }

  @override
  Future<PrivateHome> privateConversations() async {
    if (loadError case final error?) throw error;
    return PrivateHome(
      conversations: conversationsEmpty
          ? const []
          : [
              ChatConversation(
                id: 7,
                otherId: 2,
                otherName: 'Alex',
                updatedAt: DateTime(2026, 11, 9, 14, 5),
              ),
            ],
      colleagues: [
        _key(2, 'Alex', _alex.publicJwk),
        const ChatMemberKey(userId: 3, label: 'Robin', hasKeys: false),
        _key(4, 'Sascha', _brokenJwk),
      ],
    );
  }

  @override
  Future<int> startPrivateConversation(int peerId) async {
    started = peerId;
    return 7;
  }

  @override
  Future<PrivateThreadData> privateThread(int id, {int? before}) async {
    loads++;
    await hold?.future;
    if (loadError case final error?) throw error;
    return PrivateThreadData(
      otherId: _other,
      otherName: 'Alex',
      peerKeys: peerKeys,
      messages: [
        for (var i = 0; i < server.stored.length; i++) server.itemFor(i, viewer),
      ],
    );
  }

  @override
  Future<void> sendStationChat(Map<String, dynamic> payload) =>
      sendPrivateMessage(0, payload);

  @override
  Future<void> sendGroupMessage(int id, Map<String, dynamic> payload) =>
      sendPrivateMessage(id, payload);

  @override
  Future<void> sendPrivateMessage(int id, Map<String, dynamic> payload) async {
    if (sendError case final error?) throw error;
    server.stored.add((author: viewer, payload: payload));
  }

  // Wachenchat und Gruppe teilen sich hier den Zähler für die Aktualisierung.
  @override
  Future<List<ChatMemberKey>> chatMemberKeys() async => peerKeys;

  @override
  Future<ChatPage> stationChat({int? before}) async =>
      ChatPage(messages: (await privateThread(0)).messages);

  @override
  Future<GroupThreadData> groupThread(int id, {int? before}) async => GroupThreadData(
        id: id,
        name: 'Gruppe',
        isManager: false,
        members: peerKeys,
        messages: (await privateThread(0)).messages,
      );
}

ChatMemberKey _key(int id, String label, Map<String, dynamic> jwk) =>
    ChatMemberKey(userId: id, label: label, hasKeys: true, publicJwk: jwk);

CryptoSession _unlocked([E2eeIdentity? identity]) =>
    CryptoSession()..unlockWith((identity ?? _me).privateJwk);

/// Nachricht von Alex, lesbar für beide.
void _alexWrites(_FakeServer server, String text) => server.stored.add((
      author: 2,
      payload: E2ee.encryptForRecipients(text, [
        {'user_id': 1, 'public_jwk': _me.publicJwk},
        {'user_id': 2, 'public_jwk': _alex.publicJwk},
      ]),
    ));

Widget _thread(_FakeApi api, CryptoSession session) => localizedApp(
      home: PrivateThreadScreen(
        api: api,
        conversationId: 7,
        otherId: api._other,
        title: 'Alex',
        session: session,
      ),
    );

Future<void> _open(WidgetTester tester, _FakeApi api, [CryptoSession? session]) async {
  await tester.pumpWidget(_thread(api, session ?? _unlocked()));
  await tester.pumpAndSettle();
}

Future<void> _send(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.tap(find.byIcon(Icons.send));
  await tester.pumpAndSettle();
}

/// Die Schlüsselableitung läuft in einem Isolate: echte Zeit statt Testuhr.
Future<void> _waitForKeys(WidgetTester tester) async {
  for (var i = 0; i < 600; i++) {
    await tester.pump();
    if (find.byType(CircularProgressIndicator).evaluate().isEmpty) break;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
  }
  await tester.pumpAndSettle();
}

void _background(WidgetTester tester) {
  for (final state in const [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
}

void _resume(WidgetTester tester) {
  for (final state in const [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
}

void main() {
  setUpAll(() {
    _me = E2ee.generateIdentity(_passphrase);
    _alex = E2ee.generateIdentity(_passphrase);
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Übersicht', () {
    testWidgets('zeigt Name und Zeit und öffnet den Chat', (tester) async {
      final api = _FakeApi();
      _alexWrites(api.server, 'Moin Kim');
      await tester.pumpWidget(
        localizedApp(home: PrivateChatsScreen(api: api, session: _unlocked())),
      );
      await tester.pumpAndSettle();
      expect(find.text('Alex'), findsOneWidget);
      expect(find.textContaining('14:05'), findsOneWidget);

      await tester.tap(find.text('Alex'));
      await tester.pumpAndSettle();
      expect(find.text('Moin Kim'), findsOneWidget);
    });

    testWidgets('leer und Fehler', (tester) async {
      final api = _FakeApi()..conversationsEmpty = true;
      await tester.pumpWidget(
        localizedApp(home: PrivateChatsScreen(api: api, session: _unlocked())),
      );
      await tester.pumpAndSettle();
      expect(find.text('Noch keine Einzelchats.'), findsOneWidget);

      api.loadError = ApiException(0, 'Keine Verbindung.');
      await tester.fling(find.text('Noch keine Einzelchats.'), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();
      expect(find.text('Keine Verbindung.'), findsOneWidget);
    });

    testWidgets('neuer Chat nur mit gültigem Schlüssel', (tester) async {
      final api = _FakeApi()..conversationsEmpty = true;
      await tester.pumpWidget(
        localizedApp(home: PrivateChatsScreen(api: api, session: _unlocked())),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Neuer Chat'));
      await tester.pumpAndSettle();

      expect(find.text('Hat noch keinen Chat-Schlüssel eingerichtet'), findsOneWidget);
      expect(find.text('Chat-Schlüssel ist ungültig'), findsOneWidget);
      await tester.tap(find.text('Robin'));
      await tester.tap(find.text('Sascha'));
      await tester.pumpAndSettle();
      expect(api.started, isNull);

      await tester.tap(find.text('Alex'));
      await tester.pumpAndSettle();
      expect(api.started, 2);
      expect(find.byType(PrivateThreadScreen), findsOneWidget);
    });
  });

  group('Verschlüsselung', () {
    testWidgets('beide lesen beide Nachrichten, der Server nur Geheimtext',
        (tester) async {
      final server = _FakeServer();
      await _open(tester, _FakeApi(server: server));
      await _send(tester, 'Hallo Alex');
      expect(find.text('Hallo Alex'), findsOneWidget);
      final payload = server.stored.single.payload;
      expect((payload['key_wraps'] as Map).keys, unorderedEquals(['1', '2']));
      expect(payload.toString(), isNot(contains('Hallo Alex')));

      await tester.pumpWidget(const SizedBox());
      await _open(tester, _FakeApi(server: server, viewer: 2), _unlocked(_alex));
      expect(find.text('Hallo Alex'), findsOneWidget);
      await _send(tester, 'Hallo Kim');

      await tester.pumpWidget(const SizedBox());
      await _open(tester, _FakeApi(server: server));
      expect(find.text('Hallo Alex'), findsOneWidget);
      expect(find.text('Hallo Kim'), findsOneWidget);
    });

    testWidgets('Nachricht ohne Umschlag bleibt als unlesbar stehen', (tester) async {
      final api = _FakeApi();
      api.server.stored.add((
        author: 2,
        payload: E2ee.encryptForRecipients('geheim', [
          {'user_id': 2, 'public_jwk': _alex.publicJwk},
        ]),
      ));
      await _open(tester, api);
      expect(find.textContaining('nicht lesbar'), findsOneWidget);
    });

    testWidgets('ausgetauschter bestätigter Schlüssel hält den Versand an',
        (tester) async {
      final store = VerifiedKeysStore(accountKey: '1');
      await store.markVerified(_server, 2, 'alter-fingerabdruck');
      final api = _FakeApi();
      await _open(tester, api);
      await _send(tester, 'Vertraulich');
      expect(api.server.stored, isEmpty);
      expect(find.textContaining('Schlüssel von Alex hat sich geändert'), findsOneWidget);
      expect(find.text('Vertraulich'), findsOneWidget);
      expect(find.byIcon(Icons.verified_user_outlined), findsOneWidget);

      await store.markVerified(_server, 2, validatedKeyFingerprint(_alex.publicJwk)!);
      await tester.tap(find.byIcon(Icons.send));
      await tester.pumpAndSettle();
      expect(api.server.stored, hasLength(1));
    });

    final own = (() => _key(1, 'Kim', _me.publicJwk));
    final cases = <String, (List<ChatMemberKey> Function(), String)>{
      'fehlender Schlüssel': (
        () => [own(), const ChatMemberKey(userId: 2, label: 'Alex', hasKeys: false)],
        'Alex hat keinen Chat-Schlüssel',
      ),
      'ungültiger Schlüssel': (
        () => [own(), _key(2, 'Alex', _brokenJwk)],
        'Ungültiger Schlüssel, erhält keine Nachrichten: Alex',
      ),
      'nur die andere Person': (
        () => [_key(2, 'Alex', _alex.publicJwk)],
        'andere Beteiligte',
      ),
      'zusätzliche Person': (
        () => [own(), _key(2, 'Alex', _alex.publicJwk), _key(9, 'X', _alex.publicJwk)],
        'andere Beteiligte',
      ),
      'fremde statt der gewählten Person': (
        () => [own(), _key(9, 'X', _alex.publicJwk)],
        'andere Beteiligte',
      ),
      'untergeschobener eigener Schlüssel': (
        () => [_key(1, 'Kim', _alex.publicJwk), _key(2, 'Alex', _alex.publicJwk)],
        'passt nicht zu deinem entsperrten Schlüssel',
      ),
    };
    for (final MapEntry(key: name, value: (keys, message)) in cases.entries) {
      testWidgets('$name: nichts wird gesendet', (tester) async {
        final api = _FakeApi()..peerKeys = keys();
        await _open(tester, api);
        await _send(tester, 'Vertraulich');
        expect(api.server.stored, isEmpty);
        expect(find.textContaining(message), findsOneWidget);
        expect(find.text('Vertraulich'), findsOneWidget);
      });
    }
  });

  for (final (name, screen) in <(String, Widget Function(_FakeApi))>[
    ('Wachenchat', (api) => ChatScreen(api: api, session: _unlocked())),
    (
      'Gruppe',
      (api) => GroupThreadScreen(
            api: api,
            groupId: 5,
            title: 'Gruppe',
            session: _unlocked(),
          ),
    ),
    (
      'Einzelchat',
      (api) => PrivateThreadScreen(
            api: api,
            conversationId: 7,
            otherId: 2,
            title: 'Alex',
            session: _unlocked(),
          ),
    ),
  ]) {
    group('$name: Fehler', () {
      testWidgets('beim Laden verschwindet mit dem nächsten Erfolg', (tester) async {
        final api = _FakeApi();
        await tester.pumpWidget(localizedApp(home: screen(api)));
        await tester.pumpAndSettle();
        api.loadError = ApiException(403, 'Kein Zugriff.');
        await tester.pump(const Duration(seconds: 15));
        await tester.pumpAndSettle();
        expect(find.text('Kein Zugriff.'), findsOneWidget);
        api.loadError = null;
        await tester.pump(const Duration(seconds: 15));
        await tester.pumpAndSettle();
        expect(find.text('Kein Zugriff.'), findsNothing);
      });

      testWidgets('nach dem Senden: gesendet bleibt gesendet', (tester) async {
        final api = _FakeApi();
        await tester.pumpWidget(localizedApp(home: screen(api)));
        await tester.pumpAndSettle();
        api.loadError = ApiException(0, 'Netzwerkfehler');
        await _send(tester, 'Moin');
        expect(api.server.stored, hasLength(1));
        expect(find.text('Moin'), findsNothing, reason: 'Eingabe ist geleert');
        api.loadError = null;
        await tester.pump(const Duration(seconds: 15));
        await tester.pumpAndSettle();
        expect(find.text('Netzwerkfehler'), findsNothing);
        expect(find.text('Moin'), findsOneWidget);
      });

      testWidgets('Empfängerliste veraltet: der nächste Versuch nutzt die neue',
          (tester) async {
        final api = _FakeApi();
        await tester.pumpWidget(localizedApp(home: screen(api)));
        await tester.pumpAndSettle();
        final loads = api.loads;
        api.sendError = ApiException(422, 'Es fehlt ein Empfänger.');
        await _send(tester, 'Moin');
        expect(find.text('Es fehlt ein Empfänger.'), findsOneWidget);
        expect(find.text('Moin'), findsOneWidget, reason: 'Entwurf bleibt');
        expect(api.loads, loads + 1);
        api.sendError = null;
        await tester.tap(find.byIcon(Icons.send));
        await tester.pumpAndSettle();
        expect(api.server.stored, hasLength(1));
        expect(find.text('Es fehlt ein Empfänger.'), findsNothing);
      });
    });
  }

  testWidgets('Gruppe: Schlüssel gleich hier einrichten', (tester) async {
    final api = _FakeApi()..configured = false;
    await tester.pumpWidget(localizedApp(
      home: GroupThreadScreen(
        api: api,
        groupId: 5,
        title: 'Gruppe',
        session: CryptoSession(),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Chat entsperren'), findsNothing);
    await tester.enterText(find.byType(TextField), 'kurz');
    await tester.tap(find.text('Schlüssel erstellen'));
    await tester.pumpAndSettle();
    expect(api.registeredPublicJwk, isNull);
    expect(find.textContaining('indestens 14 Zeichen'), findsNWidgets(2));
    await tester.enterText(find.byType(TextField), _newPassphrase);
    await tester.tap(find.text('Schlüssel erstellen'));
    await _waitForKeys(tester);
    expect(api.registeredPublicJwk, isNotNull);
    await _send(tester, 'Erste Nachricht');
    expect(api.server.stored, hasLength(1));
  });

  group('Schlüssel', () {
    testWidgets('einrichten und danach senden', (tester) async {
      final api = _FakeApi()..configured = false;
      await _open(tester, api, CryptoSession());
      await tester.enterText(find.byType(TextField), _newPassphrase);
      await tester.tap(find.text('Schlüssel erstellen'));
      await _waitForKeys(tester);
      expect(api.registeredPublicJwk, isNotNull);
      await _send(tester, 'Erste Nachricht');
      expect(api.server.stored, hasLength(1));
    });

    testWidgets('Sperren verwirft den Verlauf; Entsperren zeigt ihn wieder',
        (tester) async {
      final api = _FakeApi();
      _alexWrites(api.server, 'Moin Kim');
      final session = _unlocked();
      await _open(tester, api, session);
      await tester.enterText(find.byType(TextField), 'Entwurf');

      session.lock();
      await tester.pumpAndSettle();
      expect(find.text('Moin Kim'), findsNothing);
      expect(find.text('Entwurf'), findsNothing);
      expect(find.text('Chat entsperren'), findsOneWidget);
      final loads = api.loads;
      await tester.pump(const Duration(minutes: 2));
      expect(api.loads, loads);

      await tester.enterText(find.byType(TextField), _passphrase);
      await tester.tap(find.text('Entsperren'));
      await _waitForKeys(tester);
      expect(find.text('Moin Kim'), findsOneWidget);
    });

    testWidgets('Sperren während des Ladens zeigt nichts mehr an', (tester) async {
      final api = _FakeApi();
      _alexWrites(api.server, 'Moin Kim');
      final session = _unlocked();
      await _open(tester, api, session);
      api.hold = Completer();
      await tester.pump(const Duration(seconds: 15));
      session.lock();
      api.hold!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Moin Kim'), findsNothing);
      expect(find.text('Chat entsperren'), findsOneWidget);
    });
  });

  group('Automatische Aktualisierung', () {
    final screens = <String, Widget Function(_FakeApi, CryptoSession)>{
      'Einzelchat': _thread,
      'Gruppe': (api, session) => localizedApp(
            home: GroupThreadScreen(
              api: api,
              groupId: 5,
              title: 'Gruppe',
              session: session,
            ),
          ),
      'Wachenchat': (api, session) =>
          localizedApp(home: ChatScreen(api: api, session: session)),
    };
    for (final MapEntry(key: name, value: build) in screens.entries) {
      testWidgets('$name: alle 15 s, nur sichtbar, vorn und entsperrt',
          (tester) async {
        final api = _FakeApi();
        final session = _unlocked();
        await tester.pumpWidget(build(api, session));
        await tester.pumpAndSettle();
        expect(api.loads, 1);
        await tester.enterText(find.byType(TextField), 'Entwurf');

        // Neue Nachricht erscheint ohne Ladeanzeige, der Entwurf bleibt.
        _alexWrites(api.server, 'Neu');
        await tester.pump(const Duration(seconds: 14));
        expect(api.loads, 1);
        await tester.pump(const Duration(seconds: 1));
        expect(find.byType(CircularProgressIndicator), findsNothing);
        await tester.pump();
        expect(api.loads, 2);
        expect(find.text('Neu'), findsOneWidget);
        expect(find.text('Entwurf'), findsOneWidget);

        // Hintergrund: Pause. Rückkehr: sofort laden.
        _background(tester);
        await tester.pump(const Duration(minutes: 1));
        expect(api.loads, 2);
        _resume(tester);
        await tester.pump();
        expect(api.loads, 3);

        // Eine andere Seite liegt darüber: Pause.
        final navigator = tester.state<NavigatorState>(find.byType(Navigator));
        unawaited(navigator.push(
          MaterialPageRoute<void>(builder: (_) => const Scaffold()),
        ));
        await tester.pumpAndSettle();
        _background(tester);
        _resume(tester);
        await tester.pump(const Duration(minutes: 1));
        expect(api.loads, 3);
        navigator.pop();
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 15));
        expect(api.loads, 4);

        // Netzfehler bleiben still, ein Entzug des Zugriffs nicht.
        api.loadError = ApiException(0, 'Keine Verbindung.');
        await tester.pump(const Duration(seconds: 15));
        await tester.pump();
        expect(api.loads, 5);
        expect(find.text('Keine Verbindung.'), findsNothing);
        expect(find.text('Neu'), findsOneWidget);
        api.loadError = ApiException(404, 'Nicht gefunden.');
        await tester.pump(const Duration(seconds: 15));
        await tester.pump();
        expect(find.text('Nicht gefunden.'), findsOneWidget);
        api.loadError = null;

        // Gesperrt: kein Verlauf, keine Abfragen.
        session.lock();
        await tester.pump();
        expect(find.text('Neu'), findsNothing);
        expect(find.text('Chat entsperren'), findsOneWidget);
        final loads = api.loads;
        await tester.pump(const Duration(minutes: 1));
        expect(api.loads, loads);

        // Seite verlassen: Ende (sonst meldet der Test einen offenen Timer).
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(minutes: 1));
        expect(api.loads, loads);
      });
    }

    testWidgets('keine überlappenden Abfragen', (tester) async {
      final api = _FakeApi();
      await _open(tester, api);
      api.hold = Completer();
      await tester.pump(const Duration(seconds: 15));
      expect(api.loads, 2);
      await tester.pump(const Duration(seconds: 45));
      _background(tester);
      _resume(tester);
      await tester.pump();
      expect(api.loads, 2);
      api.hold!.complete();
      await tester.pump(const Duration(seconds: 15));
      expect(api.loads, 3);
    });

    testWidgets('wer zurückgeblättert hat, behält seine Stelle', (tester) async {
      final api = _FakeApi();
      for (var i = 0; i < 30; i++) {
        _alexWrites(api.server, 'Nachricht $i');
      }
      await _open(tester, api);
      // Der Verlauf beginnt bei der neuesten Nachricht.
      expect(find.text('Nachricht 29').hitTestable(), findsOneWidget);

      await tester.drag(find.byType(ChatMessageList), const Offset(0, 600));
      await tester.pumpAndSettle();
      final before = tester.getTopLeft(find.text('Nachricht 15'));
      _alexWrites(api.server, 'Ganz neu');
      await tester.pump(const Duration(seconds: 15));
      await tester.pumpAndSettle();
      // Geladen, aber unterhalb des sichtbaren Bereichs.
      expect(find.text('Ganz neu', skipOffstage: false), findsOneWidget);
      expect(find.text('Ganz neu').hitTestable(), findsNothing);
      expect(tester.getTopLeft(find.text('Nachricht 15')), before);

      // Die eigene Nachricht springt ans Ende.
      await _send(tester, 'Meine Antwort');
      expect(find.text('Meine Antwort').hitTestable(), findsOneWidget);
    });
  });
}
