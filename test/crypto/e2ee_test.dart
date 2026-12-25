import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pointycastle/export.dart' show Argon2BytesGenerator, Argon2Parameters;
import 'package:wachbuch_mobile/crypto/e2ee.dart';

/// Interop vector produced by the reference implementation of the web/server
/// scheme (Python `cryptography`, identical primitives to `app.js`). The Dart
/// implementation must consume these exact bytes. See scripts/crypto_ref.py in
/// the server repo for how the vector is generated.
const Map<String, dynamic> _recipientPrivateJwk = {
  'kty': 'EC',
  'crv': 'P-256',
  'x': 'AZQtv9vAQ-cNiNrOIXNMnoltPWutBNOBKBaT-vVGU1M',
  'y': 'X-eE4z_DhcDRcTARZ7-_DM0KtrG4dnc3M9lFEJAJFa0',
  'd': 'iDvAFh2kA0hYX7FJk7scKjwJkLatZBpd1u8Au-0t_pQ',
};

const Map<String, dynamic> _vectorEnvelope = {
  'ciphertext': 'V8woNRaGoX-0Ckc5NgQFROTV9HZtZtfp70Rwanu5AxwvWiE96JIQ',
  'nonce': '-4j6osdcu5FG29dP',
  'wrap': {
    'epk': {
      'kty': 'EC',
      'crv': 'P-256',
      'x': 'kCK-K01UKiieaRjWIkWE_LC5brbDJoPi_Y6-mZpfmoI',
      'y': 'RhXTxpSNGAHhP8Eo8x6wU82HgHDWiAw564-_XbNRr6E',
    },
    'wrapped_key':
        'W764t3Ib-bLeL_7l.OmkgAYmJa1QtPQyhhZUzzCUTCXRjZxai-WLiDX6S0x-686I-x6OaE1ui7u9rG-ZL',
  },
  'is_encrypted': true,
};

const String _vectorPlaintext = 'Hallo Wache - E2EE Test';
const String _vectorPassphrase = 'geheime-passphrase-123';
const String _vectorWrappedPrivateJwk =
    'Z_A6DPrOotSc9XoK.2knn7KOS4e3ru7xuNnFm9YozNFSAV9_Tbo_tVL6XbfXO5jtM4Ur24t0HTkLgkbRac_OGlq88jRL0ZyUt9vvGIWg7cldxfHMoBjEy_xMobtUkOZt1mt-DTyorZMXokcXeJxgCT3QmDHRCqnAciL2stgeDBBcsM4lsssSV50jxpqiKsMYroRVZp4fYYdtmJFp6Jo5AiP8WL7nTucS0rMfd6UivGwCwcvrIi5jhYUemS7cdTfZEyek5SdOzned1NOHibY76-fchIcac';
const String _vectorKdfSalt = 'XNHX0iGeLdemhxsc1uG_jw';
const int _vectorKdfIterations = 600000;

void main() {
  group('E2ee interop with the web/server scheme', () {

  test('keyFingerprint matches server algorithm (R-020 interop)', () {
    // Reference vector computed with the server implementation
    // core/messaging.py key_fingerprint over the canonical form crv|x|y.
    const jwk = {
      'kty': 'EC',
      'crv': 'P-256',
      'x': 'AZQtv9vAQ-cNiNrOIXNMnoltPWutBNOBKBaT-vVGU1M',
      'y': 'X-eE4z_DhcDRcTARZ7-_DM0KtrG4dnc3M9lFEJAJFa0',
    };
    const expected = '9ec5edaf 05c3d6e7 04c48669 4fada691';
    expect(keyFingerprint(jwk), expected);
    expect(keyFingerprint(null), isNull);
    expect(keyFingerprint({'kty': 'EC', 'crv': 'P-256'}), isNull);
  });
    test('decrypts a reference envelope produced by the Python/JS scheme', () {
      final plaintext = E2ee.decryptEnvelope(
        Map<String, dynamic>.from(_vectorEnvelope),
        Map<String, dynamic>.from(_recipientPrivateJwk),
      );
      expect(plaintext, _vectorPlaintext);
    });

    test('unlocks a reference passphrase-wrapped private key', () {
      final privateJwk = E2ee.unlockIdentity(
        wrappedPrivateJwk: _vectorWrappedPrivateJwk,
        kdfSalt: _vectorKdfSalt,
        kdfIterations: _vectorKdfIterations,
        passphrase: _vectorPassphrase,
      );
      expect(privateJwk['d'], _recipientPrivateJwk['d']);
      expect(privateJwk['x'], _recipientPrivateJwk['x']);
      expect(privateJwk['y'], _recipientPrivateJwk['y']);
    });

    test('unlock with a wrong passphrase throws', () {
      expect(
        () => E2ee.unlockIdentity(
          wrappedPrivateJwk: _vectorWrappedPrivateJwk,
          kdfSalt: _vectorKdfSalt,
          kdfIterations: _vectorKdfIterations,
          passphrase: 'falsch',
        ),
        throwsA(isA<E2eeException>()),
      );
    });
  });

  group('Argon2id (ADR-0006)', () {
    String hex(Uint8List bytes) =>
        [for (final b in bytes) b.toRadixString(16).padLeft(2, '0')].join();

    test('RFC 9106, Abschnitt 5.3', () {
      Uint8List fill(int length, int value) =>
          Uint8List(length)..fillRange(0, length, value);
      final argon2 = Argon2BytesGenerator()
        ..init(Argon2Parameters(
          Argon2Parameters.ARGON2_id,
          fill(16, 2),
          desiredKeyLength: 32,
          secret: fill(8, 3),
          additional: fill(12, 4),
          iterations: 3,
          memory: 32,
          lanes: 4,
          version: Argon2Parameters.ARGON2_VERSION_13,
        ));
      expect(
        hex(argon2.process(fill(32, 1))),
        '0d640df58d78766c08c037a34a8b53c9d01ef0452d75b65eb52520e96b01e659',
      );
    });

    // Derselbe Prüfwert steht im Server-Repo; übereinstimmend aus
    // @noble/hashes 2.5.1, pointycastle 4.0.0 und der C-Referenz (argon2-cffi).
    test('gemeinsamer Prüfwert mit Web und Server', () {
      expect(
        hex(E2ee.deriveKek(
          kdf: 'argon2id-m65536-t3-p4',
          iterations: 3,
          passphrase: 'korrekt pferd batterie',
          salt: Uint8List(16)..fillRange(0, 16, 7),
        )),
        '385de689510bf26ea78b1af495726ea2513031efacb9083ce11614ff86138a27',
      );
    });

    test('unbekannte Namen und fremde Werte: keine Berechnung', () {
      Uint8List derive(String? kdf, int iterations) => E2ee.deriveKek(
            kdf: kdf,
            iterations: iterations,
            passphrase: 'x',
            salt: Uint8List(16),
          );
      final watch = Stopwatch()..start();
      for (final kdf in ['', 'argon2id', 'argon2id-m4194304-t3-p4', 'scrypt']) {
        expect(() => derive(kdf, 3), throwsA(isA<E2eeUnsupportedKdfException>()));
      }
      for (final (kdf, iterations) in [
        (kdfArgon2id, 4),
        (kdfArgon2id, 600000),
        (kdfPbkdf2, 0),
        (null, 1 << 40),
      ]) {
        expect(
          () => derive(kdf, iterations),
          throwsA(allOf(isA<E2eeException>(), isNot(isA<E2eeUnsupportedKdfException>()))),
        );
      }
      expect(watch.elapsedMilliseconds, lessThan(500));
    });

    test('Verfahren für neue Umschläge', () {
      expect(E2ee.newKdf({}), kdfPbkdf2);
      expect(E2ee.newKdf({'kdf_new': kdfPbkdf2}), kdfArgon2id);
      expect(E2ee.newKdf({'kdf_new': kdfArgon2id}), kdfArgon2id);
      expect(E2ee.newKdf({'kdf': kdfArgon2id}), kdfArgon2id);
      expect(E2ee.needsKdfUpgrade({}), isFalse);
      expect(E2ee.needsKdfUpgrade({'kdf_new': kdfArgon2id}), isTrue);
      expect(E2ee.needsKdfUpgrade({'kdf': kdfPbkdf2, 'kdf_new': kdfPbkdf2}), isTrue);
      expect(E2ee.needsKdfUpgrade({'kdf': kdfArgon2id, 'kdf_new': kdfArgon2id}), isFalse);
      expect(E2ee.needsKdfUpgrade({'kdf': 'neu', 'kdf_new': 'neu'}), isFalse);
    });
  });

  group('E2ee round-trip', () {
    test('generateIdentity -> encrypt -> decrypt recovers the plaintext', () {
      final identity = E2ee.generateIdentity('meine-passphrase');
      const message = 'Übergabe: RTW 1 einsatzklar 🚑';
      final payload = E2ee.encryptForRecipients(message, [
        {'user_id': 7, 'public_jwk': identity.publicJwk},
      ]);
      final envelope = {
        'is_encrypted': true,
        'ciphertext': payload['ciphertext'],
        'nonce': payload['nonce'],
        'wrap': (payload['key_wraps'] as Map)['7'],
      };
      final recovered = E2ee.decryptEnvelope(envelope, identity.privateJwk);
      expect(recovered, message);
    });

    test('Ableitung im Hintergrund blockiert den aufrufenden Isolate nicht',
        () async {
      var ticks = 0;
      final timer = Timer.periodic(
        const Duration(milliseconds: 5),
        (_) => ticks++,
      );
      addTearDown(timer.cancel);
      final identity = await E2ee.generateIdentityInBackground('pw-123456');
      expect(ticks, greaterThan(3));

      final unlocked = await E2ee.unlockIdentityInBackground(
        wrappedPrivateJwk: identity.wrappedPrivateJwk,
        kdfSalt: identity.kdfSalt,
        kdfIterations: identity.kdfIterations,
        passphrase: 'pw-123456',
      );
      expect(unlocked['d'], identity.privateJwk['d']);
      await expectLater(
        E2ee.unlockIdentityInBackground(
          wrappedPrivateJwk: identity.wrappedPrivateJwk,
          kdfSalt: identity.kdfSalt,
          kdfIterations: identity.kdfIterations,
          passphrase: 'falsch',
        ),
        throwsA(isA<E2eeException>()),
      );
      // Drei volle Ableitungen: Unter Last reichen 30 Sekunden nicht.
    }, timeout: const Timeout(Duration(minutes: 3)));

    test('unlock after generateIdentity yields a usable private key', () {
      final identity = E2ee.generateIdentity('pw-123456');
      final unlocked = E2ee.unlockIdentity(
        wrappedPrivateJwk: identity.wrappedPrivateJwk,
        kdfSalt: identity.kdfSalt,
        kdfIterations: identity.kdfIterations,
        passphrase: 'pw-123456',
      );
      expect(unlocked['d'], identity.privateJwk['d']);
    });

    test('encrypts for multiple recipients, each can decrypt', () {
      final alex = E2ee.generateIdentity('a');
      final mara = E2ee.generateIdentity('b');
      const message = 'Gruppeninfo';
      final payload = E2ee.encryptForRecipients(message, [
        {'user_id': 1, 'public_jwk': alex.publicJwk},
        {'user_id': 2, 'public_jwk': mara.publicJwk},
      ]);
      final wraps = payload['key_wraps'] as Map;
      expect(wraps.keys.toSet(), {'1', '2'});
      for (final entry in [
        [alex, '1'],
        [mara, '2'],
      ]) {
        final identity = entry[0] as E2eeIdentity;
        final envelope = {
          'is_encrypted': true,
          'ciphertext': payload['ciphertext'],
          'nonce': payload['nonce'],
          'wrap': wraps[entry[1]],
        };
        expect(E2ee.decryptEnvelope(envelope, identity.privateJwk), message);
      }
    });

    test('legacy plaintext envelope returns its body', () {
      final plain = E2ee.decryptEnvelope(
        {'is_encrypted': false, 'legacy_body': 'alter Klartext'},
        Map<String, dynamic>.from(_recipientPrivateJwk),
      );
      expect(plain, 'alter Klartext');
    });
  });

  test('writes a Dart-produced envelope for the Python cross-check', () {
    const message = 'Dart erzeugt, Referenz liest';
    final payload = E2ee.encryptForRecipients(message, [
      {'user_id': 1, 'public_jwk': Map<String, dynamic>.from(_recipientPrivateJwk)},
    ]);
    final envelope = {
      'is_encrypted': true,
      'ciphertext': payload['ciphertext'],
      'nonce': payload['nonce'],
      'wrap': (payload['key_wraps'] as Map)['1'],
    };
    final outPath = Platform.environment['DART_ENVELOPE_OUT'] ?? '/tmp/dart_envelope.json';
    File(outPath).writeAsStringSync(jsonEncode({
      'plaintext': message,
      'envelope': envelope,
      'private_jwk': _recipientPrivateJwk,
    }));
    // Self-consistency: Dart can read back its own output.
    expect(
      E2ee.decryptEnvelope(envelope, Map<String, dynamic>.from(_recipientPrivateJwk)),
      message,
    );
  });

  group('public-key validation (untrusted server input, fail closed)', () {
    const good = {
      'kty': 'EC',
      'crv': 'P-256',
      'x': 'AZQtv9vAQ-cNiNrOIXNMnoltPWutBNOBKBaT-vVGU1M',
      'y': 'X-eE4z_DhcDRcTARZ7-_DM0KtrG4dnc3M9lFEJAJFa0',
    };
    const expected = '9ec5edaf 05c3d6e7 04c48669 4fada691';

    test('accepts a canonical on-curve P-256 key', () {
      expect(isCanonicalP256PublicKey(good), isTrue);
      expect(validatedKeyFingerprint(good), expected);
    });

    test('rejects null and missing coordinates', () {
      expect(isCanonicalP256PublicKey(null), isFalse);
      expect(validatedKeyFingerprint(null), isNull);
      expect(isCanonicalP256PublicKey({'kty': 'EC', 'crv': 'P-256'}), isFalse);
      expect(validatedKeyFingerprint({'kty': 'EC', 'crv': 'P-256'}), isNull);
    });

    test('rejects the wrong key type or curve', () {
      expect(
        isCanonicalP256PublicKey({...good, 'kty': 'RSA'}),
        isFalse,
      );
      expect(
        validatedKeyFingerprint({...good, 'crv': 'P-384'}),
        isNull,
      );
    });

    test('rejects off-curve points and the point at infinity', () {
      // (x, y) = (1, 1) is not on the curve.
      const one = 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAE';
      const zero = 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA';
      expect(isCanonicalP256PublicKey({...good, 'x': one, 'y': one}), isFalse);
      expect(validatedKeyFingerprint({...good, 'x': one, 'y': one}), isNull);
      // (0, 0) is the affine point at infinity.
      expect(isCanonicalP256PublicKey({...good, 'x': zero, 'y': zero}), isFalse);
      // Valid x but y = 0 is not on the curve.
      expect(validatedKeyFingerprint({...good, 'y': zero}), isNull);
    });

    test('rejects coordinates >= p', () {
      // x = p is a 32-byte value that is out of the field range.
      const p = '_____wAAAAEAAAAAAAAAAAAAAAD_______________8';
      expect(isCanonicalP256PublicKey({...good, 'x': p}), isFalse);
      expect(validatedKeyFingerprint({...good, 'x': p}), isNull);
    });

    test('rejects a non-canonical (padded) encoding', () {
      expect(
        isCanonicalP256PublicKey({
          ...good,
          'x': 'AZQtv9vAQ-cNiNrOIXNMnoltPWutBNOBKBaT-vVGU1M=',
        }),
        isFalse,
      );
    });

    test('publicComponents drops the private scalar d', () {
      final components = publicComponents(_recipientPrivateJwk);
      expect(components, isNotNull);
      expect(components!.containsKey('d'), isFalse);
      expect(components['crv'], 'P-256');
      expect(components['x'], _recipientPrivateJwk['x']);
      expect(components['y'], _recipientPrivateJwk['y']);
      // The own fingerprint is derived from the local private key.
      expect(validatedKeyFingerprint(components), expected);
      expect(publicComponents(null), isNull);
    });

    test('keyFingerprint stays 4 groups of 8 hex (35 chars)', () {
      final fp = keyFingerprint(good)!;
      expect(fp.split(' ').length, 4);
      expect(fp.replaceAll(' ', '').length, 32);
      expect(fp.length, 35);
    });
  });

  group('own public JWK derived from the private scalar (P-256)', () {
    const privateJwk = {
      'kty': 'EC',
      'crv': 'P-256',
      'x': 'AZQtv9vAQ-cNiNrOIXNMnoltPWutBNOBKBaT-vVGU1M',
      'y': 'X-eE4z_DhcDRcTARZ7-_DM0KtrG4dnc3M9lFEJAJFa0',
      'd': 'iDvAFh2kA0hYX7FJk7scKjwJkLatZBpd1u8Au-0t_pQ',
    };
    const expectedFp = '9ec5edaf 05c3d6e7 04c48669 4fada691';

    test('recomputes Q = d*G and matches the stored public point', () {
      final derived = ownPublicJwkFromPrivate(privateJwk)!;
      expect(derived['kty'], 'EC');
      expect(derived['crv'], 'P-256');
      expect(derived['x'], privateJwk['x']);
      expect(derived['y'], privateJwk['y']);
    });

    test('is bound to d even when the JWK public point is tampered', () {
      final tampered = Map<String, dynamic>.from(privateJwk)
        ..['x'] = 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAE'
        ..['y'] = 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAE';
      final derived = ownPublicJwkFromPrivate(tampered)!;
      expect(derived['x'], privateJwk['x']);
      expect(derived['y'], privateJwk['y']);
      expect(ownFingerprintFromPrivate(tampered), expectedFp);
    });

    test('derived key is canonical, on-curve and yields the local fingerprint',
        () {
      final derived = ownPublicJwkFromPrivate(privateJwk)!;
      expect(isCanonicalP256PublicKey(derived), isTrue);
      expect(validatedKeyFingerprint(derived), expectedFp);
      expect(ownFingerprintFromPrivate(privateJwk), expectedFp);
    });

    test('fails closed on a missing or non-scalar d', () {
      expect(ownPublicJwkFromPrivate(null), isNull);
      expect(ownPublicJwkFromPrivate(const {}), isNull);
      expect(ownPublicJwkFromPrivate(const {'d': ''}), isNull);
      expect(ownPublicJwkFromPrivate(const {'d': '!!! not base64 !!!'}), isNull);
      final zero =
          base64Url.encode(List<int>.filled(32, 0)).replaceAll('=', '');
      expect(ownPublicJwkFromPrivate({'d': zero}), isNull);
      expect(ownFingerprintFromPrivate(null), isNull);
    });
  });
}
