import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/crypto/chat_media.dart';
import 'package:wachbuch_mobile/crypto/e2ee.dart';
import 'package:wachbuch_mobile/models/chat.dart';
import 'package:wachbuch_mobile/screens/chat_screen.dart';
import 'package:wachbuch_mobile/screens/groups_screen.dart';
import 'package:wachbuch_mobile/screens/private_chats_screen.dart';
import 'package:wachbuch_mobile/services/chat_media_device.dart';
import 'package:wachbuch_mobile/state/chat_media_store.dart';
import 'package:wachbuch_mobile/state/crypto_session.dart';

import 'test_localization.dart';

const _id = '3f2b8c1e-5a47-4d0e-9b61-0c7d2e9fa318';

const Map<String, dynamic> _publicJwk = {
  'kty': 'EC',
  'crv': 'P-256',
  'x': 'AZQtv9vAQ-cNiNrOIXNMnoltPWutBNOBKBaT-vVGU1M',
  'y': 'X-eE4z_DhcDRcTARZ7-_DM0KtrG4dnc3M9lFEJAJFa0',
};
const _privateJwk = {..._publicJwk, 'd': 'iDvAFh2kA0hYX7FJk7scKjwJkLatZBpd1u8Au-0t_pQ'};

/// Zweites Mitglied (Basispunkt G der Kurve).
const Map<String, dynamic> _otherJwk = {
  'kty': 'EC',
  'crv': 'P-256',
  'x': 'axfR8uEsQkf4vOblY6RA8ncDfYEt6zOg9KE5RdiYwpY',
  'y': 'T-NC4v4af5uO5-tKfA-eFivOM1drMV7Oy7ZAaDe_UfU',
};
final _jpeg = img.encodeJpg(img.Image(width: 40, height: 30));
final _mp4 = Uint8List.fromList([0, 0, 0, 16, ...ascii.encode('ftypisom0000'), 1, 2, 3]);

class _FakeApi extends WachbuchApi {
  _FakeApi() : super(baseUrl: 'https://wache.example.org', token: 'wb_test');

  @override
  bool chatMediaEnabled = true;
  final blocks = <String, Uint8List>{};
  final scopes = <String>[];
  final sent = <Map<String, dynamic>>[];
  final items = <ChatFeedItem>[];
  int downloads = 0;
  ApiException? sendError;
  ApiException? downloadError;
  Completer<void>? holdUpload;

  List<ChatMemberKey> get _keys => [
        ChatMemberKey(userId: 1, label: 'Kim', hasKeys: true, publicJwk: _publicJwk),
        ChatMemberKey(userId: 2, label: 'Alex', hasKeys: true, publicJwk: _otherJwk),
      ];

  /// Verschlüsselte Nachricht von Alex.
  void receive(String plaintext) {
    final payload = E2ee.encryptForRecipients(plaintext, [
      {'user_id': 1, 'public_jwk': _publicJwk},
      {'user_id': 2, 'public_jwk': _otherJwk},
    ]);
    items.add(ChatFeedItem(
      id: items.length + 1,
      authorId: 2,
      authorName: 'Alex',
      isOwn: false,
      isEncrypted: true,
      ciphertext: payload['ciphertext'] as String,
      nonce: payload['nonce'] as String,
      wrap: Map<String, dynamic>.from((payload['key_wraps'] as Map)['1'] as Map),
    ));
  }

  @override
  Future<Map<String, dynamic>> me() async => {
        'user': {'id': 1, 'username': 'ich'},
      };

  @override
  Future<Map<String, dynamic>> chatIdentity() async => {'configured': true};

  @override
  Future<List<ChatMemberKey>> chatMemberKeys() async => _keys;

  @override
  Future<ChatPage> stationChat({int? before}) async =>
      ChatPage(messages: [...items]);

  @override
  Future<GroupThreadData> groupThread(int id, {int? before}) async => GroupThreadData(
        id: id,
        name: 'Gruppe',
        isManager: false,
        members: _keys,
        messages: [...items],
      );

  @override
  Future<List<ChatGroupSummary>> chatGroups() async => const [];

  @override
  Future<PrivateHome> privateConversations() async =>
      PrivateHome(conversations: const [], colleagues: _keys);

  @override
  Future<PrivateThreadData> privateThread(int id, {int? before}) async => PrivateThreadData(
        otherId: 2,
        otherName: 'Alex',
        peerKeys: _keys,
        messages: [...items],
      );

  Future<void> _send(Map<String, dynamic> payload) async {
    if (sendError case final error?) throw error;
    sent.add(payload);
  }

  @override
  Future<void> sendStationChat(Map<String, dynamic> payload) => _send(payload);

  @override
  Future<void> sendGroupMessage(int id, Map<String, dynamic> payload) => _send(payload);

  @override
  Future<void> sendPrivateMessage(int id, Map<String, dynamic> payload) => _send(payload);

  @override
  Future<String> uploadChatMedia(String scope, Uint8List ciphertext) async {
    scopes.add(scope);
    await holdUpload?.future;
    blocks[_id] = ciphertext;
    return _id;
  }

  @override
  Future<Uint8List> downloadChatMedia(
    String id, {
    required int expectedBytes,
    void Function(double progress)? onProgress,
  }) async {
    downloads++;
    if (downloadError case final error?) throw error;
    return blocks[id]!;
  }
}

class _FakeDevice extends ChatMediaDevice {
  _FakeDevice(this.directory);

  final Directory directory;
  final sources = <ChatMediaSource>[];
  PreparedChatMedia result =
      PreparedChatMedia(kind: ChatMediaKind.image, bytes: _jpeg, width: 40, height: 30);
  ChatMediaProblem? pickProblem;
  ChatMediaProblem? problem;
  Completer<void>? hold;
  int cancelled = 0;

  @override
  Future<File?> pick(ChatMediaSource source) async {
    sources.add(source);
    if (pickProblem case final problem?) throw ChatMediaDeviceException(problem);
    return File('${directory.path}/auswahl')..writeAsStringSync('x');
  }

  @override
  Future<PreparedChatMedia> prepare(
    File original, {
    void Function(double progress)? onProgress,
  }) async {
    discardPicked(original);
    onProgress?.call(0.4);
    await hold?.future;
    if (problem case final problem?) throw ChatMediaDeviceException(problem);
    return result;
  }

  @override
  Future<void> cancel() async => cancelled++;

  @override
  Widget videoView(File file) => const Text('Abspielfläche');
}

void main() {
  late Directory directory;
  late _FakeApi api;
  late _FakeDevice device;
  late CryptoSession session;

  setUp(() {
    SharedPreferences.setMockInitialValues({'chat_media_hint_seen': true});
    directory = Directory.systemTemp.createTempSync('chat-media-flow');
    ChatMediaStore.instance = ChatMediaStore(directory: Directory('${directory.path}/files'));
    api = _FakeApi();
    device = _FakeDevice(directory);
    session = CryptoSession()..unlockWith({..._privateJwk});
  });
  tearDown(() {
    ChatMediaStore.instance = ChatMediaStore();
    directory.deleteSync(recursive: true);
  });

  Widget station() => ChatScreen(api: api, session: session, mediaDevice: device);
  Widget group() => GroupThreadScreen(
        api: api,
        groupId: 5,
        title: 'Gruppe',
        session: session,
        mediaDevice: device,
      );
  Widget private() => PrivateThreadScreen(
        api: api,
        conversationId: 7,
        otherId: 2,
        title: 'Alex',
        session: session,
        mediaDevice: device,
      );

  final attach = find.byTooltip('Bild oder Video senden');

  /// Verschlüsselt wird in einem Isolate: echte Zeit statt Testuhr.
  Future<void> until(WidgetTester tester, bool Function() done) async {
    for (var i = 0; i < 400 && !done(); i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(done(), isTrue);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> open(WidgetTester tester, Widget screen) async {
    await tester.pumpWidget(localizedApp(home: screen));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> choose(WidgetTester tester, String label) async {
    await tester.tap(attach);
    await tester.pumpAndSettle();
    await tester.tap(find.text(label));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  String decrypt(Map<String, dynamic> payload) => E2ee.decryptEnvelope(
        {
          'is_encrypted': true,
          'ciphertext': payload['ciphertext'],
          'nonce': payload['nonce'],
          'wrap': (payload['key_wraps'] as Map)['1'],
        },
        _privateJwk,
      );

  /// Hinterlegt eine Datei und liefert die Nachricht dazu.
  Future<String> stored(WidgetTester tester, ChatMediaKind kind, [String text = '']) async {
    final isImage = kind == ChatMediaKind.image;
    final plain = isImage ? _jpeg : _mp4;
    final encrypted = (await tester.runAsync(() => encryptChatMedia(plain)))!;
    api.blocks[_id] = encrypted.ciphertext;
    return ChatContent.encode(
      text,
      ChatMediaItem(
        id: _id,
        kind: kind,
        size: plain.length,
        width: isImage ? 40 : 480,
        height: isImage ? 30 : 854,
        durationMs: isImage ? null : 12000,
        key: encrypted.key,
        nonce: encrypted.nonce,
        sha256: encrypted.sha256,
      ),
    );
  }

  for (final (name, screen, scope) in [
    ('Wachenchat', station, 'station'),
    ('Gruppe', group, 'group:5'),
    ('privat', private, 'private:7'),
  ]) {
    testWidgets('$name: ohne Freigabe der Wache kein Knopf', (tester) async {
      api.chatMediaEnabled = false;
      await open(tester, screen());
      expect(find.byIcon(Icons.send), findsOneWidget);
      expect(attach, findsNothing);
    });

    testWidgets('$name: Bild mit Beschreibung senden', (tester) async {
      await open(tester, screen());
      await tester.enterText(find.byType(TextField), 'Angefangener Text');
      await choose(tester, 'Aus der Mediathek wählen');
      expect(device.sources, [ChatMediaSource.library]);
      expect(find.text('Vorschau'), findsOneWidget);
      expect(find.text('Größe: 1 KB'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '  Neues Tor  ');
      await tester.tap(find.widgetWithText(FilledButton, 'Senden'));
      await until(tester, () => find.text('Vorschau').evaluate().isEmpty);

      expect(api.scopes, [scope]);
      expect(api.sent.single['media_ids'], [_id]);
      expect((api.sent.single['key_wraps'] as Map).keys, ['1', '2']);
      final content = ChatContent.parse(decrypt(api.sent.single));
      expect(content.text, 'Neues Tor');
      expect(content.media!.id, _id);
      expect(api.blocks[_id], isNot(_jpeg));
      // Der angefangene Text im Chat bleibt stehen.
      expect(find.text('Angefangener Text'), findsOneWidget);
    });

    testWidgets('$name: Textnachricht bleibt ohne media_ids', (tester) async {
      await open(tester, screen());
      await tester.enterText(find.byType(TextField), 'Nur Text');
      await tester.tap(find.byIcon(Icons.send));
      await tester.pumpAndSettle();
      expect(api.sent.single.containsKey('media_ids'), isFalse);
      expect(decrypt(api.sent.single), 'Nur Text');
    });

    testWidgets('$name: empfangenes Bild erscheint ohne Antippen', (tester) async {
      api.receive(await stored(tester, ChatMediaKind.image, 'Schau mal'));
      await open(tester, screen());
      await until(tester, () => find.byType(Image).evaluate().isNotEmpty);
      expect(find.text('Schau mal'), findsOneWidget);
      expect(api.downloads, 1);
    });
  }

  for (final size in const [Size(320, 568), Size(568, 320)]) {
    testWidgets('große Schrift auf ${size.width.round()}×${size.height.round()}: '
        'nichts wird abgeschnitten', (tester) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);

      // Breite, hohe und kaputte Dateien sowie langer Text im Verlauf.
      api.receive(await stored(tester, ChatMediaKind.image, 'Beschreibung ' * 12));
      final video = jsonDecode(await stored(tester, ChatMediaKind.video)) as Map;
      for (final (width, height) in [(4096, 100), (100, 4096), (854, 480)]) {
        final media = {...(video['media'] as List).single as Map, 'width': width, 'height': height};
        api.receive(jsonEncode({...video, 'media': [media]}));
      }
      api.receive('{"staffeta":1,"text":"Rest","media":[]}');
      for (final screen in [station, group, private]) {
        await open(tester, screen());
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      }

      await open(tester, station());
      await tester.tap(attach);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Auswahl der Quelle');
      final library = find.text('Aus der Mediathek wählen');
      await tester.ensureVisible(library);
      await tester.tap(library);
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('Vorschau'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'Vorschau');
      await tester.pumpWidget(const SizedBox());

      await open(tester, PrivateChatsScreen(api: api, session: session));
      await tester.tap(find.text('Neuer Chat'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Neuer Einzelchat');
      await tester.pumpWidget(const SizedBox());

      await open(tester, GroupsScreen(api: api, session: session));
      await tester.tap(find.text('Gruppe erstellen'));
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 160);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Neue Gruppe mit Tastatur');
    });
  }

  testWidgets('Hinweis erscheint beim ersten Mal und nach Zustimmung nicht mehr',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await open(tester, station());
    await tester.tap(attach);
    await tester.pumpAndSettle();
    expect(find.text('Keine Patienten- oder Einsatzfotos'), findsOneWidget);
    await tester.tap(find.text('Abbrechen'));
    await tester.pumpAndSettle();
    expect(device.sources, isEmpty);
    expect(await ChatMediaStore.instance.hintSeen(), isFalse);

    await tester.tap(attach);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Verstanden'));
    await tester.pumpAndSettle();
    expect(find.text('Foto aufnehmen'), findsOneWidget);
    expect(await ChatMediaStore.instance.hintSeen(), isTrue);
  });

  testWidgets('Fehler beim Senden: zweiter Versuch lädt nicht erneut hoch', (tester) async {
    api.sendError = ApiException(503, 'Server nicht erreichbar.');
    await open(tester, station());
    await choose(tester, 'Foto aufnehmen');
    final send = find.widgetWithText(FilledButton, 'Senden');
    await tester.tap(send);
    await until(tester, () => find.text('Server nicht erreichbar.').evaluate().isNotEmpty);
    expect(api.sent, isEmpty);
    api.sendError = null;
    await tester.ensureVisible(send);
    await tester.pump();
    await tester.tap(send);
    await until(tester, () => api.sent.isNotEmpty);
    expect(api.scopes, hasLength(1));
  });

  testWidgets('Schließen während des Hochladens sendet nichts mehr', (tester) async {
    api.holdUpload = Completer();
    await open(tester, station());
    await choose(tester, 'Foto aufnehmen');
    await tester.tap(find.widgetWithText(FilledButton, 'Senden'));
    await until(tester, () => api.scopes.isNotEmpty);
    await tester.tap(find.byType(BackButton));
    await tester.pump();
    api.holdUpload!.complete();
    await until(tester, () => api.blocks.isNotEmpty);
    expect(api.sent, isEmpty);
  });

  testWidgets('Abmelden während des Hochladens sendet nichts mehr', (tester) async {
    api.holdUpload = Completer();
    await open(tester, station());
    await choose(tester, 'Foto aufnehmen');
    await tester.tap(find.widgetWithText(FilledButton, 'Senden'));
    await until(tester, () => api.scopes.isNotEmpty);
    ChatMediaStore.instance.clear();
    api.holdUpload!.complete();
    await until(tester, () => api.blocks.isNotEmpty);
    expect(api.sent, isEmpty);
  });

  testWidgets('Abbrechen stoppt das Verkleinern und löscht das Ergebnis', (tester) async {
    final file = ChatMediaStore.instance.newFile()..writeAsBytesSync(_mp4);
    device
      ..hold = Completer()
      ..result = PreparedChatMedia(
        kind: ChatMediaKind.video,
        bytes: _mp4,
        width: 480,
        height: 854,
        durationMs: 12000,
        file: file,
      );
    await open(tester, station());
    await choose(tester, 'Video aufnehmen (höchstens 30 Sekunden)');
    expect(find.text('Datei wird verkleinert …'), findsOneWidget);
    expect(
      tester.widget<CircularProgressIndicator>(find.byType(CircularProgressIndicator)).value,
      0.4,
    );
    await tester.tap(find.text('Abbrechen'));
    await tester.pumpAndSettle();
    expect(device.cancelled, 1);
    device.hold!.complete();
    await tester.pump();
    expect(file.existsSync(), isFalse);
    expect(api.scopes, isEmpty);
  });

  testWidgets('Videovorschau nennt Kürzung; Datei verschwindet mit der Seite',
      (tester) async {
    final file = ChatMediaStore.instance.newFile()..writeAsBytesSync(_mp4);
    device.result = PreparedChatMedia(
      kind: ChatMediaKind.video,
      bytes: _mp4,
      width: 480,
      height: 854,
      durationMs: 30000,
      shortened: true,
      file: file,
    );
    await open(tester, station());
    await choose(tester, 'Aus der Mediathek wählen');
    expect(find.text('Abspielfläche'), findsOneWidget);
    expect(find.text('Gesendet werden nur die ersten 30 Sekunden.'), findsOneWidget);
    expect(find.text('Größe: 1 KB · 0:30'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(file.existsSync(), isFalse);
  });

  testWidgets('Fehler von Kamera und Kodierer in Klartext', (tester) async {
    device.pickProblem = ChatMediaProblem.unavailable;
    await open(tester, station());
    await choose(tester, 'Foto aufnehmen');
    expect(find.textContaining('Kamera oder Mediathek ist nicht verfügbar'), findsOneWidget);
    device
      ..pickProblem = null
      ..problem = ChatMediaProblem.tooLarge;
    await choose(tester, 'Foto aufnehmen');
    expect(find.text('Die Datei ist auch verkleinert noch zu groß.'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Senden'), findsNothing);
  });

  testWidgets('Video lädt erst nach Antippen und wird beim Schließen gelöscht',
      (tester) async {
    api.receive(await stored(tester, ChatMediaKind.video));
    await open(tester, station());
    expect(api.downloads, 0);
    await tester.tap(find.text('Video · 0:12'));
    await until(tester, () => find.text('Abspielfläche').evaluate().isNotEmpty);
    final files = Directory('${directory.path}/files');
    expect((files.listSync().single as File).readAsBytesSync(), _mp4);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(files.listSync(), isEmpty);
  });

  testWidgets('abgelaufen, fehlend und Netzfehler', (tester) async {
    api
      ..receive(await stored(tester, ChatMediaKind.image))
      ..downloadError = ApiException(410, 'weg');
    await open(tester, station());
    await until(tester, () => find.text('Datei abgelaufen').evaluate().isNotEmpty);
    expect(find.byIcon(Icons.refresh), findsNothing);

    api.downloadError = ApiException(404, 'fehlt');
    await tester.pumpWidget(const SizedBox());
    await open(tester, station());
    await until(tester, () => find.text('Datei nicht verfügbar').evaluate().isNotEmpty);

    api.downloadError = ApiException(0, 'offline');
    await tester.pumpWidget(const SizedBox());
    await open(tester, station());
    final retry = find.textContaining('Zum Wiederholen tippen');
    await until(tester, () => retry.evaluate().isNotEmpty);
    api.downloadError = null;
    await tester.tap(retry);
    await until(tester, () => find.byType(Image).evaluate().isNotEmpty);
  });

  testWidgets('veränderter Block und ungültige Angaben werden nicht angezeigt',
      (tester) async {
    final message = await stored(tester, ChatMediaKind.image);
    api
      ..receive(message)
      ..receive(message.replaceFirst('image/jpeg', 'image/svg+xml'));
    api.blocks[_id]![3] ^= 1;
    await open(tester, station());
    final invalid = find.textContaining('hat die Prüfung nicht bestanden');
    await until(tester, () => invalid.evaluate().length == 2);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('unverschlüsselte Nachricht kann keine Datei einschleusen', (tester) async {
    final message = await stored(tester, ChatMediaKind.image);
    api.items.add(ChatFeedItem(
      id: 1,
      authorId: 2,
      authorName: 'Alex',
      isOwn: false,
      isEncrypted: false,
      legacyBody: message,
    ));
    await open(tester, station());
    await tester.pump(const Duration(seconds: 1));
    expect(api.downloads, 0);
    expect(find.textContaining('"staffeta"'), findsOneWidget);
  });

  testWidgets('nur Bilder in Reichweite des sichtbaren Bereichs laden', (tester) async {
    final message = await stored(tester, ChatMediaKind.image);
    final sha = ChatContent.parse(message).media!;
    for (var i = 0; i < 40; i++) {
      final id = '3f2b8c1e-5a47-4d0e-9b61-0c7d2e9fa3${(i + 10).toString()}';
      api.blocks[id] = api.blocks[_id]!;
      api.receive(message.replaceFirst(sha.id, id));
    }
    await open(tester, station());
    await until(tester, () => find.byType(Image).evaluate().isNotEmpty);
    expect(api.downloads, inInclusiveRange(1, 20));
  });
}
