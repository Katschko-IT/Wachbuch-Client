import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/crypto/e2ee.dart';
import 'package:wachbuch_mobile/security/chat_biometrics.dart';
import 'package:wachbuch_mobile/state/chat_history_store.dart';
import 'package:wachbuch_mobile/state/chat_room.dart';
import 'package:wachbuch_mobile/state/chat_thread_controller.dart';
import 'package:wachbuch_mobile/state/crypto_session.dart';

import 'chat_plus_server.dart';

const _oldPassphrase = 'alt';

/// Schlüsselpaket nach ADR-0006; mit [kdfNew] `null` wie Server 0.29.
class _IdentityServer {
  _IdentityServer(this.stored);

  Map<String, dynamic>? stored;
  String? kdfNew = kdfPbkdf2;

  /// Antwort auf das Schreiben statt der Annahme.
  int? refuse;
  final posts = <Map<String, dynamic>>[];
  final queries = <String>[];

  Future<http.Response> answer(http.Request request) async {
    http.Response json(Object body, [int status = 200]) =>
        http.Response.bytes(utf8.encode(jsonEncode(body)), status);
    http.Response error(int status, String message) =>
        json({'ok': false, 'error': {'message': message}}, status);
    final current = stored;
    if (request.method == 'GET') {
      queries.add(request.url.query);
      return json({
        'ok': true,
        'configured': current != null,
        ...?current,
        if (kdfNew == null) 'kdf': null,
        'kdf_new': ?kdfNew,
      }..removeWhere((key, value) => value == null));
    }
    final body = jsonDecode(request.body) as Map<String, dynamic>;
    posts.add(body);
    if (refuse != null) return error(refuse!, 'Abgelehnt.');
    if (current != null && body['replace'] != true) {
      return error(409, 'Schlüssel existieren bereits.');
    }
    if (body['expected_salt'] != null && body['expected_salt'] != current?['kdf_salt']) {
      return error(409, 'Inzwischen geändert.');
    }
    stored = {
      for (final key in const [
        'public_jwk',
        'wrapped_private_jwk',
        'kdf_salt',
        'kdf_iterations',
        'kdf',
      ])
        key: body[key],
    };
    return json({'ok': true});
  }
}

class _FakeBiometrics extends ChatBiometrics {
  const _FakeBiometrics();
  @override
  Future<bool> enabled() async => true;
  @override
  Future<Map<String, dynamic>> read(ChatBiometricPrompt prompt) async => ownPrivateJwk;
}

Map<String, dynamic> _bundle(E2eeIdentity identity) => {
      'public_jwk': identity.publicJwk,
      'wrapped_private_jwk': identity.wrappedPrivateJwk,
      'kdf_salt': identity.kdfSalt,
      'kdf_iterations': identity.kdfIterations,
      'kdf': identity.kdf,
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ChatPlusServer server;
  late _IdentityServer identity;
  late WachbuchApi api;
  late CryptoSession session;
  late Map<String, dynamic> oldBundle;
  final open = <ChatThreadController>[];

  setUpAll(() => oldBundle = _bundle(E2ee.wrapIdentity(ownPrivateJwk, _oldPassphrase)));

  setUp(() async {
    ChatHistoryStore.root = Directory.systemTemp.createTempSync('umstellung-test');
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    identity = _IdentityServer(oldBundle);
    server = ChatPlusServer()..identityServer = identity.answer;
    server.receive('Hallo');
    api = server.api();
    await api.me();
    session = CryptoSession();
  });

  tearDown(() {
    api.endSession();
    for (final controller in open) {
      controller.dispose();
    }
    open.clear();
    ChatHistoryStore.root.deleteSync(recursive: true);
  });

  Future<ChatThreadController> opened([
    ChatBiometrics biometrics = const ChatBiometrics(),
  ]) async {
    final chat = ChatThreadController(
      api: api,
      session: session,
      room: const ChatRoom.station(),
      biometrics: biometrics,
    );
    open.add(chat);
    await chat.open();
    return chat;
  }

  /// Wartet auf das Ende der Umstellung; ohne [posts] eine feste Zeit, die für
  /// Umschließen und Probe reicht.
  Future<void> settle({int posts = 0}) async {
    final watch = Stopwatch()..start();
    while (posts == 0
        ? watch.elapsed < const Duration(seconds: 6)
        : identity.posts.length < posts && watch.elapsed < const Duration(seconds: 60)) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }

  test('gesperrt offen: anderswo gewechselte Passphrase gilt sofort', () async {
    final chat = await opened();
    identity.stored = _bundle(E2ee.wrapIdentity(ownPrivateJwk, 'im Browser neu'));
    expect(await chat.unlock(_oldPassphrase), isFalse);
    expect(chat.issue?.problem, ChatProblem.wrongPassphrase);
    expect(await chat.unlock('im Browser neu'), isTrue);
    await settle(posts: 1);
  });

  test('Einrichten offen: anderswo eingerichtet führt zum Entsperren', () async {
    identity.stored = null;
    final chat = await opened();
    expect(chat.phase, ChatPhase.needsSetup);
    identity.stored = oldBundle;
    expect(await chat.setup('Eine ganz neue Passphrase 7'), isFalse);
    expect(chat.phase, ChatPhase.locked);
    expect(identity.posts, isEmpty);
    expect(await chat.unlock(_oldPassphrase), isTrue);
    await settle(posts: 1);
  });

  Map<String, dynamic> unwrap(Map<String, dynamic> bundle, String passphrase) =>
      E2ee.unlockIdentity(
        wrappedPrivateJwk: bundle['wrapped_private_jwk'] as String,
        kdfSalt: bundle['kdf_salt'] as String,
        kdfIterations: bundle['kdf_iterations'] as int,
        passphrase: passphrase,
        kdf: bundle['kdf'] as String?,
      );

  test('Entsperren stellt still um und wartet nicht darauf', () async {
    final chat = await opened();
    expect(await chat.unlock(_oldPassphrase), isTrue);
    expect(chat.phase, ChatPhase.ready);
    expect(chat.busy, isFalse);
    expect(identity.posts, isEmpty);

    await settle(posts: 1);
    final sent = identity.posts.single;
    expect(sent['kdf'], kdfArgon2id);
    expect(sent['kdf_iterations'], 3);
    expect(sent['replace'], isTrue);
    expect(sent['rewrap'], isTrue);
    expect(sent['expected_salt'], oldBundle['kdf_salt']);
    expect(sent['wrapped_private_jwk'], isNot(oldBundle['wrapped_private_jwk']));
    // Das Salt wechselt nur mit der Passphrase.
    expect(sent['kdf_salt'], oldBundle['kdf_salt']);
    expect(sent.containsKey('current_password'), isFalse);
    expect(jsonEncode(sent), isNot(contains('"d"')));
    expect(unwrap(identity.stored!, _oldPassphrase), ownPrivateJwk);
    expect(chat.issue, isNull);
    expect(session.weakPassphrase, isTrue);
    expect(identity.queries.toSet(), {'kdf=argon2id'});

    // Danach auf derselben Seite: neuer Umschlag, keine zweite Umstellung.
    session.lock();
    expect(await chat.unlock('falsch'), isFalse);
    expect(chat.issue!.problem, ChatProblem.wrongPassphrase);
    expect(await chat.unlock(_oldPassphrase), isTrue);
    await settle();
    expect(identity.posts, hasLength(1));
  });

  test('Server 0.29: alles bleibt bei PBKDF2', () async {
    identity.kdfNew = null;
    final chat = await opened();
    expect(await chat.unlock(_oldPassphrase), isTrue);
    await settle();
    expect(identity.posts, isEmpty);

    session.lock();
    identity.stored = null;
    final fresh = await opened();
    expect(fresh.phase, ChatPhase.needsSetup);
    expect(await fresh.setup('gelber Bagger fährt nachts'), isTrue);
    expect(identity.posts.single['kdf'], kdfPbkdf2);
    expect(identity.posts.single['kdf_iterations'], 600000);
  });

  test('Einrichten nimmt Argon2id, sobald der Server kdf_new nennt', () async {
    identity.stored = null;
    final chat = await opened();
    expect(chat.phase, ChatPhase.needsSetup);
    expect(await chat.setup('gelber Bagger fährt nachts'), isTrue);
    expect(identity.posts.single['kdf'], kdfArgon2id);
    expect(
      unwrap(identity.stored!, 'gelber Bagger fährt nachts'),
      session.privateJwk,
    );
  });

  test('Biometrie stellt nichts um', () async {
    final chat = await opened(const _FakeBiometrics());
    expect(
      await chat.unlockWithBiometrics(const ChatBiometricPrompt(title: 't', cancel: 'c')),
      isTrue,
    );
    await settle();
    expect(identity.posts, isEmpty);
    // Auch so erfährt der Server, dass dieses Gerät Argon2id kann.
    expect(identity.queries, isNotEmpty);
    expect(identity.queries.toSet(), {'kdf=argon2id'});
  });

  for (final status in [403, 409, 500]) {
    test('Server lehnt mit $status ab: Entsperren gilt trotzdem', () async {
      identity.refuse = status;
      final chat = await opened();
      expect(await chat.unlock(_oldPassphrase), isTrue);
      await settle(posts: 1);
      expect(identity.posts, hasLength(1));
      expect(identity.stored, oldBundle);
      expect(session.isUnlocked, isTrue);
      expect(chat.phase, ChatPhase.ready);
      expect(chat.issue, isNull);
      expect(chat.loadError, isNull);
    });
  }

  test('gleichzeitig geänderte Passphrase bleibt', () async {
    final chat = await opened();
    expect(await chat.unlock(_oldPassphrase), isTrue);
    final changed = _bundle(
      E2ee.wrapIdentity(ownPrivateJwk, 'anderes Gerät war schneller'),
    );
    identity.stored = changed;
    await settle(posts: 1);
    expect(identity.stored, changed);
  });

  test('Seite verlassen: Die Umstellung läuft zu Ende', () async {
    final chat = await opened();
    expect(await chat.unlock(_oldPassphrase), isTrue);
    open.remove(chat);
    chat.dispose();
    await settle(posts: 1);
    expect(identity.stored!['kdf'], kdfArgon2id);
  });

  for (final (name, change) in <(String, void Function(CryptoSession, WachbuchApi))>[
    ('gesperrt', (session, _) => session.lock()),
    ('abgemeldet', (_, api) => api.endSession()),
    (
      'anderes Konto entsperrt',
      (session, _) => session
        ..lock()
        ..unlockWith({...alexJwk, 'd': '${'A' * 42}E'}),
    ),
  ]) {
    test('währenddessen $name: nichts wird gesendet', () async {
      final chat = await opened();
      expect(await chat.unlock(_oldPassphrase), isTrue);
      change(session, api);
      await settle();
      expect(identity.posts, isEmpty);
    });
  }

  test('unbekanntes Verfahren: App aktualisieren, Biometrie geht weiter', () async {
    identity.stored = {...oldBundle, 'kdf': 'argon2id-m4194304-t9-p4'};
    final chat = await opened(const _FakeBiometrics());
    expect(chat.phase, ChatPhase.locked);
    expect(chat.issue!.problem, ChatProblem.updateApp);
    expect(await chat.unlock(_oldPassphrase), isFalse);
    expect(chat.issue!.problem, ChatProblem.updateApp);
    expect(session.isUnlocked, isFalse);
    expect(
      await chat.unlockWithBiometrics(const ChatBiometricPrompt(title: 't', cancel: 'c')),
      isTrue,
    );
    expect(identity.posts, isEmpty);
  });
}
