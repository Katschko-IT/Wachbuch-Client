/// Eine Unterhaltung: Wachenchat, Einzelchat oder Gruppe. Nur hier steht, worin
/// sich die drei beim Laden und Senden unterscheiden.
library;

import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/crypto/e2ee.dart';
import 'package:wachbuch_mobile/crypto/recipient_check.dart';
import 'package:wachbuch_mobile/models/chat.dart';
import 'package:wachbuch_mobile/state/crypto_session.dart';

enum _Kind { station, private, group }

/// Grund, warum in einem Einzelchat nichts gesendet werden darf.
enum ChatBlocker { participants, noKey, ownKey }

/// Verlauf und Beteiligte, wie der Server sie zuletzt genannt hat.
class ChatRoomData {
  const ChatRoomData({required this.members, required this.page, this.otherId});

  final List<ChatMemberKey> members;
  final ChatPage page;

  /// Nur im Einzelchat: die andere Person laut Server.
  final int? otherId;
}

class ChatRoom {
  const ChatRoom.station()
      : _kind = _Kind.station,
        id = 0,
        otherId = null;

  /// [otherId] ist die Person, die in der Übersicht gewählt wurde. Nur an sie
  /// (und an einen selbst) wird verschlüsselt.
  const ChatRoom.private(this.id, {required int this.otherId})
      : _kind = _Kind.private;

  const ChatRoom.group(this.id)
      : _kind = _Kind.group,
        otherId = null;

  /// Gegenstück zu [toJson]; `null` bei unbekannten Angaben.
  static ChatRoom? fromJson(Map<String, dynamic> json) {
    final scope = json['scope'];
    if (scope == 'station') return const ChatRoom.station();
    final parts = scope is String ? scope.split(':') : const <String>[];
    final id = parts.length == 2 ? int.tryParse(parts[1]) : null;
    if (id == null) return null;
    if (parts[0] == 'group') return ChatRoom.group(id);
    final other = json['other_id'];
    return parts[0] == 'private' && other is int
        ? ChatRoom.private(id, otherId: other)
        : null;
  }

  Map<String, dynamic> toJson() => {'scope': scope, 'other_id': ?otherId};

  final _Kind _kind;
  final int id;
  final int? otherId;

  bool get isPrivate => _kind == _Kind.private;

  String get scope => switch (_kind) {
        _Kind.station => 'station',
        _Kind.private => 'private:$id',
        _Kind.group => 'group:$id',
      };

  /// Adresse auf dem Server, wie sie in Push-Meldungen steht.
  String get path => switch (_kind) {
        _Kind.station => '/chat/',
        _Kind.private => '/chat/privat/$id/',
        _Kind.group => '/chat/gruppe/$id/',
      };

  RecipientChecker checker(WachbuchApi api, CryptoSession session) =>
      RecipientChecker(api, session: session, room: isPrivate ? null : scope);

  Future<ChatRoomData> load(WachbuchApi api) async {
    switch (_kind) {
      case _Kind.station:
        final members = await api.chatMemberKeys();
        return ChatRoomData(members: members, page: await api.stationChat());
      case _Kind.private:
        final thread = await api.privateThread(id);
        return ChatRoomData(
          members: thread.peerKeys,
          page: ChatPage(messages: thread.messages, hasMore: thread.hasMore),
          otherId: thread.otherId,
        );
      case _Kind.group:
        final thread = await api.groupThread(id);
        return ChatRoomData(
          members: thread.members,
          page: ChatPage(messages: thread.messages, hasMore: thread.hasMore),
        );
    }
  }

  Future<ChatPage> loadBefore(WachbuchApi api, int messageId) async {
    switch (_kind) {
      case _Kind.station:
        return api.stationChat(before: messageId);
      case _Kind.private:
        final thread = await api.privateThread(id, before: messageId);
        return ChatPage(messages: thread.messages, hasMore: thread.hasMore);
      case _Kind.group:
        final thread = await api.groupThread(id, before: messageId);
        return ChatPage(messages: thread.messages, hasMore: thread.hasMore);
    }
  }

  /// Der Server liefert die Schlüssel. Deshalb müssen es im Einzelchat genau
  /// die gewählte Person und man selbst sein, und der eigene Schlüssel muss zum
  /// entsperrten privaten Schlüssel passen.
  ChatBlocker? blocker(ChatRoomData data, String? ownFingerprint) {
    if (!isPrivate) return null;
    final other = data.members.where((key) => key.userId == otherId);
    final own = data.members.where((key) => key.userId != otherId);
    if (data.otherId != otherId || other.length != 1 || own.length != 1) {
      return ChatBlocker.participants;
    }
    if (!other.single.hasKeys) return ChatBlocker.noKey;
    if (ownFingerprint == null ||
        validatedKeyFingerprint(own.single.publicJwk) != ownFingerprint) {
      return ChatBlocker.ownKey;
    }
    return null;
  }

  /// Einziger Weg zum Server: prüft die Empfänger (ADR-0004), verschlüsselt und
  /// sendet. Wirft [RecipientCheckException], solange etwas zu prüfen ist.
  /// [beforeSend] sieht das Fertige unmittelbar vorher und hält es mit einer
  /// Ausnahme an.
  Future<void> send(
    WachbuchApi api,
    RecipientChecker checker,
    ChatRoomData data,
    String text, {
    List<String> mediaIds = const [],
    String? clientId,
    int? replyTo,
    void Function(Map<String, dynamic> payload)? beforeSend,
  }) async {
    final own = ownFingerprintFromPrivate(checker.session.privateJwk);
    if (own == null || blocker(data, own) != null) {
      throw const RecipientCheckException();
    }
    final payload = {
      ...await checker.encrypt(text, data.members),
      if (mediaIds.isNotEmpty) 'media_ids': mediaIds,
      'client_id': ?clientId,
      'reply_to': ?replyTo,
    };
    if (isPrivate) {
      // Ein ungültiger Schlüssel wird beim Verschlüsseln übersprungen. Hier
      // müssen aber beide Beteiligten die Nachricht lesen können.
      final wraps = (payload['key_wraps'] as Map).keys.toSet();
      final expected = {for (final key in data.members) '${key.userId}'};
      if (wraps.length != expected.length || !wraps.containsAll(expected)) {
        throw const E2eeException('Nicht für beide Beteiligten lesbar.');
      }
    }
    // Während der Prüfung gesperrt oder abgemeldet: nichts mehr senden.
    if (api.sessionEnded || !checker.session.isUnlocked) {
      throw const E2eeException('Chat ist gesperrt.');
    }
    beforeSend?.call(payload);
    switch (_kind) {
      case _Kind.station:
        await api.sendStationChat(payload);
      case _Kind.private:
        await api.sendPrivateMessage(id, payload);
      case _Kind.group:
        await api.sendGroupMessage(id, payload);
    }
  }
}
