/// Prüfung der vom Server gelieferten Empfängerschlüssel vor dem Verschlüsseln.
///
/// Alle Unterhaltungen nutzen denselben Weg: Ein ungültiger Schlüssel nimmt nur
/// die betroffene Person aus. Verschlüsselt wird nichts, solange ein Schlüssel
/// von dem abweicht, den dieses Gerät kennt, jemand Neues mitliest oder der
/// eigene Schlüssel auf dem Server nicht zum entsperrten passt (ADR-0004).
library;

import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/crypto/e2ee.dart';
import 'package:wachbuch_mobile/models/chat.dart';
import 'package:wachbuch_mobile/state/crypto_session.dart';
import 'package:wachbuch_mobile/state/seen_keys_store.dart';
import 'package:wachbuch_mobile/state/verified_keys_store.dart';

/// Etwas ist vor dem Senden zu prüfen; Einzelheiten stehen über dem Verlauf.
class RecipientCheckException implements Exception {
  const RecipientCheckException();
  @override
  String toString() => 'RecipientCheckException';
}

/// Schlüssel, der nicht mehr der bekannte ist.
class ChangedKey {
  const ChangedKey(this.member, this.fingerprint, {required this.wasConfirmed});
  final ChatMemberKey member;
  final String fingerprint;

  /// Der alte Schlüssel war persönlich bestätigt: Der neue braucht das auch.
  final bool wasConfirmed;
}

class RecipientCheck {
  const RecipientCheck({
    required this.recipients,
    this.names = const [],
    this.uncompared = const [],
    this.skipped = const [],
    this.changed = const [],
    this.added = const [],
    this.replaced = const [],
    this.ownMismatch = false,
  });

  final List<Map<String, dynamic>> recipients;

  /// Wer die nächste Nachricht außer einem selbst lesen kann.
  final List<String> names;

  /// Davon noch ohne persönlichen Vergleich der Sicherheitsnummer.
  final List<String> uncompared;

  /// Personen, deren Schlüssel ungültig ist; sie erhalten keine Nachricht.
  final List<String> skipped;
  final List<ChangedKey> changed;

  /// Personen, die seit dem letzten Mal dazugekommen sind.
  final List<ChatMemberKey> added;

  /// Personen mit angenommenem, aber nicht verglichenem neuem Schlüssel.
  final List<String> replaced;

  /// Der Server nennt für das eigene Konto einen fremden Schlüssel.
  final bool ownMismatch;

  bool get blocked => changed.isNotEmpty || added.isNotEmpty || ownMismatch;
}

class RecipientChecker {
  RecipientChecker(this.api, {required this.session, this.room});

  final WachbuchApi api;
  final CryptoSession session;

  /// Unterhaltung, deren Personen gemerkt werden; `null` im Einzelchat, dort
  /// stehen beide Beteiligten fest.
  final String? room;

  Map<String, dynamic>? _me;

  Future<Map<String, dynamic>> _account() async => _me ??= await api.me();

  /// Dieselbe Kontokennung wie im Prüfblatt (`KeyVerificationSheet`): `user.id`,
  /// sonst `username`. Ohne Kennung ist kein Vergleich möglich.
  Future<String> _accountKey() async {
    final me = await _account();
    final user = me['user'];
    final candidates = [
      if (user is Map) ...[user['id'], user['username']],
      me['username'],
    ];
    for (final candidate in candidates) {
      final key = candidate?.toString() ?? '';
      if (key.isNotEmpty) return key;
    }
    throw const E2eeException('Konto für die Schlüsselprüfung unbekannt.');
  }

  /// Vor-, Nach- und Benutzername; sie gehören nicht in die Passphrase.
  Future<List<String>> ownNames() async {
    final Object? user;
    try {
      user = (await _account())['user'];
    } on ApiException {
      return const [];
    }
    return [
      if (user is Map)
        for (final name in ['first_name', 'last_name', 'username'])
          if (user[name] is String) user[name] as String,
    ];
  }

  Future<SeenKeysStore> _seenStore() async =>
      SeenKeysStore(accountKey: await _accountKey(), baseUrl: api.baseUrl);

  Future<String?> _roomKey() async {
    if (room != 'station') return room;
    // Wer die Wache wechselt, sieht einen anderen Wachenchat.
    final membership = (await _account())['membership'];
    final station = membership is Map ? membership['station'] : null;
    return 'station:${station is Map ? station['id'] : ''}';
  }

  /// Wahr, wenn auf dem Server ([identity]) nicht mehr der eigene Schlüssel
  /// liegt, der zuletzt auf diesem Gerät benutzt wurde.
  Future<bool> ownKeyDiffers(Map<String, dynamic> identity) async {
    try {
      final own = (await (await _seenStore()).read()).own;
      final jwk = identity['public_jwk'];
      return own != null &&
          own !=
              validatedKeyFingerprint(
                jwk is Map ? Map<String, dynamic>.from(jwk) : null,
              );
    } on Object {
      return false; // Vor dem Senden wird erneut geprüft.
    }
  }

  static bool _canRead(ChatMemberKey member) =>
      member.hasKeys && validatedKeyFingerprint(member.publicJwk) != null;

  Future<RecipientCheck> check(List<ChatMemberKey> members) async {
    final account = await _accountKey();
    final ownId = int.tryParse(account);
    final own = ownFingerprintFromPrivate(session.privateJwk);
    final confirmed =
        await VerifiedKeysStore(accountKey: account).allFor(api.baseUrl);
    final roomKey = await _roomKey();

    final recipients = <Map<String, dynamic>>[];
    final names = <String>[];
    final uncompared = <String>[];
    final skipped = <String>[];
    final changed = <ChangedKey>[];
    final added = <ChatMemberKey>[];
    final replaced = <String>[];
    final store = await _seenStore();
    var ownMismatch = own != null && await store.ownKnownForOtherAccount(own);

    await store.update((keys) {
      // Nur wer einen gültigen Schlüssel hat, liest mit. Wer ihn erst später
      // einrichtet, ist dann ein neuer Leser.
      final others = {
        for (final member in members)
          if (member.userId != ownId && _canRead(member)) member.userId,
      };
      final roster = keys.rooms[roomKey];
      if (roomKey != null) {
        // Wer geht, zählt bei der Rückkehr wieder als neu.
        keys.rooms[roomKey] = roster?.intersection(others) ?? others;
      }
      for (final member in members) {
        final isOwn = member.userId == ownId;
        if (roster != null &&
            !isOwn &&
            _canRead(member) &&
            !roster.contains(member.userId)) {
          added.add(member);
        }
        if (!member.hasKeys) continue;
        final fingerprint = validatedKeyFingerprint(member.publicJwk);
        if (fingerprint == null) {
          skipped.add(member.label);
          continue;
        }
        recipients.add(member.toRecipient());
        if (isOwn) {
          if (own != null && fingerprint != own) ownMismatch = true;
          if (fingerprint == own) keys.own = own;
          continue;
        }
        names.add(member.label);
        final verified = confirmed['${member.userId}'];
        if (verified == null) uncompared.add(member.label);
        if (verified == fingerprint) {
          keys.seen[member.userId] = fingerprint;
          keys.replaced.remove(member.userId);
        } else if (verified != null) {
          changed.add(ChangedKey(member, fingerprint, wasConfirmed: true));
        } else if ((keys.seen[member.userId] ??= fingerprint) != fingerprint) {
          changed.add(ChangedKey(member, fingerprint, wasConfirmed: false));
        } else if (keys.replaced.contains(member.userId)) {
          replaced.add(member.label);
        }
      }
    });
    return RecipientCheck(
      recipients: recipients,
      names: names,
      uncompared: uncompared,
      skipped: skipped,
      changed: changed,
      added: added,
      replaced: replaced,
      ownMismatch: ownMismatch,
    );
  }

  /// Neuen Schlüssel ohne Vergleich verwenden; nur ohne frühere Bestätigung.
  Future<void> accept(ChangedKey key) async {
    if (key.wasConfirmed) throw StateError('Bestätigung nötig');
    await (await _seenStore()).update((keys) {
      keys.seen[key.member.userId] = key.fingerprint;
      keys.replaced.add(key.member.userId);
    });
  }

  /// Nummer persönlich verglichen.
  Future<void> confirm(ChangedKey key) async {
    await VerifiedKeysStore(accountKey: await _accountKey())
        .markVerified(api.baseUrl, key.member.userId, key.fingerprint);
  }

  /// Neue Personen gesehen: [members] sind ab jetzt bekannt.
  Future<void> welcome(List<ChatMemberKey> members) async {
    final roomKey = await _roomKey();
    if (roomKey == null) return;
    await (await _seenStore()).update((keys) {
      (keys.rooms[roomKey] ??= {})
          .addAll(members.where(_canRead).map((m) => m.userId));
    });
  }

  /// Verschlüsselt [text] für alle gültigen Empfänger. Wirft
  /// [RecipientCheckException], solange etwas zu prüfen ist, und
  /// [E2eeException], wenn niemand einen gültigen Schlüssel hat.
  Future<Map<String, dynamic>> encrypt(
    String text,
    List<ChatMemberKey> members,
  ) async {
    final result = await check(members);
    if (result.blocked) throw const RecipientCheckException();
    if (result.recipients.isEmpty) {
      throw const E2eeException('Kein Empfänger mit gültigem Schlüssel.');
    }
    return E2ee.encryptForRecipients(text, result.recipients);
  }
}
