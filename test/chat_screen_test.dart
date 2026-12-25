import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/crypto/e2ee.dart';
import 'package:wachbuch_mobile/models/chat.dart';
import 'package:wachbuch_mobile/screens/chat_screen.dart';
import 'package:wachbuch_mobile/state/crypto_session.dart';
import 'package:wachbuch_mobile/state/verified_keys_store.dart';

import 'test_localization.dart';

// Reference identity vector (same scheme as the web/server; see e2ee_test.dart).
const String _passphrase = 'geheime-passphrase-123';
const String _wrappedPrivateJwk =
    'Z_A6DPrOotSc9XoK.2knn7KOS4e3ru7xuNnFm9YozNFSAV9_Tbo_tVL6XbfXO5jtM4Ur24t0HTkLgkbRac_OGlq88jRL0ZyUt9vvGIWg7cldxfHMoBjEy_xMobtUkOZt1mt-DTyorZMXokcXeJxgCT3QmDHRCqnAciL2stgeDBBcsM4lsssSV50jxpqiKsMYroRVZp4fYYdtmJFp6Jo5AiP8WL7nTucS0rMfd6UivGwCwcvrIi5jhYUemS7cdTfZEyek5SdOzned1NOHibY76-fchIcac';
const String _kdfSalt = 'XNHX0iGeLdemhxsc1uG_jw';

/// Gültiger, aber anderer P-256-Schlüssel (Basispunkt G der Kurve).
const Map<String, dynamic> _otherJwk = {
  'kty': 'EC',
  'crv': 'P-256',
  'x': 'axfR8uEsQkf4vOblY6RA8ncDfYEt6zOg9KE5RdiYwpY',
  'y': 'T-NC4v4af5uO5-tKfA-eFivOM1drMV7Oy7ZAaDe_UfU',
};

/// Vom Server angenommen, aber keine gültige Koordinate.
final Map<String, dynamic> _brokenJwk = {
  'kty': 'EC',
  'crv': 'P-256',
  'x': '_' * 43,
  'y': '_' * 43,
};

class _FakeChatApi extends WachbuchApi {
  _FakeChatApi() : super(baseUrl: 'https://wache.example.org', token: 'wb_test');

  int sendCount = 0;
  Map<String, dynamic>? lastPayload;
  List<ChatMemberKey> colleagues = const [];

  @override
  Future<Map<String, dynamic>> me() async => {
        'user': {'id': 1, 'username': 'ich'},
      };

  @override
  Future<Map<String, dynamic>> chatIdentity() async => {
        'ok': true,
        'configured': true,
        'wrapped_private_jwk': _wrappedPrivateJwk,
        'kdf_salt': _kdfSalt,
        'kdf_iterations': 600000,
      };

  @override
  Future<List<ChatMemberKey>> chatMemberKeys() async => [
        const ChatMemberKey(
          userId: 1,
          label: 'Ich',
          hasKeys: true,
          publicJwk: {
            'kty': 'EC',
            'crv': 'P-256',
            'x': 'AZQtv9vAQ-cNiNrOIXNMnoltPWutBNOBKBaT-vVGU1M',
            'y': 'X-eE4z_DhcDRcTARZ7-_DM0KtrG4dnc3M9lFEJAJFa0',
          },
        ),
        ...colleagues,
      ];

  @override
  Future<ChatPage> stationChat({int? before}) async => const ChatPage(
        messages: [
          ChatFeedItem(
            id: 1,
            authorId: 2,
            authorName: 'Alex',
            isOwn: false,
            isEncrypted: false,
            legacyBody: 'Hallo Team',
          ),
        ],
      );

  @override
  Future<void> sendStationChat(Map<String, dynamic> payload) async {
    sendCount++;
    lastPayload = payload;
  }
}

/// Die Schlüsselableitung läuft in einem Isolate: echte Zeit statt Testuhr,
/// bis die Ladeanzeige verschwunden ist.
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

/// Gehört zum öffentlichen Schlüssel, den der Server für „Ich“ nennt.
final Map<String, dynamic> _ownPrivateJwk = E2ee.unlockIdentity(
  wrappedPrivateJwk: _wrappedPrivateJwk,
  kdfSalt: _kdfSalt,
  kdfIterations: 600000,
  passphrase: _passphrase,
);

ChatMemberKey _alex(Map<String, dynamic> jwk) =>
    ChatMemberKey(userId: 2, label: 'Alex', hasKeys: true, publicJwk: jwk);

Future<void> _openAndSend(WidgetTester tester, _FakeChatApi api) async {
  final session = CryptoSession()..unlockWith(_ownPrivateJwk);
  await tester.pumpWidget(
    localizedApp(home: ChatScreen(api: api, session: session)),
  );
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).first, 'Neue Nachricht');
  await tester.tap(find.byIcon(Icons.send));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('unlocks with passphrase, shows messages and sends', (tester) async {
    final api = _FakeChatApi();
    await tester.pumpWidget(
      localizedApp(home: ChatScreen(api: api, session: CryptoSession())),
    );
    await tester.pumpAndSettle();

    // Locked state prompts for the passphrase.
    expect(find.text('Chat entsperren'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, _passphrase);
    await tester.tap(find.text('Entsperren'));
    await _waitForKeys(tester);

    // Feed becomes visible after unlocking.
    expect(find.text('Hallo Team'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Neue Nachricht');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pumpAndSettle();

    expect(api.sendCount, 1);
  });

  testWidgets('wrong passphrase shows an error', (tester) async {
    final api = _FakeChatApi();
    await tester.pumpWidget(
      localizedApp(home: ChatScreen(api: api, session: CryptoSession())),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'falsch');
    await tester.tap(find.text('Entsperren'));
    await _waitForKeys(tester);

    expect(find.textContaining('Falsche Passphrase'), findsOneWidget);
  });

  testWidgets('Entsperren zeigt sofort eine Ladeanzeige', (tester) async {
    await tester.pumpWidget(
      localizedApp(home: ChatScreen(api: _FakeChatApi(), session: CryptoSession())),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, _passphrase);
    await tester.tap(find.text('Entsperren'));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await _waitForKeys(tester);
    expect(find.text('Hallo Team'), findsOneWidget);
  });

  testWidgets('ungültiger Schlüssel nimmt nur die betroffene Person aus',
      (tester) async {
    final api = _FakeChatApi()..colleagues = [_alex(_brokenJwk)];
    await _openAndSend(tester, api);

    expect(api.sendCount, 1);
    expect((api.lastPayload!['key_wraps'] as Map).keys, ['1']);
    expect(
      find.text('Ungültiger Schlüssel, erhält keine Nachrichten: Alex'),
      findsOneWidget,
    );
  });

  testWidgets('ausgetauschter bestätigter Schlüssel hält den Versand an',
      (tester) async {
    await VerifiedKeysStore(accountKey: '1')
        .markVerified('https://wache.example.org', 2, 'alter-fingerabdruck');
    final api = _FakeChatApi()..colleagues = [_alex(_otherJwk)];
    await _openAndSend(tester, api);

    expect(api.sendCount, 0);
    expect(
      find.textContaining('Schlüssel von Alex hat sich geändert'),
      findsOneWidget,
    );
    // Der Text bleibt erhalten, die Prüfung ist direkt erreichbar.
    expect(find.text('Neue Nachricht'), findsOneWidget);
    expect(find.byIcon(Icons.verified_user_outlined), findsOneWidget);

    // Nach erneuter Prüfung wird wieder gesendet.
    await VerifiedKeysStore(accountKey: '1').markVerified(
      'https://wache.example.org',
      2,
      validatedKeyFingerprint(_otherJwk)!,
    );
    await tester.tap(find.byIcon(Icons.send));
    await tester.pumpAndSettle();
    expect(api.sendCount, 1);
    expect((api.lastPayload!['key_wraps'] as Map).keys, ['1', '2']);
  });
}
