import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/crypto/e2ee.dart';
import 'package:wachbuch_mobile/crypto/recipient_check.dart';
import 'package:wachbuch_mobile/models/chat.dart';
import 'package:wachbuch_mobile/screens/chat_passphrase_sheet.dart';
import 'package:wachbuch_mobile/state/crypto_session.dart';
import 'package:wachbuch_mobile/ui/chat_widgets.dart';

import 'test_localization.dart';

const _oldPassphrase = 'alt';
const _newPassphrase = 'gelber Bagger fährt nachts';

class _Api extends WachbuchApi {
  _Api(this.identity, {this.extra = const {}, this.refuse}) : super(baseUrl: 'https://wache.example.org', token: 'wb_test');
  final E2eeIdentity identity;
  final Map<String, dynamic> extra;
  final int? refuse;
  Map<String, dynamic>? sent;

  @override
  Future<Map<String, dynamic>> me() async => {
        'user': {'id': 1, 'username': 'mara', 'first_name': 'Mara'},
      };

  @override
  Future<Map<String, dynamic>> chatIdentity() async => {
        'configured': true,
        'wrapped_private_jwk': identity.wrappedPrivateJwk,
        'kdf_salt': identity.kdfSalt,
        'kdf_iterations': identity.kdfIterations,
        ...extra,
      };

  @override
  Future<void> registerChatIdentity({
    required Map<String, dynamic> publicJwk,
    required String wrappedPrivateJwk,
    required String kdfSalt,
    required int kdfIterations,
    required String kdf,
    bool replace = false,
    bool rewrap = false,
    String? expectedSalt,
    String? currentPassword,
  }) async {
    sent = {
      'jwk': publicJwk,
      'wrapped': wrappedPrivateJwk,
      'salt': kdfSalt,
      'rewrap': rewrap,
      'password': currentPassword,
      'kdf': kdf,
      'iterations': kdfIterations,
      'expected': expectedSalt,
    };
    if (refuse != null) throw ApiException(refuse!, 'Vom Server');
  }
}

void main() {
  late E2eeIdentity me, alex, stranger;
  setUpAll(() {
    me = E2ee.generateIdentity(_oldPassphrase);
    alex = E2ee.generateIdentity('b');
    stranger = E2ee.generateIdentity('c');
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('Passphrase ändern behält den Schlüssel', (tester) async {
    tester.view.physicalSize = const Size(1000, 2400);
    addTearDown(tester.view.reset);
    final api = _Api(me);
    await tester.pumpWidget(localizedApp(
      home: Scaffold(body: ChatPassphraseSheet(api: api, session: CryptoSession())),
    ));
    final fields = find.byType(TextField);
    final button = find.widgetWithText(FilledButton, 'Passphrase ändern');
    await tester.enterText(fields.at(0), _oldPassphrase);
    await tester.enterText(fields.at(1), 'Mara Mara Mara Mara');
    await tester.enterText(fields.at(2), 'anmeldung');
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(api.sent, isNull);
    expect(find.textContaining('nicht deinen Namen'), findsOneWidget);

    await tester.enterText(fields.at(1), _newPassphrase);
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    for (var i = 0; i < 600 && api.sent == null; i++) {
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    }
    expect(api.sent!['jwk'], me.publicJwk);
    expect(api.sent!['rewrap'], isTrue);
    expect(api.sent!['password'], 'anmeldung');
    expect(api.sent!['kdf'], kdfPbkdf2);
    expect(api.sent!['expected'], me.kdfSalt);
    expect(
      E2ee.unlockIdentity(
        wrappedPrivateJwk: api.sent!['wrapped'] as String,
        kdfSalt: api.sent!['salt'] as String,
        kdfIterations: 600000,
        passphrase: _newPassphrase,
      )['d'],
      me.privateJwk['d'],
    );
    expect('${api.sent}', isNot(contains(_newPassphrase)));
  });

  for (final (name, extra, refuse, text) in [
    ('409 heißt: nichts gespeichert', {'kdf_new': kdfPbkdf2}, 409, 'gerade anderswo geändert'),
    ('403 bei falschem Anmelde-Passwort', {'kdf_new': kdfPbkdf2}, 403, 'Vom Server'),
    ('unbekanntes Verfahren', {'kdf': 'argon3-neu'}, null, 'App aktualisieren'),
  ]) {
    testWidgets('Passphrase ändern: $name', (tester) async {
      tester.view.physicalSize = const Size(1000, 2400);
      addTearDown(tester.view.reset);
      final api = _Api(me, extra: extra, refuse: refuse);
      await tester.pumpWidget(localizedApp(
        home: Scaffold(body: ChatPassphraseSheet(api: api, session: CryptoSession())),
      ));
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), _oldPassphrase);
      await tester.enterText(fields.at(1), _newPassphrase);
      await tester.enterText(fields.at(2), 'anmeldung');
      final button = find.widgetWithText(FilledButton, 'Passphrase ändern');
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      final message = find.textContaining(text);
      for (var i = 0; i < 600 && message.evaluate().isEmpty; i++) {
        await tester.pump();
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      }
      expect(message, findsOneWidget);
      expect(find.textContaining('Passphrase geändert'), findsNothing);
      if (refuse == null) {
        expect(api.sent, isNull);
      } else {
        // Argon2id, sobald der Server `kdf_new` überhaupt nennt.
        expect(api.sent!['kdf'], kdfArgon2id);
        expect(api.sent!['iterations'], 3);
        // Daran erkennt der Server das bewusste Ändern: Er prüft das Passwort.
        expect(api.sent!['password'], 'anmeldung');
      }
    });
  }

  testWidgets('Hinweise: neue Person, geänderter Schlüssel und Empfänger',
      (tester) async {
    ChatMemberKey key(int id, String name, E2eeIdentity identity) =>
        ChatMemberKey(userId: id, label: name, hasKeys: true, publicJwk: identity.publicJwk);
    final checker = RecipientChecker(
      _Api(me),
      session: CryptoSession()..unlockWith(me.privateJwk),
      room: 'group:5',
    );
    await checker.check([key(1, 'Mara', me), key(2, 'Alex', alex)]);
    final members = [key(1, 'Mara', me), key(2, 'Alex', stranger), key(3, 'Neu', alex)];
    Future<void> show() async {
      final check = await checker.check(members);
      await tester.pumpWidget(localizedApp(
        home: Scaffold(
          body: Column(children: [
            ChatNotices(
              error: null,
              keyCheck: check,
              checker: checker,
              members: members,
              onDecided: () async {},
            ),
            ChatRecipientLine(keyCheck: check),
          ]),
        ),
      ));
      await tester.pumpAndSettle();
    }

    await show();
    expect(find.textContaining('Neu dabei: Neu.'), findsOneWidget);
    expect(find.text('Geht an: Alex, Neu'), findsOneWidget);
    await tester.tap(find.text('Ohne Vergleich verwenden'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gesehen, weiterschreiben'));
    await tester.pumpAndSettle();
    await show();
    expect((await checker.check(members)).blocked, isFalse);
    expect(find.textContaining('noch nicht verglichen: Alex'), findsOneWidget);
  });

  testWidgets('Einzelchat nennt eine noch nicht verglichene Nummer', (tester) async {
    ChatMemberKey key(int id, String name, E2eeIdentity identity) =>
        ChatMemberKey(userId: id, label: name, hasKeys: true, publicJwk: identity.publicJwk);
    final checker = RecipientChecker(
      _Api(me),
      session: CryptoSession()..unlockWith(me.privateJwk),
    );
    final members = [key(1, 'Mara', me), key(2, 'Alex', alex)];
    final hint = find.textContaining('Sicherheitsnummer noch nicht verglichen: Alex.');
    Future<void> show() async {
      await tester.pumpWidget(localizedApp(
        home: Scaffold(
          body: Column(children: [
            ChatNotices(
              error: null,
              keyCheck: await checker.check(members),
              checker: checker,
              members: members,
              onDecided: () async {},
              nameUncompared: true,
            ),
          ]),
        ),
      ));
      await tester.pumpAndSettle();
    }

    await show();
    expect(hint, findsOneWidget);
    final weak = find.textContaining('leicht zu erraten');
    expect(weak, findsNothing);
    checker.session.unlockWith(me.privateJwk, weakPassphrase: true);
    await show();
    expect(weak, findsOneWidget);
    checker.session.weakPassphrase = false; // Passphrase geändert
    await show();
    expect(weak, findsNothing);
    await checker.confirm(ChangedKey(
      members.last,
      validatedKeyFingerprint(alex.publicJwk)!,
      wasConfirmed: false,
    ));
    await show();
    expect(hint, findsNothing);
  });
}
