import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/crypto/e2ee.dart';
import 'package:wachbuch_mobile/crypto/recipient_check.dart';
import 'package:wachbuch_mobile/models/chat.dart';
import 'package:wachbuch_mobile/state/crypto_session.dart';
import 'package:wachbuch_mobile/state/seen_keys_store.dart';
import 'package:wachbuch_mobile/state/verified_keys_store.dart';

const _server = 'https://wache.example.org';

class _Api extends WachbuchApi {
  _Api({this.userId = 1, super.baseUrl = _server}) : super(token: 'wb_test');
  final int userId;

  @override
  Future<Map<String, dynamic>> me() async => {
        'user': {'id': userId, 'username': 'ich'},
      };
}

void main() {
  late E2eeIdentity me, alex, stranger;

  setUpAll(() {
    me = E2ee.generateIdentity('a');
    alex = E2ee.generateIdentity('b');
    stranger = E2ee.generateIdentity('c');
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  ChatMemberKey key(int id, String name, E2eeIdentity identity) => ChatMemberKey(
        userId: id,
        label: name,
        hasKeys: true,
        publicJwk: identity.publicJwk,
      );

  RecipientChecker checker({
    _Api? api,
    String? room = 'group:5',
    E2eeIdentity? identity,
  }) =>
      RecipientChecker(
        api ?? _Api(),
        session: CryptoSession()..unlockWith((identity ?? me).privateJwk),
        room: room,
      );

  test('merkt sich den ersten Schlüssel und sperrt nach einem Austausch', () async {
    final before = [key(1, 'Ich', me), key(2, 'Alex', alex)];
    final after = [key(1, 'Ich', me), key(2, 'Alex', stranger)];
    expect((await checker().check(before)).blocked, isFalse);
    expect((await checker().encrypt('x', before))['key_wraps'], hasLength(2));

    // Neue Seite, gleiches Gerät: Der Austausch fällt auf, nichts wird verschlüsselt.
    final check = await checker().check(after);
    expect(check.changed.single.wasConfirmed, isFalse);
    await expectLater(
      checker().encrypt('x', after),
      throwsA(isA<RecipientCheckException>()),
    );

    await checker().accept(check.changed.single);
    final accepted = await checker().check(after);
    expect(accepted.blocked, isFalse);
    expect(accepted.replaced, ['Alex']);
    // Auch der alte Schlüssel ist jetzt eine Änderung.
    expect((await checker().check(before)).blocked, isTrue);
  });

  test('bestätigter Schlüssel braucht eine neue Bestätigung', () async {
    await VerifiedKeysStore(accountKey: '1')
        .markVerified(_server, 2, validatedKeyFingerprint(alex.publicJwk)!);
    final after = [key(1, 'Ich', me), key(2, 'Alex', stranger)];
    final changed = (await checker().check(after)).changed.single;
    expect(changed.wasConfirmed, isTrue);
    await expectLater(checker().accept(changed), throwsStateError);
    await checker().confirm(changed);
    final confirmed = await checker().check(after);
    expect(confirmed.blocked, isFalse);
    expect(confirmed.replaced, isEmpty);
  });

  test('neue Person sperrt, bis man sie gesehen hat', () async {
    final two = [key(1, 'Ich', me), key(2, 'Alex', alex)];
    final three = [...two, key(3, 'Neu', stranger)];
    expect((await checker().check(two)).added, isEmpty);
    expect((await checker().check(three)).added.single.label, 'Neu');
    await expectLater(
      checker().encrypt('x', three),
      throwsA(isA<RecipientCheckException>()),
    );
    await checker().welcome(three);
    expect((await checker().check(three)).blocked, isFalse);
    // Wer geht und zurückkommt, ist wieder neu.
    await checker().check(two);
    expect((await checker().check(three)).added.single.label, 'Neu');
  });

  test('fremder eigener Schlüssel vom Server sperrt und fällt beim Entsperren auf',
      () async {
    final good = [key(1, 'Ich', me), key(2, 'Alex', alex)];
    expect(await checker().ownKeyDiffers({'public_jwk': stranger.publicJwk}), isFalse);
    await checker().check(good);
    expect(await checker().ownKeyDiffers({'public_jwk': me.publicJwk}), isFalse);
    expect(await checker().ownKeyDiffers({'public_jwk': stranger.publicJwk}), isTrue);
    expect(await checker().ownKeyDiffers({'configured': false}), isTrue);

    final bad = [key(1, 'Ich', stranger), key(2, 'Alex', alex)];
    expect((await checker().check(bad)).ownMismatch, isTrue);
    await expectLater(
      checker().encrypt('x', bad),
      throwsA(isA<RecipientCheckException>()),
    );
  });

  test('Gedächtnis ist je Konto und Server getrennt und ohne Namen', () async {
    await checker().check([key(1, 'Ich', me), key(2, 'Alex', alex)]);
    final others = [key(2, 'Alex', stranger)];
    // Ein anderes Konto hat einen anderen eigenen Schlüssel.
    final otherAccount = checker(api: _Api(userId: 9), identity: stranger);
    expect((await otherAccount.check(others)).blocked, isFalse);
    expect(
      (await checker(api: _Api(baseUrl: 'https://andere.example.org')).check(others))
          .blocked,
      isFalse,
    );
    final raw = (await SharedPreferences.getInstance()).getString(SeenKeysStore.storageKey)!;
    expect(raw, isNot(contains('Alex')));
    expect(raw, isNot(contains(me.privateJwk['d'] as String)));
  });

  test('andere Konto-ID vom Server löscht das Gedächtnis nicht', () async {
    await checker().check([key(1, 'Ich', me), key(2, 'Alex', alex)]);
    await VerifiedKeysStore(accountKey: '1')
        .markVerified(_server, 2, validatedKeyFingerprint(alex.publicJwk)!);
    // Der Server behauptet, das Konto sei die 9, und schiebt einen Schlüssel unter.
    final attack = checker(api: _Api(userId: 9), room: null);
    final members = [key(9, 'Ich', me), key(2, 'Alex', stranger)];
    expect((await attack.check(members)).ownMismatch, isTrue);
    await expectLater(
      attack.encrypt('x', members),
      throwsA(isA<RecipientCheckException>()),
    );
  });

  test('wer erst später einen Schlüssel einrichtet, zählt als neuer Leser', () async {
    const without = ChatMemberKey(userId: 3, label: 'Neu', hasKeys: false);
    final two = [key(1, 'Ich', me), key(2, 'Alex', alex)];
    expect((await checker().check([...two, without])).blocked, isFalse);
    final after = [...two, key(3, 'Neu', stranger)];
    expect((await checker().check(after)).added.single.label, 'Neu');
    await expectLater(
      checker().encrypt('x', after),
      throwsA(isA<RecipientCheckException>()),
    );
  });

  test('zweiter Eintrag für das eigene Konto sperrt', () async {
    final members = [key(1, 'Ich', me), key(2, 'Alex', alex), key(1, 'Ich', stranger)];
    expect((await checker().check(members)).blocked, isTrue);
    expect((await checker().check(members.reversed.toList())).blocked, isTrue);
  });

  test('neue Passphrase umschließt denselben Schlüssel', () async {
    final old = E2ee.wrapIdentity(me.privateJwk, 'alte passphrase');
    final next = await E2ee.rewrapIdentityInBackground(
      bundle: {
        'wrapped_private_jwk': old.wrappedPrivateJwk,
        'kdf_salt': old.kdfSalt,
        'kdf_iterations': old.kdfIterations,
      },
      oldPassphrase: 'alte passphrase',
      newPassphrase: 'neue passphrase',
    );
    expect(next.publicJwk, me.publicJwk);
    expect(next.kdfSalt, isNot(old.kdfSalt));
    final envelope = E2ee.encryptForRecipients('alt', [
      {'user_id': 1, 'public_jwk': me.publicJwk},
    ]);
    final unlocked = E2ee.unlockIdentity(
      wrappedPrivateJwk: next.wrappedPrivateJwk,
      kdfSalt: next.kdfSalt,
      kdfIterations: next.kdfIterations,
      passphrase: 'neue passphrase',
    );
    expect(
      E2ee.decryptEnvelope(
        {...envelope, 'is_encrypted': true, 'wrap': envelope['key_wraps']['1']},
        unlocked,
      ),
      'alt',
    );
  });
}
