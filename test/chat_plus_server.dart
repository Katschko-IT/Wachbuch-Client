/// Attrappe eines Servers ab 0.30 nach ADR-0005, für die Tests des Chats.
library;

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/crypto/e2ee.dart';

const ownPublicJwk = <String, dynamic>{
  'kty': 'EC',
  'crv': 'P-256',
  'x': 'AZQtv9vAQ-cNiNrOIXNMnoltPWutBNOBKBaT-vVGU1M',
  'y': 'X-eE4z_DhcDRcTARZ7-_DM0KtrG4dnc3M9lFEJAJFa0',
};

/// Referenzidentität wie in e2ee_test.dart.
const passphrase = 'geheime-passphrase-123';
const _identity = {
  'ok': true,
  'configured': true,
  'public_jwk': ownPublicJwk,
  'wrapped_private_jwk':
      'Z_A6DPrOotSc9XoK.2knn7KOS4e3ru7xuNnFm9YozNFSAV9_Tbo_tVL6XbfXO5jtM4Ur24t0HTkLgkbRac_OGlq88jRL0ZyUt9vvGIWg7cldxfHMoBjEy_xMobtUkOZt1mt-DTyorZMXokcXeJxgCT3QmDHRCqnAciL2stgeDBBcsM4lsssSV50jxpqiKsMYroRVZp4fYYdtmJFp6Jo5AiP8WL7nTucS0rMfd6UivGwCwcvrIi5jhYUemS7cdTfZEyek5SdOzned1NOHibY76-fchIcac',
  'kdf_salt': 'XNHX0iGeLdemhxsc1uG_jw',
  'kdf_iterations': 600000,
};

final Map<String, dynamic> ownPrivateJwk = E2ee.unlockIdentity(
  wrappedPrivateJwk: _identity['wrapped_private_jwk']! as String,
  kdfSalt: _identity['kdf_salt']! as String,
  kdfIterations: 600000,
  passphrase: passphrase,
);

/// Basispunkt der Kurve und sein Doppeltes: gültige fremde Schlüssel.
const alexJwk = <String, dynamic>{
  'kty': 'EC',
  'crv': 'P-256',
  'x': 'axfR8uEsQkf4vOblY6RA8ncDfYEt6zOg9KE5RdiYwpY',
  'y': 'T-NC4v4af5uO5-tKfA-eFivOM1drMV7Oy7ZAaDe_UfU',
};
const maraJwk = <String, dynamic>{
  'kty': 'EC',
  'crv': 'P-256',
  'x': 'fPJ7GI0DT36KUjgDBLUaw8CJaeJ38hs1pgtI_EdmmXg',
  'y': 'B3dVENuO0EApPZrGn3Qw27p9reY86YIpngS3nSJ4c9E',
};

class ChatPlusServer {
  ChatPlusServer({this.chatPlus = true});

  bool chatPlus;
  bool online = true;

  /// Antwort auf das nächste Senden statt der Annahme.
  int? refuseSend;

  /// Annehmen, aber die Antwort geht verloren.
  bool loseAnswer = false;

  /// Fehlercode je Aufruf (`GET chat/state/`), bis der Test ihn entfernt.
  final fail = <String, int>{};

  /// Dasselbe für Verläufe mit `?before=`.
  int? failOlder;

  String kdfSalt = _identity['kdf_salt']! as String;

  /// Wache der Person laut `/me/`.
  int station = 7;

  /// Schlüssel je Person; 1 ist man selbst.
  final keys = <int, Map<String, dynamic>>{1: ownPublicJwk, 2: alexJwk};
  final messages = <Map<String, dynamic>>[];
  final _byClientId = <String, int>{};
  final requests = <String>[];
  final sent = <Map<String, dynamic>>[];
  final read = <int>[];
  final posted = <String, Map<String, dynamic>>{};
  int _next = 1;

  /// Übersicht; ohne Eintrag kennt der Server keine Unterhaltung.
  final overview = <Map<String, dynamic>>[];

  /// Eigene Antworten für das Schlüsselpaket (ADR-0006).
  Future<http.Response> Function(http.Request request)? identityServer;

  /// Bleibt stehen, bis der Test die Antwort freigibt.
  Future<void>? holdSend;

  int count(String request) => requests.where((r) => r == request).length;

  WachbuchApi api() => WachbuchApi(
        baseUrl: 'https://wache.example.org',
        token: 'wb_test',
        client: MockClient(_answer),
      );

  /// Nachricht von Alex, lesbar für einen selbst.
  int receive(String text, {int? replyTo}) => _store(
        {
          ...E2ee.encryptForRecipients(text, [
            {'user_id': 1, 'public_jwk': ownPublicJwk},
          ]),
          'reply_to': replyTo,
        },
        author: 2,
      );

  int _store(Map<String, dynamic> payload, {required int author}) {
    final id = _next++;
    messages.add({
      'id': id,
      'author_id': author,
      'author_name': author == 1 ? 'Ich' : 'Alex',
      'is_own': author == 1,
      'is_encrypted': true,
      'created_at': '2026-12-24T10:00:00+00:00',
      'ciphertext': payload['ciphertext'],
      'nonce': payload['nonce'],
      'wrap': (payload['key_wraps'] as Map)['1'],
      'reply_to': payload['reply_to'],
    });
    return id;
  }

  Future<http.Response> _answer(http.Request request) async {
    if (!online) throw http.ClientException('offline');
    final path = request.url.path.replaceFirst('/api/v1/', '');
    requests.add('${request.method} $path');
    http.Response json(Object body, [int status = 200]) =>
        http.Response.bytes(utf8.encode(jsonEncode(body)), status);
    final failed = fail['${request.method} $path'] ??
        (request.url.queryParameters.containsKey('before') ? failOlder : null);
    if (failed != null) {
      return json({'ok': false, 'error': {'message': 'Fehler $failed'}}, failed);
    }
    final body = request.method == 'POST'
        ? jsonDecode(request.body) as Map<String, dynamic>
        : const <String, dynamic>{};
    final members = [
      for (final MapEntry(:key, :value) in keys.entries)
        {'user_id': key, 'label': 'P$key', 'has_keys': true, 'public_jwk': value},
    ];
    if (path == 'me/') {
      return json({
        'ok': true,
        'user': {'id': 1, 'username': 'ich'},
        'membership': {
          'role': 'member',
          'station': {
            'id': station,
            'modules': {'chat': true, if (chatPlus) 'chat_plus': true},
          },
        },
      });
    }
    if (path == 'chat/identity/' && identityServer != null) {
      return identityServer!(request);
    }
    if (path == 'chat/identity/') {
      return json({..._identity, 'kdf_salt': kdfSalt});
    }
    if (path == 'chat/keys/') return json({'ok': true, 'members': members});
    if (path == 'chat/state/' && chatPlus) {
      return json({
        'ok': true,
        'cursor': jsonEncode([for (final m in messages) m['id'], '$keys']),
      });
    }
    if (path == 'chat/overview/' && chatPlus) {
      return json({'ok': true, 'results': overview});
    }
    if (path == 'chat/private/') {
      if (request.method == 'POST') return json({'ok': true, 'id': 8});
      return json({
        'ok': true,
        'results': [
          {'id': 8, 'other_id': 2, 'other_name': 'Alex'},
        ],
        'colleagues': [members.last],
      });
    }
    if (!path.startsWith('chat/')) return json({'ok': true, 'results': <Object>[]});
    if (path == 'chat/read/') read.add(body['message_id'] as int);
    if (path == 'chat/delete/') {
      messages.removeWhere((m) => m['id'] == body['message_id']);
    }
    if (const ['read', 'delete', 'report', 'block'].any((a) => path == 'chat/$a/')) {
      posted[path] = body;
      return json({'ok': true});
    }
    if (request.method == 'POST') {
      await holdSend;
      final refused = refuseSend;
      refuseSend = null;
      if (refused != null) {
        return json({
          'ok': false,
          'error': {'code': 'x', 'message': 'Abgelehnt.'},
        }, refused);
      }
      final wraps = (body['key_wraps'] as Map).keys.toSet();
      if (wraps.length != keys.length || !keys.keys.every((k) => wraps.contains('$k'))) {
        return json({'ok': false, 'error': {'message': 'Empfänger fehlen.'}}, 422);
      }
      final clientId = body['client_id'] as String?;
      var id = clientId == null ? null : _byClientId[clientId];
      final replyTo = body['reply_to'];
      if (id == null && replyTo != null && !messages.any((m) => m['id'] == replyTo)) {
        return json({'ok': false, 'error': {'message': 'Bezug fehlt.'}}, 422);
      }
      sent.add(body);
      if (id == null) {
        id = _store(body, author: 1);
        if (clientId != null) _byClientId[clientId] = id;
      }
      if (loseAnswer) {
        loseAnswer = false;
        throw http.ClientException('abgerissen');
      }
      return json({'ok': true, 'id': id}, 201);
    }
    final before = int.tryParse(request.url.queryParameters['before'] ?? '');
    final older = [
      for (final m in messages)
        if (before == null || (m['id'] as int) < before) m,
    ];
    final page = older.length > 80 ? older.sublist(older.length - 80) : older;
    return json({
      'ok': true,
      'results': page,
      if (chatPlus) 'has_more': older.length > page.length,
      if (path.startsWith('chat/private/')) ...{
        'other': {'id': 2, 'name': 'Alex'},
        'peer_keys': members,
      },
      if (path.startsWith('chat/groups/')) ...{
        'id': 3,
        'name': 'Tour',
        'is_manager': false,
        'members': members,
      },
    });
  }
}
