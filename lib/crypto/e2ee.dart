/// End-to-end encryption for Staffeta messaging.
///
/// Byte-compatible with the web client (`core/static/core/app.js`) and the
/// server envelope format (`A256GCM+ECDH-ES`, see `docs/CRYPTO-BSI.md`):
///
/// * message body: AES-256-GCM (random 32-byte content key `CEK`, 12-byte nonce)
/// * per-recipient key wrap: ephemeral ECDH P-256 -> raw shared secret (X
///   coordinate) -> HKDF-SHA256(salt = 32x 0x00, info = "wachbuch-e2ee-v1",
///   len = 32) -> AES-256-GCM(12-byte IV) of the CEK
/// * private-key wrap: Argon2id (64 MiB, t=3, p=4) or, for older envelopes and
///   servers, PBKDF2-SHA256 (600k) -> AES-256-GCM(12-byte IV) of the JSON-encoded
///   private JWK (server ADR-0006)
///
/// All binary values are base64url without padding. Implemented with the
/// pure-Dart `pointycastle` so it runs on device and under `flutter test`.
library;

import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as pcrypto;
import 'package:pointycastle/export.dart';

const String _hkdfInfo = 'wachbuch-e2ee-v1';
const int defaultKdfIterations = 600000;

/// Ableitung des Umschlagschlüssels aus der Passphrase (ADR-0006 des Servers).
/// Feste Namen statt freier Werte: Ein veränderter Server kann kein Gerät mit
/// riesigen Vorgaben lahmlegen.
const String kdfPbkdf2 = 'pbkdf2-sha256';
const String kdfArgon2id = 'argon2id-m65536-t3-p4';
const int _argon2Passes = 3;

/// Obergrenze des Servers für PBKDF2-Runden.
const int _maxPbkdf2Iterations = 1000000;

final ECDomainParameters _p256 = ECCurve_secp256r1();

/// A freshly generated E2EE identity ready to register with the server.
class E2eeIdentity {
  const E2eeIdentity({
    required this.publicJwk,
    required this.privateJwk,
    required this.wrappedPrivateJwk,
    required this.kdfSalt,
    required this.kdfIterations,
    this.kdf = kdfPbkdf2,
  });

  final Map<String, dynamic> publicJwk;
  final Map<String, dynamic> privateJwk;
  final String wrappedPrivateJwk;
  final String kdfSalt;
  final int kdfIterations;
  final String kdf;
}

class E2eeException implements Exception {
  const E2eeException(this.message);
  final String message;
  @override
  String toString() => 'E2eeException: $message';
}

/// Der Umschlag nutzt ein Verfahren, das diese App-Version nicht kennt.
class E2eeUnsupportedKdfException extends E2eeException {
  const E2eeUnsupportedKdfException() : super('Bitte die App aktualisieren.');
}

// --- base64url helpers ------------------------------------------------------

String _b64u(List<int> bytes) => base64Url.encode(bytes).replaceAll('=', '');

Uint8List _b64uDecode(String value) {
  final normalized = value.replaceAll('-', '+').replaceAll('_', '/');
  final pad = (4 - normalized.length % 4) % 4;
  return base64.decode(normalized + ('=' * pad));
}

// --- big-endian conversion --------------------------------------------------

Uint8List _bigIntTo32(BigInt value) {
  final out = Uint8List(32);
  var v = value;
  final mask = BigInt.from(0xff);
  for (var i = 31; i >= 0; i--) {
    out[i] = (v & mask).toInt();
    v = v >> 8;
  }
  return out;
}

BigInt _bytesToBigInt(List<int> bytes) {
  var result = BigInt.zero;
  for (final b in bytes) {
    result = (result << 8) | BigInt.from(b & 0xff);
  }
  return result;
}

// --- randomness -------------------------------------------------------------

final Random _sysRandom = Random.secure();

Uint8List _randomBytes(int length) {
  final bytes = Uint8List(length);
  for (var i = 0; i < length; i++) {
    bytes[i] = _sysRandom.nextInt(256);
  }
  return bytes;
}

SecureRandom _fortuna() {
  final fortuna = FortunaRandom();
  fortuna.seed(KeyParameter(_randomBytes(32)));
  return fortuna;
}

// --- key material -----------------------------------------------------------

AsymmetricKeyPair<PublicKey, PrivateKey> _generateEcKeyPair() {
  final generator = ECKeyGenerator()
    ..init(ParametersWithRandom(ECKeyGeneratorParameters(_p256), _fortuna()));
  return generator.generateKeyPair();
}

Map<String, dynamic> _publicJwk(ECPublicKey key) {
  final point = key.Q!;
  return {
    'kty': 'EC',
    'crv': 'P-256',
    'x': _b64u(_bigIntTo32(point.x!.toBigInteger()!)),
    'y': _b64u(_bigIntTo32(point.y!.toBigInteger()!)),
  };
}

ECPublicKey _publicFromJwk(Map<String, dynamic> jwk) {
  final x = _bytesToBigInt(_b64uDecode(jwk['x'] as String));
  final y = _bytesToBigInt(_b64uDecode(jwk['y'] as String));
  return ECPublicKey(_p256.curve.createPoint(x, y), _p256);
}

ECPrivateKey _privateFromJwk(Map<String, dynamic> jwk) {
  final d = _bytesToBigInt(_b64uDecode(jwk['d'] as String));
  return ECPrivateKey(d, _p256);
}

// --- primitives -------------------------------------------------------------

/// Raw ECDH shared secret = X coordinate of the shared point (32 bytes),
/// identical to Web Crypto `deriveBits({name:"ECDH"}, ..., 256)`.
Uint8List _ecdhSharedSecret(ECPrivateKey priv, ECPublicKey pub) {
  final agreement = ECDHBasicAgreement()..init(priv);
  return _bigIntTo32(agreement.calculateAgreement(pub));
}

Uint8List _hkdfSha256(Uint8List ikm) {
  final hkdf = HKDFKeyDerivator(SHA256Digest())
    ..init(HkdfParameters(ikm, 32, Uint8List(32), utf8.encode(_hkdfInfo)));
  return hkdf.process(Uint8List(0));
}

Uint8List _pbkdf2Sha256(String passphrase, Uint8List salt, int iterations) {
  final derivator = PBKDF2KeyDerivator(HMac(SHA256Digest(), 64))
    ..init(Pbkdf2Parameters(salt, iterations, 32));
  return derivator.process(Uint8List.fromList(utf8.encode(passphrase)));
}

Uint8List _argon2id(String passphrase, Uint8List salt) {
  final derivator = Argon2BytesGenerator()
    ..init(Argon2Parameters(
      Argon2Parameters.ARGON2_id,
      salt,
      desiredKeyLength: 32,
      iterations: _argon2Passes,
      memory: 65536,
      lanes: 4,
      version: Argon2Parameters.ARGON2_VERSION_13,
    ));
  return derivator.process(Uint8List.fromList(utf8.encode(passphrase)));
}

Uint8List _gcmEncrypt(Uint8List key, Uint8List iv, Uint8List plaintext) {
  final cipher = GCMBlockCipher(AESEngine())
    ..init(true, AEADParameters(KeyParameter(key), 128, iv, Uint8List(0)));
  return cipher.process(plaintext);
}

Uint8List _gcmDecrypt(Uint8List key, Uint8List iv, Uint8List ciphertext) {
  final cipher = GCMBlockCipher(AESEngine())
    ..init(false, AEADParameters(KeyParameter(key), 128, iv, Uint8List(0)));
  return cipher.process(ciphertext);
}

// --- public API -------------------------------------------------------------

class E2ee {
  const E2ee._();

  /// Schlüssel für den Umschlag aus [passphrase]. Gerechnet wird nur mit
  /// bekannten Verfahren; ohne Namen (Server bis 0.29) gilt PBKDF2.
  static Uint8List deriveKek({
    required String? kdf,
    required int iterations,
    required String passphrase,
    required Uint8List salt,
  }) {
    if (!knowsKdf(kdf)) throw const E2eeUnsupportedKdfException();
    final argon2 = kdf == kdfArgon2id;
    if (argon2
        ? iterations != _argon2Passes
        : iterations < 1 || iterations > _maxPbkdf2Iterations) {
      throw const E2eeException('Gespeicherter Schluesselumschlag ist beschaedigt.');
    }
    return argon2
        ? _argon2id(passphrase, salt)
        : _pbkdf2Sha256(passphrase, salt, iterations);
  }

  static bool knowsKdf(Object? kdf) =>
      kdf == null || kdf == kdfPbkdf2 || kdf == kdfArgon2id;

  /// Verfahren für neue Umschläge: Argon2id, sobald der Server `kdf_new` nennt.
  /// Ein Argon2id-Umschlag wird nie durch PBKDF2 ersetzt.
  static String newKdf(Map<String, dynamic> bundle) =>
      bundle['kdf_new'] != null || bundle['kdf'] == kdfArgon2id
          ? kdfArgon2id
          : kdfPbkdf2;

  /// Der Umschlag in [bundle] ist noch PBKDF2, der Server kann aber Argon2id.
  static bool needsKdfUpgrade(Map<String, dynamic> bundle) =>
      newKdf(bundle) == kdfArgon2id &&
      (bundle['kdf'] == null || bundle['kdf'] == kdfPbkdf2);

  /// Generate a P-256 identity and wrap its private key with [passphrase].
  static E2eeIdentity generateIdentity(String passphrase, {String kdf = kdfPbkdf2}) {
    final pair = _generateEcKeyPair();
    final publicKey = pair.publicKey as ECPublicKey;
    final privateKey = pair.privateKey as ECPrivateKey;
    final publicJwk = _publicJwk(publicKey);
    final privateJwk = <String, dynamic>{
      ...publicJwk,
      'd': _b64u(_bigIntTo32(privateKey.d!)),
    };
    return wrapIdentity(privateJwk, passphrase, kdf: kdf);
  }

  /// Umschließt einen vorhandenen privaten Schlüssel mit [passphrase]. So
  /// ändert sich die Passphrase, ohne dass alte Nachrichten verloren gehen.
  static E2eeIdentity wrapIdentity(
    Map<String, dynamic> privateJwk,
    String passphrase, {
    String kdf = kdfPbkdf2,
    Uint8List? salt,
  }) {
    salt ??= _randomBytes(16);
    final iterations = kdf == kdfArgon2id ? _argon2Passes : defaultKdfIterations;
    final kek = deriveKek(
      kdf: kdf,
      iterations: iterations,
      passphrase: passphrase,
      salt: salt,
    );
    final iv = _randomBytes(12);
    final wrapped = _gcmEncrypt(kek, iv, Uint8List.fromList(utf8.encode(jsonEncode(privateJwk))));
    return E2eeIdentity(
      publicJwk: publicComponents(privateJwk)!,
      privateJwk: privateJwk,
      wrappedPrivateJwk: '${_b64u(iv)}.${_b64u(wrapped)}',
      kdfSalt: _b64u(salt),
      kdfIterations: iterations,
      kdf: kdf,
    );
  }

  /// Recover the private JWK from a passphrase-wrapped bundle.
  static Map<String, dynamic> unlockIdentity({
    required String wrappedPrivateJwk,
    required String kdfSalt,
    required int kdfIterations,
    required String passphrase,
    String? kdf,
  }) {
    final parts = wrappedPrivateJwk.split('.');
    if (parts.length != 2 || parts[0].isEmpty || parts[1].isEmpty) {
      throw const E2eeException('Gespeicherter Schluesselumschlag ist beschaedigt.');
    }
    final kek = deriveKek(
      kdf: kdf,
      iterations: kdfIterations,
      passphrase: passphrase,
      salt: _b64uDecode(kdfSalt),
    );
    final Uint8List plain;
    try {
      plain = _gcmDecrypt(kek, _b64uDecode(parts[0]), _b64uDecode(parts[1]));
    } on Object {
      throw const E2eeException('Falsche Passphrase oder beschaedigter Schluessel.');
    }
    return jsonDecode(utf8.decode(plain)) as Map<String, dynamic>;
  }

  /// [generateIdentity] in a background isolate: the KDF takes seconds in pure
  /// Dart and would otherwise freeze the UI.
  static Future<E2eeIdentity> generateIdentityInBackground(
    String passphrase, {
    String kdf = kdfPbkdf2,
  }) =>
      Isolate.run(() => generateIdentity(passphrase, kdf: kdf));

  /// [unlockIdentity] in a background isolate, see
  /// [generateIdentityInBackground].
  static Future<Map<String, dynamic>> unlockIdentityInBackground({
    required String wrappedPrivateJwk,
    required String kdfSalt,
    required int kdfIterations,
    required String passphrase,
    String? kdf,
  }) =>
      Isolate.run(
        () => unlockIdentity(
          wrappedPrivateJwk: wrappedPrivateJwk,
          kdfSalt: kdfSalt,
          kdfIterations: kdfIterations,
          passphrase: passphrase,
          kdf: kdf,
        ),
      );

  /// Neue Passphrase für denselben Schlüssel, vollständig auf dem Gerät.
  /// Wirft [E2eeException], wenn [oldPassphrase] nicht stimmt.
  static Future<E2eeIdentity> rewrapIdentityInBackground({
    required Map<String, dynamic> bundle,
    required String oldPassphrase,
    required String newPassphrase,
  }) =>
      Isolate.run(() {
        final privateJwk = unlockIdentity(
          wrappedPrivateJwk: bundle['wrapped_private_jwk'] as String,
          kdfSalt: bundle['kdf_salt'] as String,
          kdfIterations: (bundle['kdf_iterations'] as num).toInt(),
          passphrase: oldPassphrase,
          kdf: bundle['kdf']?.toString(),
        );
        return wrapIdentity(privateJwk, newPassphrase, kdf: newKdf(bundle));
      });

  /// Argon2id-Umschlag um denselben Schlüssel mit derselben [passphrase], zur
  /// Probe wieder geöffnet. Wirft, wenn die Probe scheitert.
  ///
  /// Das zufällige Salt des alten Umschlags bleibt: Es wechselt damit weiterhin
  /// genau dann, wenn sich die Passphrase ändert. Zwei verschiedene Verfahren
  /// mit demselben Salt ergeben unabhängige Schlüssel.
  static Future<E2eeIdentity> upgradeKdfInBackground({
    required Map<String, dynamic> bundle,
    required Map<String, dynamic> privateJwk,
    required String passphrase,
  }) =>
      Isolate.run(() {
        final salt = _b64uDecode(bundle['kdf_salt'] as String);
        final wrapped = wrapIdentity(
          privateJwk,
          passphrase,
          kdf: kdfArgon2id,
          salt: salt.length == 16 ? salt : null,
        );
        final opened = unlockIdentity(
          wrappedPrivateJwk: wrapped.wrappedPrivateJwk,
          kdfSalt: wrapped.kdfSalt,
          kdfIterations: wrapped.kdfIterations,
          passphrase: passphrase,
          kdf: wrapped.kdf,
        );
        if (jsonEncode(opened) != jsonEncode(privateJwk)) {
          throw const E2eeException('Neuer Umschlag laesst sich nicht oeffnen.');
        }
        return wrapped;
      });

  /// Encrypt [plaintext] for a list of `{user_id, public_jwk}` recipients.
  /// Recipients without a public key are skipped (they cannot read the message).
  static Map<String, dynamic> encryptForRecipients(
    String plaintext,
    List<Map<String, dynamic>> recipients,
  ) {
    final cek = _randomBytes(32);
    final nonce = _randomBytes(12);
    final ciphertext = _gcmEncrypt(cek, nonce, Uint8List.fromList(utf8.encode(plaintext)));
    final keyWraps = <String, dynamic>{};
    for (final recipient in recipients) {
      final publicJwk = recipient['public_jwk'];
      if (publicJwk == null) continue;
      final userId = recipient['user_id'];
      keyWraps[userId.toString()] =
          _wrapForRecipient(cek, Map<String, dynamic>.from(publicJwk as Map));
    }
    return {
      'ciphertext': _b64u(ciphertext),
      'nonce': _b64u(nonce),
      'key_wraps': keyWraps,
    };
  }

  /// Decrypt a server envelope with the viewer's private JWK.
  /// Legacy plaintext rows (`is_encrypted == false`) return their body.
  static String decryptEnvelope(
    Map<String, dynamic> envelope,
    Map<String, dynamic> privateJwk,
  ) {
    if (envelope['is_encrypted'] == false) {
      return (envelope['legacy_body'] ?? '').toString();
    }
    final wrap = envelope['wrap'];
    if (wrap == null) {
      throw const E2eeException('Kein Schluesselumschlag fuer dich - Nachricht nicht lesbar.');
    }
    final cek = _unwrapKey(Map<String, dynamic>.from(wrap as Map), privateJwk);
    final plain = _gcmDecrypt(
      cek,
      _b64uDecode(envelope['nonce'] as String),
      _b64uDecode(envelope['ciphertext'] as String),
    );
    return utf8.decode(plain);
  }
}

Map<String, dynamic> _wrapForRecipient(Uint8List cek, Map<String, dynamic> recipientPublicJwk) {
  final ephemeral = _generateEcKeyPair();
  final ePriv = ephemeral.privateKey as ECPrivateKey;
  final ePub = ephemeral.publicKey as ECPublicKey;
  final shared = _ecdhSharedSecret(ePriv, _publicFromJwk(recipientPublicJwk));
  final kek = _hkdfSha256(shared);
  final iv = _randomBytes(12);
  final wrapped = _gcmEncrypt(kek, iv, cek);
  return {
    'epk': _publicJwk(ePub),
    'wrapped_key': '${_b64u(iv)}.${_b64u(wrapped)}',
  };
}

Uint8List _unwrapKey(Map<String, dynamic> wrap, Map<String, dynamic> privateJwk) {
  final priv = _privateFromJwk(privateJwk);
  final epk = _publicFromJwk(Map<String, dynamic>.from(wrap['epk'] as Map));
  final shared = _ecdhSharedSecret(priv, epk);
  final kek = _hkdfSha256(shared);
  final parts = (wrap['wrapped_key'] as String).split('.');
  if (parts.length != 2) {
    throw const E2eeException('Schluesselumschlag ungueltig.');
  }
  return _gcmDecrypt(kek, _b64uDecode(parts[0]), _b64uDecode(parts[1]));
}

/// NIST P-256 (secp256r1) domain parameters used to validate public keys.
///
/// `p` is the field prime, `b` the curve constant and `a = -3 mod p`. These
/// are the public, standardised P-256 parameters and are kept local so the
/// on-curve check does not depend on any server value.
final BigInt _p256Prime = BigInt.parse(
  'ffffffff00000001000000000000000000000000ffffffffffffffffffffffff',
  radix: 16,
);
final BigInt _p256A = _p256Prime - BigInt.from(3);
final BigInt _p256B = BigInt.parse(
  '5ac635d8aa3a93e7b3ebbd55769886bc651d06b0cc53b0f63bce3c3e27d2604b',
  radix: 16,
);

/// Deterministic fingerprint of an EC P-256 public key.
///
/// SHA-256 over the canonical form `crv|x|y` (base64url values as stored),
/// hex-encoded and grouped into 4 groups of 8 hex characters (32 hex chars,
/// 35 char string). Identical to the server-side fingerprint
/// (core/messaging.py key_fingerprint) so colleagues can compare keys
/// visually or via QR.
///
/// This function only hashes the fields it is given; it does **not** validate
/// the key. For untrusted input (e.g. a key received from a server) use
/// [validatedKeyFingerprint], which fails closed on malformed keys.
String? keyFingerprint(Map<String, dynamic>? publicJwk) {
  if (publicJwk == null) return null;
  final crv = publicJwk['crv']?.toString() ?? '';
  final x = publicJwk['x']?.toString() ?? '';
  final y = publicJwk['y']?.toString() ?? '';
  if (x.isEmpty || y.isEmpty) return null;
  final canonical = utf8.encode('$crv|$x|$y');
  final digest = pcrypto.sha256.convert(canonical);
  final hex = digest.toString();
  final blocks = <String>[];
  for (var i = 0; i < 32; i += 8) {
    blocks.add(hex.substring(i, i + 8));
  }
  return blocks.join(' ');
}

/// Extracts the public components (`kty`/`crv`/`x`/`y`) of a JWK.
///
/// Used to derive the fingerprint of a **locally** held private key without
/// ever trusting the server's reported public key: the caller computes the
/// fingerprint from the unlocked key material on this device.
Map<String, dynamic>? publicComponents(Map<String, dynamic>? jwk) {
  if (jwk == null) return null;
  return <String, dynamic>{
    'kty': jwk['kty'],
    'crv': jwk['crv'],
    'x': jwk['x'],
    'y': jwk['y'],
  };
}

/// True only when [publicJwk] is a canonical, on-curve P-256 public key:
///
/// * `kty == 'EC'` and `crv == 'P-256'`
/// * `x`/`y` decode to exactly 32 bytes each and re-encode canonically
///   (base64url without padding), so non-canonical encodings are rejected
/// * both coordinates are in `[0, p-1]`
/// * the point is not the point at infinity and satisfies
///   `y^2 == x^3 + a*x + b (mod p)`
///
/// Any failure returns `false`; callers must fail closed (show nothing and
/// never mark anything verified).
bool isCanonicalP256PublicKey(Map<String, dynamic>? publicJwk) {
  if (publicJwk == null) return false;
  if (publicJwk['kty']?.toString() != 'EC') return false;
  if (publicJwk['crv']?.toString() != 'P-256') return false;
  final xRaw = publicJwk['x']?.toString();
  final yRaw = publicJwk['y']?.toString();
  if (xRaw == null || yRaw == null || xRaw.isEmpty || yRaw.isEmpty) {
    return false;
  }
  final Uint8List xBytes;
  final Uint8List yBytes;
  try {
    xBytes = _b64uDecode(xRaw);
    yBytes = _b64uDecode(yRaw);
  } on Object {
    return false;
  }
  if (xBytes.length != 32 || yBytes.length != 32) return false;
  // Reject non-canonical encodings (padding or a re-encoded alternate form).
  if (_b64u(xBytes) != xRaw || _b64u(yBytes) != yRaw) return false;
  final x = _bytesToBigInt(xBytes);
  final y = _bytesToBigInt(yBytes);
  if (x >= _p256Prime || y >= _p256Prime) return false;
  // Affine point at infinity is (0, 0); never a valid public key.
  if (x == BigInt.zero && y == BigInt.zero) return false;
  final lhs = (y * y) % _p256Prime;
  final rhs = (((x * x) % _p256Prime) * x + _p256A * x + _p256B) % _p256Prime;
  return lhs == rhs;
}

/// Fingerprint of a **validated** canonical P-256 public key.
///
/// Returns `null` unless [publicJwk] passes [isCanonicalP256PublicKey], so a
/// malicious or buggy server cannot make the client display a fingerprint for
/// a key that is missing, of the wrong type/curve, non-canonical or off-curve.
/// Callers must treat `null` as "cannot verify" (fail closed).
String? validatedKeyFingerprint(Map<String, dynamic>? publicJwk) {
  if (!isCanonicalP256PublicKey(publicJwk)) return null;
  return keyFingerprint(publicJwk);
}

/// Derives the canonical P-256 **public** JWK from a private JWK's scalar `d`.
///
/// The public point is recomputed on-device as `Q = d * G` (PointyCastle); the
/// `x`/`y` fields stored in [privateJwk] are deliberately **ignored**. This
/// binds the client's own key/fingerprint to the actual private scalar: if a
/// server or a tampered bundle supplies an inconsistent public pair, the
/// derived key is used instead, so a malicious server cannot make the client
/// display (and thus "verify") a public key that does not belong to the private
/// key it actually holds.
///
/// Returns `null` when `d` is missing, not a valid base64url scalar, out of the
/// range `[1, n-1]`, or yields the point at infinity. Callers must fail closed
/// on `null` (show no own key/QR).
Map<String, dynamic>? ownPublicJwkFromPrivate(Map<String, dynamic>? privateJwk) {
  if (privateJwk == null) return null;
  final dRaw = privateJwk['d']?.toString();
  if (dRaw == null || dRaw.isEmpty) return null;
  final BigInt d;
  try {
    d = _bytesToBigInt(_b64uDecode(dRaw));
  } on Object {
    return null;
  }
  // A valid private scalar is in [1, n-1]; 0 and >= n must be rejected.
  if (d < BigInt.one || d >= _p256.n) return null;
  final point = _p256.G * d;
  if (point == null || point.isInfinity) return null;
  final x = point.x?.toBigInteger();
  final y = point.y?.toBigInteger();
  if (x == null || y == null) return null;
  return <String, dynamic>{
    'kty': 'EC',
    'crv': 'P-256',
    'x': _b64u(_bigIntTo32(x)),
    'y': _b64u(_bigIntTo32(y)),
  };
}

/// Own-key fingerprint derived from the private scalar, or `null` (fail closed).
///
/// Convenience over [ownPublicJwkFromPrivate] + [validatedKeyFingerprint].
String? ownFingerprintFromPrivate(Map<String, dynamic>? privateJwk) =>
    validatedKeyFingerprint(ownPublicJwkFromPrivate(privateJwk));
