import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/models/chat.dart';
import 'package:wachbuch_mobile/screens/groups_screen.dart';
import 'package:wachbuch_mobile/state/crypto_session.dart';
import 'package:wachbuch_mobile/state/verified_keys_store.dart';

import 'test_localization.dart';

// Recipient identity from the interop vector (see e2ee_test.dart).
const Map<String, dynamic> _privateJwk = {
  'kty': 'EC',
  'crv': 'P-256',
  'x': 'AZQtv9vAQ-cNiNrOIXNMnoltPWutBNOBKBaT-vVGU1M',
  'y': 'X-eE4z_DhcDRcTARZ7-_DM0KtrG4dnc3M9lFEJAJFa0',
  'd': 'iDvAFh2kA0hYX7FJk7scKjwJkLatZBpd1u8Au-0t_pQ',
};
const Map<String, dynamic> _publicJwk = {
  'kty': 'EC',
  'crv': 'P-256',
  'x': 'AZQtv9vAQ-cNiNrOIXNMnoltPWutBNOBKBaT-vVGU1M',
  'y': 'X-eE4z_DhcDRcTARZ7-_DM0KtrG4dnc3M9lFEJAJFa0',
};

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

class _FakeGroupsApi extends WachbuchApi {
  _FakeGroupsApi() : super(baseUrl: 'https://wache.example.org', token: 'wb_test');

  int sendCount = 0;
  Map<String, dynamic>? lastPayload;
  List<ChatMemberKey> colleagues = const [];

  @override
  Future<Map<String, dynamic>> me() async => {
        'user': {'id': 1, 'username': 'ich'},
      };

  @override
  Future<List<ChatGroupSummary>> chatGroups() async => const [
        ChatGroupSummary(id: 5, name: 'Frühschicht', memberCount: 2),
      ];

  @override
  Future<GroupThreadData> groupThread(int id, {int? before}) async => GroupThreadData(
        id: id,
        name: 'Frühschicht',
        isManager: true,
        members: [
          const ChatMemberKey(userId: 1, label: 'Ich', hasKeys: true, publicJwk: _publicJwk),
          ...colleagues,
        ],
        messages: const [
          ChatFeedItem(
            id: 1,
            authorId: 2,
            authorName: 'Alex',
            isOwn: false,
            isEncrypted: false,
            legacyBody: 'Moin Gruppe',
          ),
        ],
      );

  @override
  Future<void> sendGroupMessage(int id, Map<String, dynamic> payload) async {
    sendCount++;
    lastPayload = payload;
  }
}

Future<void> _openAndSend(WidgetTester tester, _FakeGroupsApi api) async {
  final session = CryptoSession()..unlockWith(Map<String, dynamic>.from(_privateJwk));
  await tester.pumpWidget(
    localizedApp(
      home: GroupThreadScreen(
        api: api,
        groupId: 5,
        title: 'Frühschicht',
        session: session,
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).first, 'Antwort');
  await tester.tap(find.byIcon(Icons.send));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('lists groups', (tester) async {
    await tester.pumpWidget(
      localizedApp(home: GroupsScreen(api: _FakeGroupsApi(), session: CryptoSession())),
    );
    await tester.pumpAndSettle();
    expect(find.text('Frühschicht'), findsOneWidget);
  });

  testWidgets('opens a group thread and sends a message when unlocked', (tester) async {
    final api = _FakeGroupsApi();
    final session = CryptoSession()..unlockWith(Map<String, dynamic>.from(_privateJwk));
    await tester.pumpWidget(
      localizedApp(
        home: GroupThreadScreen(
          api: api,
          groupId: 5,
          title: 'Frühschicht',
          session: session,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Moin Gruppe'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Antwort');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pumpAndSettle();

    expect(api.sendCount, 1);
  });

  testWidgets('ungültiger Schlüssel legt die Gruppe nicht lahm', (tester) async {
    final api = _FakeGroupsApi()
      ..colleagues = [
        ChatMemberKey(userId: 2, label: 'Alex', hasKeys: true, publicJwk: _brokenJwk),
      ];
    await _openAndSend(tester, api);

    expect(api.sendCount, 1);
    expect((api.lastPayload!['key_wraps'] as Map).keys, ['1']);
    expect(find.textContaining('erhält keine Nachrichten: Alex'), findsOneWidget);
  });

  testWidgets('Gruppe sendet nicht an einen ausgetauschten bestätigten Schlüssel',
      (tester) async {
    await VerifiedKeysStore(accountKey: '1')
        .markVerified('https://wache.example.org', 2, 'alter-fingerabdruck');
    final api = _FakeGroupsApi()
      ..colleagues = const [
        ChatMemberKey(userId: 2, label: 'Alex', hasKeys: true, publicJwk: _otherJwk),
      ];
    await _openAndSend(tester, api);

    expect(api.sendCount, 0);
    expect(
      find.textContaining('Schlüssel von Alex hat sich geändert'),
      findsOneWidget,
    );
  });
}
