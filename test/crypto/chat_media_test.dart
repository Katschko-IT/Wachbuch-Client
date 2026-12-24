import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' show sha256;
import 'package:flutter_test/flutter_test.dart';
import 'package:pointycastle/export.dart'
    show AEADParameters, AESEngine, GCMBlockCipher, KeyParameter;
import 'package:wachbuch_mobile/crypto/chat_media.dart';

Uint8List _b64(String value) => base64Url.decode(base64Url.normalize(value));
String _b64u(List<int> value) => base64Url.encode(value).replaceAll('=', '');

Uint8List _pattern(int length) =>
    Uint8List.fromList(List.generate(length, (i) => (i * 31 + 7) & 255));

/// Kleinstes JPEG-Gerüst mit den angegebenen Maßen.
Uint8List _jpeg(int width, int height) => Uint8List.fromList([
      0xff, 0xd8, 0xff, 0xe0, 0, 4, 0, 0, //
      0xff, 0xc0, 0, 11, 8, height >> 8, height & 255, width >> 8, width & 255, 1, 0, 0, 0,
      0xff, 0xd9,
    ]);

Uint8List _box(String type, List<int> content) => Uint8List.fromList([
      ...(ByteData(4)..setUint32(0, content.length + 8)).buffer.asUint8List(),
      ...latin1.encode(type),
      ...content,
    ]);

Future<ChatMediaItem> _item(
  Uint8List plain, {
  ChatMediaKind kind = ChatMediaKind.image,
  int width = 8,
  int height = 6,
}) async {
  final encrypted = await encryptChatMedia(plain);
  return ChatMediaItem(
    id: '3f2b8c1e-5a47-4d0e-9b61-0c7d2e9fa318',
    kind: kind,
    size: plain.length,
    width: width,
    height: height,
    durationMs: kind == ChatMediaKind.video ? 1000 : null,
    key: encrypted.key,
    nonce: encrypted.nonce,
    sha256: encrypted.sha256,
  );
}

void main() {
  final vectors = jsonDecode(
    File('test/fixtures/chat-media/vectors.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  group('Verschlüsselung', () {
    test('unabhängig erzeugte Prüfwerte', () {
      expect(vectors['aad'], chatMediaAad);
      for (final vector in (vectors['files'] as List).cast<Map<String, dynamic>>()) {
        final plain = _pattern(vector['plaintext_length'] as int);
        final key = _b64(vector['key'] as String);
        final nonce = _b64(vector['nonce'] as String);
        final cipher = chatMediaGcmEncrypt(key, nonce, plain);
        expect(sha256.convert(plain).toString(), vector['plaintext_sha256']);
        expect(_b64u(cipher.sublist(plain.length)), vector['tag'], reason: '$vector');
        expect(sha256.convert(cipher).toString(), vector['ciphertext_sha256']);
        if (vector['ciphertext'] != null) expect(_b64u(cipher), vector['ciphertext']);
        expect(chatMediaGcmDecrypt(key, nonce, cipher), plain);
      }
    });

    test('gleiches Ergebnis wie pointycastle für viele Längen', () {
      final random = Random(1);
      Uint8List bytes(int n) =>
          Uint8List.fromList(List.generate(n, (_) => random.nextInt(256)));
      for (var length = 0; length < 70; length++) {
        final key = bytes(32);
        final nonce = bytes(12);
        final plain = bytes(length);
        final reference = GCMBlockCipher(AESEngine())
          ..init(
            true,
            AEADParameters(KeyParameter(key), 128, nonce, ascii.encode(chatMediaAad)),
          );
        expect(chatMediaGcmEncrypt(key, nonce, plain), reference.process(plain));
      }
    });

    test('Schlüssel und Nonce sind je Datei neu', () async {
      final a = await encryptChatMedia(_pattern(20));
      final b = await encryptChatMedia(_pattern(20));
      expect(a.key, hasLength(32));
      expect(a.nonce, hasLength(12));
      expect(a.key, isNot(b.key));
      expect(a.nonce, isNot(b.nonce));
    });

    test('jedes veränderte Byte wird erkannt', () {
      final key = _pattern(32);
      final nonce = _pattern(12);
      final cipher = chatMediaGcmEncrypt(key, nonce, _pattern(20));
      for (var i = 0; i < cipher.length; i++) {
        final broken = Uint8List.fromList(cipher)..[i] ^= 1;
        expect(
          () => chatMediaGcmDecrypt(key, nonce, broken),
          throwsA(isA<ChatMediaException>()),
        );
      }
      expect(
        () => chatMediaGcmDecrypt(key, nonce, Uint8List(15)),
        throwsA(isA<ChatMediaException>()),
      );
    });
  });

  group('Prüfung beim Empfang', () {
    Future<Uint8List> open(ChatMediaItem item, Uint8List plain) async => decryptChatMedia(
          item,
          chatMediaGcmEncrypt(item.key, item.nonce, plain),
        );

    test('passende Dateien werden geöffnet', () async {
      final image = _jpeg(8, 6);
      expect(await open(await _item(image), image), image);
      final video = _box('ftyp', ascii.encode('isom0000'));
      expect(await open(await _item(video, kind: ChatMediaKind.video), video), video);
    });

    test('Größe, SHA-256, erste Bytes und Bildmaße müssen stimmen', () async {
      final image = _jpeg(8, 6);
      final item = await _item(image);
      final longer = Uint8List.fromList([...image, 0]);
      final other = Uint8List.fromList(image)..[image.length - 3] = 1;
      await expectLater(open(item, longer), throwsA(isA<ChatMediaException>()));
      await expectLater(open(item, other), throwsA(isA<ChatMediaException>()));

      final png = Uint8List.fromList([0x89, 0x50, 0x4e, 0x47, ..._pattern(40)]);
      await expectLater(open(await _item(png), png), throwsA(isA<ChatMediaException>()));
      await expectLater(
        open(await _item(image, kind: ChatMediaKind.video), image),
        throwsA(isA<ChatMediaException>()),
      );
      // Kleine Datei, riesiges Bild.
      final bomb = _jpeg(60000, 60000);
      await expectLater(open(await _item(bomb), bomb), throwsA(isA<ChatMediaException>()));
    });
  });

  group('Nachricht', () {
    Map<String, dynamic> message() =>
        jsonDecode(vectors['message'] as String) as Map<String, dynamic>;
    ChatContent parse(Map<String, dynamic> json) => ChatContent.parse(jsonEncode(json));
    ChatContent withMedia(Map<String, Object?> changes) {
      final json = message();
      ((json['media'] as List).single as Map).addAll(changes);
      return parse(json);
    }

    test('Beispiel aus den Prüfwerten, hin und zurück gleich', () {
      final content = ChatContent.parse(vectors['message'] as String);
      expect(content.text, 'Neue Trage – Halterung');
      expect(content.media!.kind, ChatMediaKind.image);
      expect(content.media!.encryptedSize, 183016);
      expect(ChatContent.encode(content.text, content.media!), vectors['message']);
    });

    test('reiner Text bleibt Text, auch wenn er wie JSON aussieht', () {
      for (final text in ['Hallo', '{', '{kaputt}', '{"a": 1}', '[1]', '']) {
        final content = ChatContent.parse(text);
        expect(content.text, text);
        expect(content.media, isNull);
        expect(content.invalidMedia, isFalse);
      }
    });

    test('jede Abweichung verwirft die Datei', () {
      final bad = <Map<String, Object?>>[
        {'id': '../../me/'},
        {'id': '3F2B8C1E-5A47-4D0E-9B61-0C7D2E9FA318'},
        {'id': null},
        {'kind': 'file'},
        {'mime': 'image/png'},
        {'mime': 'video/mp4'},
        {'size': 0},
        {'size': maxChatImageBytes + 1},
        {'size': '183000'},
        {'size': 1.5},
        {'width': 0},
        {'height': 5000},
        {'duration_ms': 5},
        {'key': 'AAAA'},
        {'key': '${_b64u(Uint8List(32))}='},
        {'nonce': _b64u(Uint8List(16))},
        {'nonce': 7},
        {'sha256': 'abc'},
        {'kind': 'video', 'mime': 'video/mp4'},
        {'kind': 'video', 'mime': 'video/mp4', 'duration_ms': 60000},
        {'kind': 'video', 'mime': 'video/mp4', 'duration_ms': 5, 'size': maxChatVideoBytes + 1},
      ];
      for (final changes in bad) {
        final content = withMedia(changes);
        expect(content.media, isNull, reason: '$changes');
        expect(content.invalidMedia, isTrue, reason: '$changes');
        expect(content.text, 'Neue Trage – Halterung');
      }
      expect(
        withMedia({'kind': 'video', 'mime': 'video/mp4', 'duration_ms': 30000}).media,
        isNotNull,
      );
    });

    test('unbekannte Fassung, keine oder mehrere Dateien werden abgelehnt', () {
      expect(parse(message()..['staffeta'] = 2).invalidMedia, isTrue);
      expect(parse(message()..['media'] = []).invalidMedia, isTrue);
      expect(parse(message()..remove('media')).invalidMedia, isTrue);
      expect(parse(message()..['text'] = 5).text, '');
      final twice = message();
      (twice['media'] as List).add((twice['media'] as List).first);
      expect(parse(twice).invalidMedia, isTrue);
    });
  });

  test('Ortsangaben im MP4 werden gefunden, Bilddaten nicht durchsucht', () {
    final ftyp = _box('ftyp', ascii.encode('isom0000'));
    Uint8List join(List<Uint8List> boxes) =>
        Uint8List.fromList(boxes.expand((box) => box).toList());
    final location = latin1.encode('\u00a9xyz+52.1+7.2/');
    expect(mp4HasLocation(join([ftyp, _box('mdat', location), _box('moov', [0])])), isFalse);
    expect(mp4HasLocation(join([ftyp, _box('moov', _box('udta', location))])), isTrue);
    expect(mp4HasLocation(join([ftyp, _box('moov', _box('loci', [1]))])), isTrue);
    expect(
      mp4HasLocation(
        join([ftyp, _box('moov', ascii.encode('com.apple.quicktime.location.ISO6709'))]),
      ),
      isTrue,
    );
    // Beschädigter Aufbau: vorsichtshalber nicht senden.
    expect(mp4HasLocation(Uint8List.fromList([...ftyp, 0, 0, 0, 200, 1, 2, 3, 4])), isTrue);
  });
}
