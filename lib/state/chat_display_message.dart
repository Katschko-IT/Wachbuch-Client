import 'dart:isolate';

import 'package:wachbuch_mobile/crypto/chat_media.dart';
import 'package:wachbuch_mobile/crypto/e2ee.dart';
import 'package:wachbuch_mobile/models/chat.dart';

/// Lokal entschlüsselte Nachricht. Lebt nur im Speicher der geöffneten Seite.
class ChatDisplayMessage {
  const ChatDisplayMessage._(this.item, this._lazy);

  final ChatFeedItem item;
  final _LazyContent _lazy;

  /// `null`, wenn die Nachricht nicht lesbar ist. Entschlüsselt erst beim ersten
  /// Zugriff: Auf Handys dauert das je Nachricht viele Millisekunden.
  ChatContent? get content => _lazy.value;

  /// Bereitet [items] zum Anzeigen vor. Unveränderte Nachrichten aus [previous]
  /// werden übernommen, damit die regelmäßige Aktualisierung nicht jedes Mal
  /// den ganzen Verlauf neu entschlüsselt.
  static List<ChatDisplayMessage> decryptAll(
    List<ChatFeedItem> items,
    Map<String, dynamic> privateJwk,
    List<ChatDisplayMessage> previous,
  ) {
    final known = {for (final message in previous) message.item.id: message};
    return [
      for (final item in items)
        ChatDisplayMessage._(
          item,
          _sameEnvelope(known[item.id]?.item, item)
              ? known[item.id]!._lazy
              : _LazyContent(item, privateJwk),
        ),
    ];
  }

  /// Entschlüsselt neben der Oberfläche vor, neueste zuerst, damit beim Blättern
  /// nichts ruckelt. Hört auf, sobald [wanted] `false` liefert.
  static Future<void> openInBackground(
    List<ChatDisplayMessage> messages,
    Map<String, dynamic> privateJwk,
    bool Function() wanted,
  ) async {
    const portion = 20;
    final closed = [
      for (final message in messages.reversed)
        if (!message._lazy.isOpen && message.item.isEncrypted && message.item.readable)
          message._lazy,
    ];
    // Für wenige Nachrichten lohnt sich kein eigener Isolate.
    if (closed.length < portion) return;
    for (var start = 0; start < closed.length && wanted(); start += portion) {
      final part = closed.skip(start).take(portion).toList();
      final texts = await _decryptPortion(
        [for (final lazy in part) lazy._item.toEnvelope()],
        privateJwk,
      );
      if (!wanted()) return;
      for (final (index, lazy) in part.indexed) {
        lazy._openWith(texts[index]);
      }
    }
  }

  static Future<List<String?>> _decryptPortion(
    List<Map<String, dynamic>> envelopes,
    Map<String, dynamic> privateJwk,
  ) {
    final jwk = Map<String, dynamic>.of(privateJwk);
    return Isolate.run(() => [
          for (final envelope in envelopes) _plaintext(envelope, jwk),
        ]);
  }

  static String? _plaintext(Map<String, dynamic> envelope, Map<String, dynamic> jwk) {
    try {
      return E2ee.decryptEnvelope(envelope, jwk);
    } on Object {
      return null;
    }
  }

  static bool _sameEnvelope(ChatFeedItem? a, ChatFeedItem b) =>
      a != null &&
      a.isEncrypted == b.isEncrypted &&
      a.ciphertext == b.ciphertext &&
      a.nonce == b.nonce &&
      a.legacyBody == b.legacyBody &&
      (a.wrap == null) == (b.wrap == null);
}

class _LazyContent {
  _LazyContent(this._item, this._privateJwk);

  final ChatFeedItem _item;
  Map<String, dynamic>? _privateJwk;
  ChatContent? _value;

  bool get isOpen => _privateJwk == null;

  ChatContent? get value {
    final privateJwk = _privateJwk;
    if (privateJwk != null) {
      _openWith(
        _item.readable
            ? ChatDisplayMessage._plaintext(_item.toEnvelope(), privateJwk)
            : null,
      );
    }
    return _value;
  }

  void _openWith(String? plain) {
    if (isOpen) return;
    _privateJwk = null;
    if (plain == null) return;
    // Dateien nur aus verschlüsselten Nachrichten: Unverschlüsseltes könnte
    // auch der Server geschrieben haben.
    _value = _item.isEncrypted ? ChatContent.parse(plain) : ChatContent(plain);
  }
}
