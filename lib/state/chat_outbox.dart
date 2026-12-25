/// Wartende Nachrichten (ADR-0005), nur mit Server ab 0.30: Erst `client_id`
/// macht das Wiederholen sicher, ohne dass etwas doppelt ankommt.
///
/// Auf dem Gerät liegt der Text verschlüsselt mit dem eigenen Schlüssel. Für
/// die Empfänger verschlüsselt [ChatRoom.send] erst beim Senden und prüft sie
/// dabei jedes Mal (ADR-0004).
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/crypto/e2ee.dart';
import 'package:wachbuch_mobile/crypto/recipient_check.dart';
import 'package:wachbuch_mobile/models/chat.dart';
import 'package:wachbuch_mobile/security/secure_storage.dart';
import 'package:wachbuch_mobile/state/chat_history_store.dart';
import 'package:wachbuch_mobile/state/chat_room.dart';
import 'package:wachbuch_mobile/state/crypto_session.dart';

enum PendingState {
  /// Geht von selbst raus, sobald der Server erreichbar ist.
  waiting,
  sending,

  /// Angenommen; verschwindet, sobald der Verlauf neu geladen ist.
  sent,

  /// Hinweis zu Empfängern oder Schlüsseln offen. Weiter nur mit
  /// [ChatOutbox.retry]: Wer erst später mitliest, bekommt nichts von selbst.
  needsCheck,

  /// Vom Server abgelehnt oder nicht zu verschlüsseln.
  failed,
}

/// Die Person gehört inzwischen zu einer anderen Wache.
class _StationChanged implements Exception {
  const _StationChanged();
}

class PendingChatMessage {
  PendingChatMessage._({
    required this.clientId,
    required this.room,
    required this.createdAt,
    required Map<String, dynamic> envelope,
    this.mediaIds = const [],
    this.replyTo,
    this.state = PendingState.waiting,
    this.delayed = false,
    this.replyRefused = false,
    List<String> nonces = const [],
  })  : _envelope = envelope,
        _nonces = [...nonces];

  static PendingChatMessage? _fromJson(Object? json) {
    if (json is! Map || json['envelope'] is! Map) return null;
    final data = Map<String, dynamic>.from(json);
    final room = ChatRoom.fromJson(data);
    final clientId = data['client_id'];
    if (room == null || clientId is! String) return null;
    final media = data['media_ids'];
    final replyTo = data['reply_to'];
    final nonces = data['nonces'];
    return PendingChatMessage._(
      clientId: clientId,
      room: room,
      createdAt: DateTime.tryParse('${data['created_at']}')?.toLocal() ?? DateTime.now(),
      envelope: Map<String, dynamic>.from(data['envelope'] as Map),
      mediaIds: media is List ? media.whereType<String>().toList() : const [],
      replyTo: replyTo is int ? replyTo : null,
      state: switch (data['held']) {
        'check' => PendingState.needsCheck,
        'failed' => PendingState.failed,
        _ => PendingState.waiting,
      },
      delayed: true,
      replyRefused: data['reply_refused'] == true,
      nonces: nonces is List ? nonces.whereType<String>().toList() : const [],
    );
  }

  Map<String, dynamic> _toJson() => {
        ...room.toJson(),
        'client_id': clientId,
        'created_at': createdAt.toUtc().toIso8601String(),
        'envelope': _envelope,
        if (mediaIds.isNotEmpty) 'media_ids': mediaIds,
        'reply_to': ?replyTo,
        if (replyRefused) 'reply_refused': true,
        if (_nonces.isNotEmpty) 'nonces': _nonces,
        if (state == PendingState.needsCheck) 'held': 'check',
        if (state == PendingState.failed) 'held': 'failed',
      };

  final String clientId;
  final ChatRoom room;
  final DateTime createdAt;
  final Map<String, dynamic> _envelope;
  final List<String> mediaIds;
  int? replyTo;
  PendingState state;

  /// Abgelehnt, und die Nachricht hinter [replyTo] ist nicht mehr zu sehen:
  /// [ChatOutbox.retry] sendet ohne Bezug.
  bool replyRefused;

  /// Kennzeichen der letzten Versuche. Daran ist die Nachricht im Verlauf zu
  /// erkennen, wenn die Antwort des Servers verloren ging.
  final List<String> _nonces;

  /// Ein Versuch ist an der Verbindung gescheitert. Vorher genügt die Uhr.
  bool delayed;

  /// Begründung des Servers zu [PendingState.failed], falls bekannt.
  String? error;

  /// Klartext; wirft, wenn er mit einem anderen Schlüssel abgelegt wurde.
  String decrypt(Map<String, dynamic> privateJwk) =>
      E2ee.decryptEnvelope(_envelope, privateJwk);
}

class ChatOutbox extends ChangeNotifier {
  ChatOutbox(this.api, this.session, {FlutterSecureStorage? storage})
      : _storage = storage ?? createWachbuchSecureStorage();

  static final _bySession = Expando<ChatOutbox>();

  /// Eine Warteschlange je angemeldeter Sitzung, über alle Seiten hinweg.
  factory ChatOutbox.of(WachbuchApi api, CryptoSession session) =>
      _bySession[api] ??= ChatOutbox(api, session);

  static const _prefix = 'wachbuch_chat_outbox_';

  /// Pausen nach fehlgeschlagenen Versuchen; die letzte gilt weiter.
  static const retryDelays = [
    Duration(seconds: 5),
    Duration(seconds: 15),
    Duration(minutes: 1),
  ];

  final WachbuchApi api;
  final CryptoSession session;
  final FlutterSecureStorage _storage;

  List<PendingChatMessage> _items = [];
  String? _namespace;
  final _fresh = <String, ChatRoomData>{};
  Future<void>? _running;
  bool _again = false;
  Timer? _timer;
  int _failures = 0;

  Iterable<PendingChatMessage> forRoom(ChatRoom room) =>
      _items.where((item) => item.room.scope == room.scope);

  bool get hasWaiting => _items.any((item) => item.state == PendingState.waiting);

  // Speicherzugriffe nacheinander, damit [clearAll] wirklich das Letzte ist.
  static Future<void>? _storageBusy;

  static Future<T> _serialized<T>(Future<T> Function() action) async {
    final previous = _storageBusy;
    final done = Completer<void>();
    _storageBusy = done.future;
    if (previous != null) await previous;
    try {
      return await action();
    } finally {
      if (identical(_storageBusy, done.future)) _storageBusy = null;
      done.complete();
    }
  }

  /// Lädt, was von einem früheren Lauf der App noch wartet.
  Future<void> restore() async {
    final namespace = chatStorageNamespace(api);
    if (namespace == null || namespace == _namespace) return;
    final raw = await _serialized(() => _storage.read(key: '$_prefix$namespace'));
    if (namespace == _namespace || namespace != chatStorageNamespace(api)) return;
    var items = <PendingChatMessage>[];
    try {
      final decoded = raw == null ? null : jsonDecode(raw);
      if (decoded is List) {
        items = decoded
            .map(PendingChatMessage._fromJson)
            .nonNulls
            .toList();
      }
    } on FormatException {
      // Beschädigt: nichts zu retten.
    }
    _namespace = namespace;
    _items = items;
    if (items.isNotEmpty) notifyListeners();
  }

  Future<void> _save() => _serialized(() async {
        final namespace = _namespace;
        if (namespace == null || namespace != chatStorageNamespace(api)) return;
        final open = [
          for (final item in _items)
            if (item.state != PendingState.sent) item._toJson(),
        ];
        final key = '$_prefix$namespace';
        if (open.isEmpty) {
          await _storage.delete(key: key);
        } else {
          await _storage.write(key: key, value: jsonEncode(open));
        }
      });

  /// Legt [text] ab; danach übernimmt [flush]. Wirft, wenn das Ablegen
  /// scheitert: Dann bleibt der Entwurf beim Aufrufer.
  Future<void> add(
    ChatRoom room,
    String text, {
    List<String> mediaIds = const [],
    int? replyTo,
  }) async {
    if (chatStorageNamespace(api) == null) await api.me();
    await restore();
    final own = ownPublicJwkFromPrivate(session.privateJwk);
    if (own == null || _namespace == null || api.sessionEnded) {
      throw const E2eeException('Chat ist gesperrt.');
    }
    final sealed = E2ee.encryptForRecipients(text, [
      {'user_id': 0, 'public_jwk': own},
    ]);
    final item = PendingChatMessage._(
      clientId: _uuid(),
      room: room,
      createdAt: DateTime.now(),
      envelope: {
        'ciphertext': sealed['ciphertext'],
        'nonce': sealed['nonce'],
        'wrap': (sealed['key_wraps'] as Map)['0'],
      },
      mediaIds: mediaIds,
      replyTo: replyTo,
    );
    _items.add(item);
    try {
      await _save();
    } on Object {
      _items.remove(item);
      rethrow;
    }
    notifyListeners();
  }

  /// Angehaltene Nachricht noch einmal senden. Das entscheidet nur der Mensch.
  Future<void> retry(PendingChatMessage item) async {
    if (item.state != PendingState.needsCheck &&
        item.state != PendingState.failed &&
        item.state != PendingState.waiting) {
      return;
    }
    if (item.replyRefused) item.replyTo = null;
    item
      ..state = PendingState.waiting
      ..replyRefused = false
      ..error = null;
    notifyListeners();
    await _save();
    await flush();
  }

  Future<void> discard(PendingChatMessage item) async {
    if (item.state == PendingState.sending || item.state == PendingState.sent) return;
    _items.remove(item);
    notifyListeners();
    await _save();
  }

  /// Entfernt angenommene Nachrichten ([sent]) und alle, die [history] schon
  /// zeigt, obwohl die Antwort auf das Senden verloren ging.
  void forget(
    ChatRoom room,
    Iterable<PendingChatMessage> sent,
    List<ChatFeedItem> history,
  ) {
    final arrived = {
      for (final item in history)
        if (item.isOwn) item.nonce,
    };
    final gone = {
      ...sent,
      ...forRoom(room).where((item) => item._nonces.any(arrived.contains)),
    };
    if (gone.isEmpty) return;
    _items.removeWhere(gone.contains);
    notifyListeners();
    // Bleibt eine liegen, verhindert `client_id` ein Doppel.
    unawaited(_save().catchError((_) {}));
  }

  /// Sendet alles Wartende. [data] erspart das erneute Laden von [room]; es
  /// muss gerade vom Server gekommen sein.
  Future<void> flush([ChatRoom? room, ChatRoomData? data]) {
    if (room != null && data != null) _fresh[room.scope] = data;
    _again = true;
    return _running ??= _run();
  }

  bool get _ready => api.chatPlusEnabled && session.isUnlocked && !api.sessionEnded;

  Future<void> _run() async {
    await null; // Erst nach der Zuweisung in [flush] weiter.
    try {
      await _flushAll();
    } finally {
      _running = null;
    }
  }

  Future<void> _flushAll() async {
    _timer?.cancel();
    _timer = null;
    var reachable = true;
    while (_again && _ready) {
      _again = false;
      try {
        await restore();
      } on Object {
        break; // Schlüsselspeicher gestört: beim nächsten Anlass wieder.
      }
      final scopes = {
        for (final item in _items)
          if (item.state == PendingState.waiting) item.room.scope: item.room,
      };
      for (final room in scopes.values) {
        reachable = await _flushRoom(room) && reachable;
      }
      _fresh.clear();
    }
    _failures = reachable ? 0 : _failures + 1;
    if (!reachable && hasWaiting && _ready) {
      final delay = retryDelays[min(_failures, retryDelays.length) - 1];
      _timer = Timer(delay, () => unawaited(flush()));
    }
  }

  /// `false`, wenn der Server gerade nicht antwortet.
  Future<bool> _flushRoom(ChatRoom room) async {
    final namespace = _namespace;
    var checker = room.checker(api, session);
    var data = _fresh.remove(room.scope);
    for (final item in forRoom(room).toList()) {
      // Inzwischen verworfen?
      if (item.state != PendingState.waiting || !_items.contains(item)) continue;
      if (!_ready) return true;
      final privateJwk = session.privateJwk!;
      var reachable = true;
      _set(item, PendingState.sending);
      try {
        final text = item.decrypt(privateJwk);
        for (var fresh = false;; fresh = true) {
          if (data == null) {
            data = await room.load(api);
            // Fragt das Konto nach dem Laden neu ab: Gehören die Schlüssel zu
            // einer anderen Wache, fällt das vor dem Senden auf.
            checker = room.checker(api, session);
          }
          try {
            await item.room.send(
              api,
              checker,
              data,
              text,
              mediaIds: item.mediaIds,
              clientId: item.clientId,
              replyTo: item.replyTo,
              beforeSend: (payload) {
                if (chatStorageNamespace(api) != namespace) {
                  throw const _StationChanged();
                }
                item._nonces.add(payload['nonce'] as String);
                if (item._nonces.length > 10) item._nonces.removeAt(0);
              },
            );
            break;
          } on ApiException catch (error) {
            // Etwa ein neues Mitglied: einmal mit den neuen Schlüsseln. Die
            // Prüfung hält an, falls jemand Neues mitlesen könnte.
            if (error.statusCode != 422) rethrow;
            if (fresh) {
              final target = item.replyTo;
              item.replyRefused = target != null &&
                  !data.page.messages.any((message) => message.id == target);
              rethrow;
            }
            data = null;
          }
        }
        _set(item, PendingState.sent);
      } on RecipientCheckException {
        _set(item, PendingState.needsCheck);
      } on _StationChanged {
        // Bleibt für die alte Wache liegen; weiter mit denen der neuen.
        _set(item, PendingState.waiting);
        return _again = true;
      } on ApiException catch (error) {
        if (isTemporary(error)) {
          item.delayed = true;
          reachable = false;
          _set(item, PendingState.waiting);
        } else {
          item.error = error.message;
          _set(item, PendingState.failed);
        }
      } on Object {
        // Gesperrt oder abgemeldet ist kein Fehler der Nachricht.
        _set(item, _ready ? PendingState.failed : PendingState.waiting);
      }
      try {
        await _save();
      } on Object {
        // Bleibt sie liegen, verhindert `client_id` ein Doppel.
      }
      if (!reachable) return false;
    }
    return true;
  }

  void _set(PendingChatMessage item, PendingState state) {
    item.state = state;
    notifyListeners();
  }

  /// Verbindung, Überlast oder fremde Antwort (WLAN-Anmeldeseite): später
  /// erneut. Alles andere ist eine Entscheidung des Servers.
  static bool isTemporary(ApiException error) {
    final status = error.statusCode;
    return status < 400 ||
        status == 401 ||
        status == 408 ||
        status == 429 ||
        (status >= 500 && status != 501);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Beim Abmelden: die Warteschlangen aller Sitzungen löschen.
  static Future<void> clearAll({FlutterSecureStorage? storage}) =>
      _serialized(() async {
        final store = storage ?? createWachbuchSecureStorage();
        final keys = (await store.readAll()).keys.where((key) => key.startsWith(_prefix));
        for (final key in keys.toList()) {
          await store.delete(key: key);
        }
      });

  static String _uuid() {
    final random = Random.secure();
    final bytes = List.generate(16, (_) => random.nextInt(256));
    bytes[6] = bytes[6] & 0x0f | 0x40;
    bytes[8] = bytes[8] & 0x3f | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return [
      hex.substring(0, 8),
      hex.substring(8, 12),
      hex.substring(12, 16),
      hex.substring(16, 20),
      hex.substring(20),
    ].join('-');
  }
}
