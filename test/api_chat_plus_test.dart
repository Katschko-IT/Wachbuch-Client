import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wachbuch_mobile/api/client.dart';

import 'chat_plus_server.dart';

/// Vertrag: docs/adr/0005-chat-schneller-und-bequemer.md im Server-Repo.
void main() {
  late http.Request last;
  WachbuchApi answering(Object body, [int status = 200]) => WachbuchApi(
        baseUrl: 'https://wache.example.org',
        token: 'wb_test',
        client: MockClient((request) async {
          last = request;
          return http.Response(jsonEncode(body), status);
        }),
      );

  test('chat_plus kommt aus /me/ und fehlt bei Server 0.29', () async {
    final neu = ChatPlusServer().api();
    expect(neu.chatPlusEnabled, isFalse);
    await neu.me();
    expect(neu.chatPlusEnabled, isTrue);
    final alt = ChatPlusServer(chatPlus: false).api();
    await alt.me();
    expect(alt.chatPlusEnabled, isFalse);
  });

  test('Stand: scope in der Abfrage, cursor in der Antwort', () async {
    expect(await answering({'ok': true, 'cursor': 'abc'}).chatState('private:4'), 'abc');
    expect(last.url.path, '/api/v1/chat/state/');
    expect(last.url.queryParameters, {'scope': 'private:4'});
    await expectLater(
      answering({'ok': true}).chatState('station'),
      throwsA(isA<ApiException>()),
    );
  });

  test('Übersicht', () async {
    final rows = await answering({
      'ok': true,
      'results': [
        {
          'scope': 'private:4',
          'title': 'Alex',
          'updated_at': '2026-12-24T10:00:00+00:00',
          'unread': 99,
          'blocked': true,
          'last_message': {'id': 9, 'is_encrypted': true, 'ciphertext': 'c', 'nonce': 'n'},
        },
        {'scope': 'station', 'title': 'Wachenchat', 'unread': 0, 'last_message': null},
      ],
    }).chatOverview();
    expect(last.url.path, '/api/v1/chat/overview/');
    expect(rows.first.scope, 'private:4');
    expect(rows.first.unread, 99);
    expect(rows.first.blocked, isTrue);
    expect(rows.first.lastMessage!.id, 9);
    expect(rows.last.lastMessage, isNull);
    expect(rows.last.blocked, isFalse);
  });

  test('ältere Nachrichten mit before, has_more und reply_to', () async {
    final body = {
      'ok': true,
      'has_more': true,
      'results': [
        {'id': 3, 'is_encrypted': true, 'reply_to': 2},
      ],
    };
    final page = await answering(body).stationChat(before: 10);
    expect('${last.url}', endsWith('/api/v1/chat/?before=10'));
    expect(page.hasMore, isTrue);
    expect(page.messages.single.replyTo, 2);
    expect((await answering(body).privateThread(4, before: 10)).hasMore, isTrue);
    expect('${last.url}', endsWith('/api/v1/chat/private/4/?before=10'));
    expect((await answering(body).groupThread(5, before: 10)).hasMore, isTrue);
    expect('${last.url}', endsWith('/api/v1/chat/groups/5/?before=10'));
  });

  test('Lesestand, Löschen, Melden und Sperren', () async {
    Future<void> check(
      Future<void> Function(WachbuchApi api) call,
      String path,
      Map<String, Object> body,
    ) async {
      await call(answering({'ok': true}));
      expect(last.method, 'POST');
      expect(last.url.path, '/api/v1/chat/$path/');
      expect(jsonDecode(last.body), body);
    }

    await check((api) => api.markChatRead('station', 5), 'read',
        {'scope': 'station', 'message_id': 5});
    await check((api) => api.deleteChatMessage('group:3', 5), 'delete',
        {'scope': 'group:3', 'message_id': 5});
    await check(
      (api) => api.reportChatMessage('station', 5, reason: 'spam', text: 'Wortlaut'),
      'report',
      {'scope': 'station', 'message_id': 5, 'reason': 'spam', 'text': 'Wortlaut'},
    );
    await check((api) => api.setChatBlocked(2, blocked: true), 'block',
        {'user_id': 2, 'blocked': true});
  });
}
