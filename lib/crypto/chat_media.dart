/// Dateien im Chat: Format und Verschlüsselung nach ADR-0003 des Servers
/// (`docs/adr/0003-chat-medien-und-push.md`).
///
/// * Datei: AES-256-GCM, je Datei neuer Schlüssel (32 Byte) und neue Nonce
///   (12 Byte), AAD `staffeta-chat-media-v1`, 16-Byte-Tag am Ende
/// * Nachricht: JSON mit `staffeta: 1`, Text und genau einer Datei; sie geht
///   durch dieselbe Verschlüsselung wie jede andere Nachricht (`e2ee.dart`)
///
/// Prüfwerte für andere Clients: `test/fixtures/chat-media/vectors.json`.
library;

import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' show sha256;
import 'package:pointycastle/export.dart' show AESEngine, KeyParameter;

const String chatMediaAad = 'staffeta-chat-media-v1';
const int chatMediaTagBytes = 16;
const int maxChatImageBytes = 1024 * 1024;
const int maxChatVideoBytes = 8 * 1024 * 1024;

/// Größte Kantenlänge, die ein Gerät noch anzeigt. Gesendet werden 1280 px.
const int maxChatMediaEdge = 4096;
const int maxChatVideoMs = 30000;

/// Die Datei weicht vom Vertrag ab oder wurde verändert; nichts anzeigen.
class ChatMediaException implements Exception {
  const ChatMediaException(this.reason);
  final String reason;
  @override
  String toString() => 'ChatMediaException: $reason';
}

enum ChatMediaKind {
  image('image/jpeg', maxChatImageBytes),
  video('video/mp4', maxChatVideoBytes);

  const ChatMediaKind(this.mime, this.maxBytes);
  final String mime;

  /// Harte Grenze. Beim Senden zählt der Tag mit.
  final int maxBytes;
}

final RegExp _uuid =
    RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$');
final RegExp _sha256Hex = RegExp(r'^[0-9a-f]{64}$');

bool isChatMediaId(Object? value) => value is String && _uuid.hasMatch(value);

/// Beschreibung einer Datei aus einer entschlüsselten Nachricht.
class ChatMediaItem {
  const ChatMediaItem({
    required this.id,
    required this.kind,
    required this.size,
    required this.width,
    required this.height,
    required this.key,
    required this.nonce,
    required this.sha256,
    this.durationMs,
  });

  /// Strenge Prüfung: Jede Abweichung vom Vertrag wirft [ChatMediaException].
  factory ChatMediaItem.fromJson(Object? json) {
    if (json is! Map) throw const ChatMediaException('Eintrag');
    final kind = ChatMediaKind.values.where((k) => k.name == json['kind']).firstOrNull;
    if (kind == null) throw const ChatMediaException('kind');
    if (json['mime'] != kind.mime) throw const ChatMediaException('mime');
    final id = json['id'];
    if (id is! String || !isChatMediaId(id)) throw const ChatMediaException('id');
    final hash = json['sha256'];
    if (hash is! String || !_sha256Hex.hasMatch(hash)) {
      throw const ChatMediaException('sha256');
    }
    final int? duration;
    if (kind == ChatMediaKind.video) {
      // Kleiner Spielraum, weil Ton und Bild selten auf die Millisekunde enden.
      duration = _intIn(json, 'duration_ms', 1, maxChatVideoMs + 1000);
    } else {
      if (json['duration_ms'] != null) throw const ChatMediaException('duration_ms');
      duration = null;
    }
    return ChatMediaItem(
      id: id,
      kind: kind,
      size: _intIn(json, 'size', 1, kind.maxBytes),
      width: _intIn(json, 'width', 1, maxChatMediaEdge),
      height: _intIn(json, 'height', 1, maxChatMediaEdge),
      durationMs: duration,
      key: _bytes(json, 'key', 32),
      nonce: _bytes(json, 'nonce', 12),
      sha256: hash,
    );
  }

  final String id;
  final ChatMediaKind kind;

  /// Größe des Klartexts in Byte.
  final int size;
  final int width;
  final int height;
  final int? durationMs;
  final Uint8List key;
  final Uint8List nonce;
  final String sha256;

  int get encryptedSize => size + chatMediaTagBytes;

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind.name,
        'mime': kind.mime,
        'size': size,
        'width': width,
        'height': height,
        'duration_ms': durationMs,
        'key': _b64u(key),
        'nonce': _b64u(nonce),
        'sha256': sha256,
      };

  static int _intIn(Map json, String field, int min, int max) {
    final value = json[field];
    if (value is! int || value < min || value > max) throw ChatMediaException(field);
    return value;
  }

  static Uint8List _bytes(Map json, String field, int length) {
    final value = json[field];
    if (value is String) {
      try {
        final bytes = base64Url.decode(base64Url.normalize(value));
        // Nur die eine Schreibweise ohne Auffüllzeichen.
        if (bytes.length == length && _b64u(bytes) == value) return bytes;
      } on FormatException {
        // unten
      }
    }
    throw ChatMediaException(field);
  }
}

/// Entschlüsselter Inhalt einer Nachricht: reiner Text oder Text mit Datei.
class ChatContent {
  const ChatContent(this.text, {this.media, this.invalidMedia = false});

  /// Liest den Klartext einer **verschlüsselten** Nachricht. Alles ohne
  /// `staffeta`-Kennung bleibt reiner Text.
  factory ChatContent.parse(String plaintext) {
    if (!plaintext.startsWith('{')) return ChatContent(plaintext);
    final Object? json;
    try {
      json = jsonDecode(plaintext);
    } on FormatException {
      return ChatContent(plaintext);
    }
    if (json is! Map || !json.containsKey('staffeta')) return ChatContent(plaintext);
    final text = json['text'];
    final media = json['media'];
    if (json['staffeta'] == 1 && text is String && media is List && media.length == 1) {
      try {
        return ChatContent(text, media: ChatMediaItem.fromJson(media.single));
      } on ChatMediaException {
        // unten
      }
    }
    return ChatContent(text is String ? text : '', invalidMedia: true);
  }

  final String text;
  final ChatMediaItem? media;

  /// Eine Datei war dabei, entspricht aber nicht dem Vertrag.
  final bool invalidMedia;

  static String encode(String text, ChatMediaItem media) => jsonEncode({
        'staffeta': 1,
        'text': text,
        'media': [media.toJson()],
      });
}

/// Ergebnis der Verschlüsselung einer Datei.
class EncryptedChatMedia {
  const EncryptedChatMedia({
    required this.ciphertext,
    required this.key,
    required this.nonce,
    required this.sha256,
  });

  final Uint8List ciphertext;
  final Uint8List key;
  final Uint8List nonce;
  final String sha256;
}

final Random _random = Random.secure();

Uint8List _randomBytes(int length) =>
    Uint8List.fromList(List.generate(length, (_) => _random.nextInt(256)));

/// Verschlüsselt [plain] mit neuem Schlüssel und neuer Nonce. Läuft im
/// Hintergrund, damit die Oberfläche nicht stockt.
Future<EncryptedChatMedia> encryptChatMedia(Uint8List plain) {
  final key = _randomBytes(32);
  final nonce = _randomBytes(12);
  return Isolate.run(
    () => EncryptedChatMedia(
      ciphertext: chatMediaGcmEncrypt(key, nonce, plain),
      key: key,
      nonce: nonce,
      sha256: sha256.convert(plain).toString(),
    ),
  );
}

/// Entschlüsselt und prüft einen vom Server geladenen Block. Wirft
/// [ChatMediaException], sobald etwas nicht zur Beschreibung passt.
Future<Uint8List> decryptChatMedia(ChatMediaItem item, Uint8List ciphertext) {
  if (ciphertext.length != item.encryptedSize) {
    throw const ChatMediaException('Größe');
  }
  return Isolate.run(() {
    final plain = chatMediaGcmDecrypt(item.key, item.nonce, ciphertext);
    if (sha256.convert(plain).toString() != item.sha256) {
      throw const ChatMediaException('sha256');
    }
    checkChatMediaContent(item.kind, plain, width: item.width, height: item.height);
    return plain;
  });
}

/// Prüft die ersten Bytes und bei Bildern die echten Maße, damit eine kleine
/// Datei kein riesiges Bild im Speicher erzeugt.
void checkChatMediaContent(
  ChatMediaKind kind,
  Uint8List plain, {
  required int width,
  required int height,
}) {
  switch (kind) {
    case ChatMediaKind.image:
      if (jpegSize(plain) != (width, height)) {
        throw const ChatMediaException('kein passendes JPEG');
      }
    case ChatMediaKind.video:
      if (plain.length < 12 || ascii.decode(plain.sublist(4, 8), allowInvalid: true) != 'ftyp') {
        throw const ChatMediaException('kein MP4');
      }
  }
}

/// Breite und Höhe aus dem ersten SOF-Abschnitt; `null`, wenn [bytes] kein
/// JPEG ist.
(int, int)? jpegSize(Uint8List bytes) {
  if (bytes.length < 4 || bytes[0] != 0xff || bytes[1] != 0xd8 || bytes[2] != 0xff) {
    return null;
  }
  var i = 2;
  while (i + 9 < bytes.length && bytes[i] == 0xff) {
    final marker = bytes[i + 1];
    if (marker == 0xff) {
      i++;
      continue;
    }
    final isSof = marker >= 0xc0 &&
        marker <= 0xcf &&
        marker != 0xc4 &&
        marker != 0xc8 &&
        marker != 0xcc;
    if (isSof) {
      return (bytes[i + 7] << 8 | bytes[i + 8], bytes[i + 5] << 8 | bytes[i + 6]);
    }
    final length = bytes[i + 2] << 8 | bytes[i + 3];
    if (length < 2) return null;
    i += 2 + length;
  }
  return null;
}

/// Enthält das MP4 Ortsangaben? Durchsucht alle Abschnitte außer den
/// Bilddaten. Letzte Kontrolle, bevor ein Video das Gerät verlässt.
bool mp4HasLocation(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  var offset = 0;
  while (offset + 8 <= bytes.length) {
    var size = data.getUint32(offset);
    final type = String.fromCharCodes(bytes, offset + 4, offset + 8);
    if (size == 1 && offset + 16 <= bytes.length) {
      size = data.getUint64(offset + 8);
    } else if (size == 0) {
      size = bytes.length - offset;
    }
    if (size < 8 || size > bytes.length - offset) return true; // beschädigt: nicht senden
    if (type != 'mdat') {
      final box = String.fromCharCodes(bytes, offset, offset + size);
      if (box.contains('\u00a9xyz') || box.contains('loci') || box.contains('.location')) {
        return true;
      }
    }
    offset += size;
  }
  return false;
}

String _b64u(List<int> bytes) => base64Url.encode(bytes).replaceAll('=', '');

// --- AES-256-GCM --------------------------------------------------------------
//
// Gleiches Ergebnis wie `GCMBlockCipher` aus pointycastle, dessen GHASH aber für
// 8 MiB schon auf einem PC rund elf Sekunden braucht. AES selbst kommt weiter
// aus pointycastle; hier stehen nur Zählermodus und GHASH mit Tabellen (NIST
// SP 800-38D). Der Test vergleicht beide Wege und unabhängige Prüfwerte.

final Uint8List _aad = ascii.encode(chatMediaAad);

Uint8List chatMediaGcmEncrypt(Uint8List key, Uint8List nonce, Uint8List plain) {
  final out = Uint8List(plain.length + chatMediaTagBytes);
  final gcm = _Gcm(key, nonce)..crypt(plain, plain.length, out);
  out.setRange(plain.length, out.length, gcm.tag(out, plain.length));
  return out;
}

Uint8List chatMediaGcmDecrypt(Uint8List key, Uint8List nonce, Uint8List ciphertext) {
  final length = ciphertext.length - chatMediaTagBytes;
  if (length < 0) throw const ChatMediaException('Größe');
  final gcm = _Gcm(key, nonce);
  final expected = gcm.tag(ciphertext, length);
  var diff = 0;
  for (var i = 0; i < chatMediaTagBytes; i++) {
    diff |= expected[i] ^ ciphertext[length + i];
  }
  // Erst nach gültigem Tag entschlüsseln.
  if (diff != 0) throw const ChatMediaException('verändert');
  final out = Uint8List(length);
  gcm.crypt(ciphertext, length, out);
  return out;
}

class _Gcm {
  _Gcm(Uint8List key, Uint8List nonce) {
    if (key.length != 32 || nonce.length != 12) {
      throw ArgumentError('AES-256-GCM braucht 32 Byte Schlüssel und 12 Byte Nonce.');
    }
    _aes.init(true, KeyParameter(key));
    _counter.setRange(0, 12, nonce);
    final h = Uint8List(16);
    _aes.processBlock(Uint8List(16), 0, h, 0);
    final view = ByteData.sublistView(h);
    var hi = view.getUint64(0);
    var lo = view.getUint64(8);
    // Tabelle: Byte (höchstes Bit = x^0) mal H.
    for (var bit = 0x80; bit > 0; bit >>= 1) {
      _tableHi[bit] = hi;
      _tableLo[bit] = lo;
      final carry = lo & 1;
      lo = (lo >>> 1) | (hi << 63);
      hi = (hi >>> 1) ^ (carry == 0 ? 0 : _poly);
    }
    for (var bit = 2; bit < 256; bit <<= 1) {
      for (var rest = 1; rest < bit; rest++) {
        _tableHi[bit | rest] = _tableHi[bit] ^ _tableHi[rest];
        _tableLo[bit | rest] = _tableLo[bit] ^ _tableLo[rest];
      }
    }
  }

  static const int _poly = 0xe1 << 56;

  /// Reduktion der acht Bits, die beim Schieben um ein Byte herausfallen.
  static final Uint64List _reduce = Uint64List.fromList(
    List.generate(256, (value) {
      var hi = 0;
      var lo = value;
      for (var i = 0; i < 8; i++) {
        final carry = lo & 1;
        lo = lo >>> 1;
        hi = (hi >>> 1) ^ (carry == 0 ? 0 : _poly);
      }
      return hi;
    }),
  );

  final _aes = AESEngine();
  final _counter = Uint8List(16);
  final _tableHi = Uint64List(256);
  final _tableLo = Uint64List(256);
  int _hi = 0;
  int _lo = 0;

  void _keystream(int counter, Uint8List out) {
    ByteData.sublistView(_counter).setUint32(12, counter);
    _aes.processBlock(_counter, 0, out, 0);
  }

  void crypt(Uint8List input, int length, Uint8List out) {
    final stream = Uint8List(16);
    for (var offset = 0, counter = 2; offset < length; offset += 16, counter++) {
      _keystream(counter, stream);
      final n = min(16, length - offset);
      for (var i = 0; i < n; i++) {
        out[offset + i] = input[offset + i] ^ stream[i];
      }
    }
  }

  void _hash(Uint8List data, int length) {
    var hi = _hi;
    var lo = _lo;
    final block = Uint8List(16);
    final view = ByteData.sublistView(block);
    for (var offset = 0; offset < length; offset += 16) {
      final n = min(16, length - offset);
      if (n < 16) block.fillRange(0, 16, 0);
      for (var i = 0; i < n; i++) {
        block[i] = data[offset + i];
      }
      view
        ..setUint64(0, hi ^ view.getUint64(0))
        ..setUint64(8, lo ^ view.getUint64(8));
      hi = 0;
      lo = 0;
      for (var i = 15; i >= 0; i--) {
        final carry = lo & 0xff;
        lo = (lo >>> 8) | (hi << 56);
        hi = (hi >>> 8) ^ _reduce[carry];
        hi ^= _tableHi[block[i]];
        lo ^= _tableLo[block[i]];
      }
    }
    _hi = hi;
    _lo = lo;
  }

  Uint8List tag(Uint8List ciphertext, int length) {
    _hi = 0;
    _lo = 0;
    _hash(_aad, _aad.length);
    _hash(ciphertext, length);
    final lengths = Uint8List(16);
    ByteData.sublistView(lengths)
      ..setUint64(0, _aad.length * 8)
      ..setUint64(8, length * 8);
    _hash(lengths, 16);
    final result = Uint8List(16);
    ByteData.sublistView(result)
      ..setUint64(0, _hi)
      ..setUint64(8, _lo);
    final stream = Uint8List(16);
    _keystream(1, stream);
    for (var i = 0; i < 16; i++) {
      result[i] ^= stream[i];
    }
    return result;
  }
}
