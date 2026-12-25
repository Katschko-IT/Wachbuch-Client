/// Steuerung einer geöffneten Unterhaltung, gemeinsam für Wachen-, Gruppen- und
/// Einzelchat ([ChatRoom] trägt die Unterschiede). Ohne Oberfläche.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/crypto/chat_media.dart';
import 'package:wachbuch_mobile/crypto/e2ee.dart';
import 'package:wachbuch_mobile/crypto/passphrase.dart';
import 'package:wachbuch_mobile/crypto/recipient_check.dart';
import 'package:wachbuch_mobile/models/chat.dart';
import 'package:wachbuch_mobile/security/chat_biometrics.dart';
import 'package:wachbuch_mobile/state/chat_display_message.dart';
import 'package:wachbuch_mobile/state/chat_history_store.dart';
import 'package:wachbuch_mobile/state/chat_outbox.dart';
import 'package:wachbuch_mobile/state/chat_room.dart';
import 'package:wachbuch_mobile/state/crypto_session.dart';

enum ChatPhase { loading, needsSetup, locked, ready, error }

enum ChatProblem {
  /// Passphrase falsch oder Schlüssel beschädigt.
  wrongPassphrase,

  /// Diese App-Version kennt das Verfahren des Schlüsselumschlags nicht.
  updateApp,

  /// Vor dem Senden ist über dem Verlauf etwas zu entscheiden.
  checkFirst,
  sendFailed,

  /// Der Server nennt den Grund ([ChatIssue.message]).
  server,

  /// Der abgelegte Schlüssel gilt nicht mehr: Passphrase nötig.
  biometricsInvalid,

  /// Biometrie gesperrt, nicht verfügbar oder gestört.
  biometricsFailed,
}

class ChatIssue {
  const ChatIssue(this.problem, [this.message]);
  final ChatProblem problem;
  final String? message;
}

/// Wartende Nachricht mit ihrem Klartext; [content] ist `null`, wenn sie mit
/// einem früheren Schlüssel abgelegt wurde.
class PendingDisplay {
  const PendingDisplay(this.message, this.content);
  final PendingChatMessage message;
  final ChatContent? content;
}

class ChatThreadController extends ChangeNotifier {
  ChatThreadController({
    required this.api,
    required this.session,
    required this.room,
    this.biometrics = const ChatBiometrics(),
    bool blocked = false,
    ChatOutbox? outbox,
  })  : _blocked = blocked,
        checker = room.checker(api, session),
        outbox = outbox ?? ChatOutbox.of(api, session) {
    session.addListener(_sessionChanged);
    this.outbox.addListener(_outboxChanged);
  }

  final WachbuchApi api;
  final CryptoSession session;
  final ChatRoom room;
  final ChatBiometrics biometrics;
  final RecipientChecker checker;
  final ChatOutbox outbox;

  ChatPhase get phase => _phase;
  ChatPhase _phase = ChatPhase.loading;

  /// Eine Eingabe wird gerade verarbeitet.
  bool get busy => _busy;
  bool _busy = false;

  /// Ergebnis der letzten Eingabe; verschwindet mit der nächsten.
  ChatIssue? get issue => _issue;
  ChatIssue? _issue;

  /// Letztes Laden fehlgeschlagen; verschwindet mit dem nächsten Erfolg.
  String? get loadError => _loadError;
  String? _loadError;

  /// Auf dem Server liegt nicht mehr der zuletzt hier benutzte Schlüssel.
  bool get ownKeyChanged => _ownKeyChanged;
  bool _ownKeyChanged = false;

  /// Entsperren per Biometrie ist auf diesem Gerät eingeschaltet.
  bool get biometricsEnabled => _biometricsEnabled;
  bool _biometricsEnabled = false;

  /// Die andere Person im Einzelchat ist blockiert (eigene Sperre).
  bool get blocked => _blocked;
  bool _blocked;

  List<ChatMemberKey> get members => _data?.members ?? const [];
  ChatRoomData? _data;

  RecipientCheck? get keyCheck => _keyCheck;
  RecipientCheck? _keyCheck;

  /// Älteste zuerst.
  List<ChatDisplayMessage> get messages => _messages;
  List<ChatDisplayMessage> _messages = const [];

  /// Es gibt ältere Nachrichten für [loadOlder].
  bool get hasMore => _hasMore;
  bool _hasMore = false;

  /// [messages] reicht weiter zurück als der neueste Abschnitt.
  bool _loadedOlder = false;

  /// Abstand, in dem ältere Abschnitte neben neuen Nachrichten mit dem Server
  /// abgeglichen werden. Nur für Tests änderbar.
  static Duration olderCheckInterval = const Duration(minutes: 1);
  DateTime? _olderCheckedAt;

  /// Ältere Abschnitte wurden seit einer Änderung nicht abgeglichen.
  bool _olderDue = false;

  bool get _olderCheckAllowed {
    final last = _olderCheckedAt;
    return last == null || DateTime.now().difference(last) >= olderCheckInterval;
  }

  bool get loadingOlder => _loadingOlder;
  bool _loadingOlder = false;

  /// Zählt selbst Gesendetes; dann springt der Verlauf ans Ende.
  int get sends => _sends;
  int _sends = 0;

  /// Noch nicht im Verlauf: wartend, angehalten oder gerade angenommen.
  List<PendingDisplay> get pending {
    final privateJwk = session.privateJwk;
    if (privateJwk == null) return const [];
    return [
      for (final message in outbox.forRoom(room))
        _pending[message] ??= PendingDisplay(message, _open(message, privateJwk)),
    ];
  }

  final _pending = Expando<PendingDisplay>();

  static ChatContent? _open(PendingChatMessage message, Map<String, dynamic> jwk) {
    try {
      return ChatContent.parse(message.decrypt(jwk));
    } on Object {
      return null;
    }
  }

  /// Grund, warum in diesem Einzelchat nichts gesendet werden darf.
  ChatBlocker? get blocker =>
      _data == null ? null : room.blocker(_data!, _ownFingerprint);

  /// Fingerabdruck des eigenen Schlüssels, lokal aus dem privaten berechnet.
  String? _ownFingerprint;

  String? _cursor;
  int _readId = 0;

  /// Der Verlauf stammt vom Gerät: Er wurde nur gespeichert, wenn die
  /// Beteiligten damals geprüft und gemerkt waren.
  bool _restored = false;
  Completer<void>? _inFlight;
  bool _disposed = false;

  bool get _alive => !_disposed && session.isUnlocked;

  bool get canPoll => _phase == ChatPhase.ready && !_busy && session.isUnlocked;

  @override
  void dispose() {
    _disposed = true;
    session.removeListener(_sessionChanged);
    outbox.removeListener(_outboxChanged);
    super.dispose();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _outboxChanged() => _notify();

  /// Gesperrt (z. B. abgemeldet): Entschlüsseltes sofort verwerfen.
  void _sessionChanged() {
    if (session.isUnlocked) return;
    _dropHistory();
    _ownFingerprint = null;
    for (final message in outbox.forRoom(room)) {
      _pending[message] = null;
    }
    if (_phase != ChatPhase.needsSetup && _phase != ChatPhase.locked) {
      _issue = null;
      _loadError = null;
      _phase = ChatPhase.locked;
    }
    _notify();
  }

  void _dropHistory() {
    _messages = const [];
    _data = null;
    _keyCheck = null;
    _cursor = null;
    _restored = false;
    _hasMore = false;
    _loadedOlder = false;
    _olderDue = false;
  }

  /// Nicht mehr Mitglied oder Chat aus: Auch das Gespeicherte muss weg.
  void _dropIfDenied(ApiException error) {
    if (error.statusCode != 403 && error.statusCode != 404) return;
    _dropHistory();
    final namespace = chatStorageNamespace(api);
    if (namespace != null) ChatHistoryStore(namespace).remove(room.scope);
  }

  // --- Öffnen und Entsperren ---

  Future<void> open() async {
    _phase = ChatPhase.loading;
    _issue = null;
    _loadError = null;
    _notify();
    if (session.isUnlocked) return _openUnlocked();
    try {
      final identity = await api.chatIdentity();
      _ownKeyChanged = await checker.ownKeyDiffers(identity);
      if (_disposed) return;
      _phase =
          identity['configured'] == true ? ChatPhase.locked : ChatPhase.needsSetup;
      if (!E2ee.knowsKdf(identity['kdf'])) {
        _issue = const ChatIssue(ChatProblem.updateApp);
      }
      _notify();
      // Die Passphrase geht immer; darauf wartet niemand.
      _biometricsEnabled = await biometrics.enabled();
      _notify();
    } on ApiException catch (error) {
      _loadFailed(error);
    }
  }

  Future<void> _openUnlocked() async {
    _showStored();
    await refresh();
  }

  /// Zeigt sofort den gespeicherten Verlauf; [refresh] ersetzt ihn.
  void _showStored() {
    final privateJwk = session.privateJwk;
    final namespace = chatStorageNamespace(api);
    if (_disposed || privateJwk == null || namespace == null || _data != null) return;
    final stored = ChatHistoryStore(namespace).read(room.scope);
    if (stored == null) return;
    _messages =
        ChatDisplayMessage.decryptAll(stored.messages, privateJwk, _messages);
    _hasMore = stored.hasMore;
    _restored = true;
    _phase = ChatPhase.ready;
    _notify();
    unawaited(outbox.restore().catchError((_) {}));
  }

  /// Vor-, Nach- und Benutzername; sie gehören nicht in die Passphrase.
  Future<List<String>> ownNames() => checker.ownNames();

  /// Richtet den Schlüssel ein. Die Passphrase muss vorher geprüft sein.
  Future<bool> setup(String passphrase) => _withKey(() async {
        final bundle = await api.chatIdentity();
        if (_disposed) return null;
        if (bundle['configured'] == true) {
          // Inzwischen woanders eingerichtet, etwa im Browser.
          _phase = ChatPhase.locked;
          return null;
        }
        final identity = await E2ee.generateIdentityInBackground(
          passphrase,
          kdf: E2ee.newKdf(bundle),
        );
        if (_disposed) return null;
        await api.registerChatIdentity(
          publicJwk: identity.publicJwk,
          wrappedPrivateJwk: identity.wrappedPrivateJwk,
          kdfSalt: identity.kdfSalt,
          kdfIterations: identity.kdfIterations,
          kdf: identity.kdf,
        );
        return identity.privateJwk;
      }, weak: () => false);

  Future<bool> unlock(String passphrase) async {
    Map<String, dynamic>? opened;
    final unlocked = await _withKey(() async {
      final bundle = opened = await _configuredBundle();
      if (bundle == null) return null;
      return E2ee.unlockIdentityInBackground(
        wrappedPrivateJwk: bundle['wrapped_private_jwk'] as String,
        kdfSalt: bundle['kdf_salt'] as String,
        kdfIterations: (bundle['kdf_iterations'] as num).toInt(),
        passphrase: passphrase,
        kdf: bundle['kdf']?.toString(),
      );
    }, weak: () => passphraseProblem(passphrase) != null);
    if (unlocked) unawaited(_upgradeKdf(opened!, passphrase));
    return unlocked;
  }

  /// Ersetzt still einen PBKDF2-Umschlag durch Argon2id (ADR-0006). Läuft neben
  /// der Oberfläche und auch nach dem Verlassen der Seite; scheitert etwas,
  /// bleibt der alte Umschlag gültig.
  Future<void> _upgradeKdf(Map<String, dynamic> bundle, String passphrase) async {
    final privateJwk = session.privateJwk;
    // Abgemeldet, gesperrt oder anderes Konto: nichts mehr senden.
    bool current() =>
        !api.sessionEnded && identical(session.privateJwk, privateJwk);
    if (privateJwk == null || !current() || !E2ee.needsKdfUpgrade(bundle)) return;
    try {
      final wrapped = await E2ee.upgradeKdfInBackground(
        bundle: bundle,
        privateJwk: privateJwk,
        passphrase: passphrase,
      );
      if (!current()) return;
      await api.registerChatIdentity(
        publicJwk: wrapped.publicJwk,
        wrappedPrivateJwk: wrapped.wrappedPrivateJwk,
        kdfSalt: wrapped.kdfSalt,
        kdfIterations: wrapped.kdfIterations,
        kdf: wrapped.kdf,
        rewrap: true,
        expectedSalt: bundle['kdf_salt'] as String,
      );
    } on Object {
      // Das nächste Entsperren mit Passphrase versucht es erneut.
    }
  }

  /// Zusatz im abgelegten Schlüssel: Salz des Schlüsselpakets, das bei einer
  /// schwachen Passphrase auf dem Server lag. Jeder Passphrasenwechsel, auch auf
  /// einem anderen Gerät, ändert es.
  static const _weakSalt = 'staffeta_weak_salt';

  Future<bool> unlockWithBiometrics(ChatBiometricPrompt prompt) {
    var weak = false;
    return _withKey(() async {
      final privateJwk = Map.of(await biometrics.read(prompt));
      final weakSalt = privateJwk.remove(_weakSalt);
      final bundle = await _configuredBundle();
      if (bundle == null) return null;
      weak = weakSalt != null && weakSalt == bundle['kdf_salt'];
      // Anderes Konto oder anderswo neu eingerichtet: Der Schlüssel passt
      // nicht mehr zu dem, für den andere verschlüsseln.
      final jwk = bundle['public_jwk'];
      final server = validatedKeyFingerprint(
        jwk is Map ? Map<String, dynamic>.from(jwk) : null,
      );
      if (server == null || server != ownFingerprintFromPrivate(privateJwk)) {
        await biometrics.clear();
        throw const ChatBiometricException(ChatBiometricProblem.invalidated);
      }
      return privateJwk;
    }, weak: () => weak);
  }

  /// Das Schlüsselpaket, immer frisch: Solange die Seite gesperrt offen ist,
  /// kann die Passphrase oder der Schlüssel anderswo gewechselt werden.
  Future<Map<String, dynamic>?> _configuredBundle() async {
    final bundle = await api.chatIdentity();
    if (bundle['configured'] == true) return bundle;
    _phase = ChatPhase.needsSetup;
    return null;
  }

  /// Entsperrt die Sitzung mit dem Schlüssel aus [obtain] und lädt den Verlauf.
  Future<bool> _withKey(
    Future<Map<String, dynamic>?> Function() obtain, {
    required bool Function() weak,
  }) =>
      _act(() async {
        final privateJwk = await obtain();
        // Während der Ableitung verlassen oder abgemeldet: nichts entsperren.
        if (_disposed || privateJwk == null || api.sessionEnded) return false;
        session.unlockWith(privateJwk, weakPassphrase: weak());
        await _openUnlocked();
        return true;
      });

  /// Schaltet das Entsperren per Biometrie ein; nur bei entsperrtem Chat.
  Future<bool> enableBiometrics(ChatBiometricPrompt prompt) => _act(() async {
        final privateJwk = session.privateJwk;
        if (privateJwk == null) return false;
        await biometrics.save({
          ...privateJwk,
          if (session.weakPassphrase)
            _weakSalt: (await api.chatIdentity())['kdf_salt'],
        }, prompt);
        // Während der Abfrage abgemeldet: Es darf nichts liegen bleiben.
        if (!session.isUnlocked || api.sessionEnded) {
          await biometrics.clear();
          return false;
        }
        return _biometricsEnabled = true;
      });

  /// Fragt den Stand für den Schalter ab; `false` ohne nutzbare Biometrie.
  Future<bool> checkBiometrics() async {
    final available = await biometrics.available();
    _biometricsEnabled = await biometrics.enabled();
    _notify();
    return available;
  }

  Future<void> disableBiometrics() async {
    await biometrics.clear();
    _biometricsEnabled = false;
    _notify();
  }

  /// Führt eine Eingabe aus und übersetzt Fehler in [issue].
  Future<bool> _act(Future<bool> Function() action) async {
    if (_busy) return false;
    _busy = true;
    _issue = null;
    _notify();
    try {
      return await action();
    } on ChatBiometricException catch (error) {
      if (error.problem == ChatBiometricProblem.invalidated) {
        _biometricsEnabled = false;
      }
      _issue = switch (error.problem) {
        ChatBiometricProblem.cancelled => null,
        ChatBiometricProblem.invalidated =>
          const ChatIssue(ChatProblem.biometricsInvalid),
        _ => const ChatIssue(ChatProblem.biometricsFailed),
      };
    } on E2eeUnsupportedKdfException {
      _issue = const ChatIssue(ChatProblem.updateApp);
    } on E2eeException {
      _issue = const ChatIssue(ChatProblem.wrongPassphrase);
    } on ApiException catch (error) {
      _issue = ChatIssue(ChatProblem.server, error.message);
    } finally {
      _busy = false;
      _notify();
    }
    return false;
  }

  // --- Laden ---

  /// Führt [load] erst aus, wenn keine andere Aktualisierung mehr läuft.
  Future<void> _exclusively(Future<void> Function() load) async {
    while (_inFlight != null) {
      await _inFlight!.future;
    }
    if (!_alive) return;
    final gate = _inFlight = Completer<void>();
    try {
      await load();
    } finally {
      _inFlight = null;
      gate.complete();
    }
  }

  void _loadFailed(ApiException error) {
    if (_disposed) return;
    _loadError = error.message;
    _dropIfDenied(error);
    if (_phase == ChatPhase.loading ||
        (_data == null && !_restored && session.isUnlocked)) {
      _phase = ChatPhase.error;
    }
    _notify();
  }

  /// Lädt den Verlauf neu, auch wenn sich der Stand nicht geändert hat.
  Future<void> refresh() async {
    _issue = null;
    _notify();
    await _reload();
  }

  Future<void> _reload() async {
    try {
      await _exclusively(_fetch);
    } on ApiException catch (error) {
      _loadFailed(error);
    }
  }

  /// Regelmäßige Aktualisierung: ab Server 0.30 zuerst nur der Stand.
  Future<void> poll() async {
    if (_inFlight != null) return;
    await _exclusively(() async {
      if (!api.chatPlusEnabled) return _fetch();
      final cursor = await api.chatState(room.scope);
      final unchanged = cursor == _cursor &&
          // Angenommenes muss noch durch den Verlauf ersetzt werden.
          !outbox.forRoom(room).any((item) => item.state == PendingState.sent);
      if (!unchanged || (_olderDue && _olderCheckAllowed)) return _fetch(cursor);
      if (_loadError != null) {
        _loadError = null;
        _notify();
      }
      unawaited(_markRead());
    });
  }

  /// Der Server lehnt den Zugriff beim regelmäßigen Laden dauerhaft ab.
  void pollDenied(ApiException error) {
    _loadError = error.message;
    _dropIfDenied(error);
    _notify();
  }

  Future<void> _fetch([String? cursor]) async {
    if (!_alive) return;
    // Beides vor dem Verlauf: Was danach dazukommt, zeigt der nächste Takt.
    final sent = outbox
        .forRoom(room)
        .where((item) => item.state == PendingState.sent)
        .toList();
    if (cursor == null && api.chatPlusEnabled) {
      try {
        cursor = await api.chatState(room.scope);
      } on ApiException {
        // Der Verlauf selbst sagt, was los ist.
      }
    }
    final data = await room.load(api);
    RecipientCheck? check;
    try {
      check = await checker.check(data.members);
    } on Object {
      // Stört das Lesen nicht; vor dem Senden wird immer erneut geprüft.
    }
    final page = _loadedOlder ? await _withOlder(data.page) : data.page;
    // Währenddessen verlassen oder gesperrt: nichts mehr entschlüsseln.
    final privateJwk = session.privateJwk;
    if (_disposed || privateJwk == null) return;
    _ownFingerprint ??= ownFingerprintFromPrivate(privateJwk);
    _data = data;
    _keyCheck = check;
    _cursor = cursor;
    _loadError = null;
    _hasMore = page.hasMore;
    _messages = ChatDisplayMessage.decryptAll(page.messages, privateJwk, _messages);
    _phase = ChatPhase.ready;
    _openRest(privateJwk);
    outbox.forget(room, sent, data.page.messages);
    _notify();
    final namespace = chatStorageNamespace(api);
    if (check != null && namespace != null) {
      ChatHistoryStore(namespace).write(room.scope, data.page);
    }
    if (api.chatPlusEnabled) {
      unawaited(_markRead());
      unawaited(outbox.flush(room, data));
    }
  }

  /// Setzt schon geladene ältere Abschnitte vor den neuesten, ohne Lücke. Mit
  /// dem Server abgeglichen werden sie nur, wenn der neueste die Änderung nicht
  /// erklärt (etwa eine Löschung weiter oben), sonst in ruhigem Abstand.
  Future<ChatPage> _withOlder(ChatPage newest) async {
    final known = [for (final message in _messages) message.item];
    if (known.isEmpty || newest.messages.isEmpty || !newest.hasMore) {
      _loadedOlder = _olderDue = false;
      return newest;
    }
    final knownIds = {for (final item in known) item.id};
    final newestIds = {for (final item in newest.messages) item.id};
    final explained = !setEquals(
      newestIds,
      knownIds.where((id) => id >= newest.messages.first.id).toSet(),
    );
    final check = !explained || _olderCheckAllowed;
    if (check) _olderCheckedAt = DateTime.now();

    var items = newest.messages;
    var hasMore = true;
    bool reached() => items.first.id <= known.first.id;
    bool joined() => items.any((item) => knownIds.contains(item.id));
    try {
      while (hasMore && !(check ? reached() : joined()) && _alive) {
        final page = await room.loadBefore(api, items.first.id);
        items = [...page.messages, ...items];
        hasMore = page.hasMore && page.messages.isNotEmpty;
      }
    } on ApiException {
      // Das Neueste ist trotzdem da; den Rest gleicht ein späterer Takt ab.
    }
    _olderDue = false;
    if (hasMore && !reached() && joined()) {
      _olderDue = true;
      final first = items.first.id;
      items = [...known.takeWhile((item) => item.id < first), ...items];
      hasMore = _hasMore;
    }
    _loadedOlder = items.length > newest.messages.length;
    return ChatPage(messages: items, hasMore: hasMore);
  }

  /// Lädt bis zu 80 ältere Nachrichten dazu.
  Future<void> loadOlder() async {
    if (!_hasMore || _loadingOlder || !_alive) return;
    _loadingOlder = true;
    _notify();
    try {
      await _exclusively(() async {
        final oldest = _messages.firstOrNull?.item.id;
        if (oldest == null || !_hasMore) return;
        final page = await room.loadBefore(api, oldest);
        final privateJwk = session.privateJwk;
        if (_disposed || privateJwk == null) return;
        _messages = [
          ...ChatDisplayMessage.decryptAll(page.messages, privateJwk, const []),
          ..._messages,
        ];
        _openRest(privateJwk);
        _hasMore = page.hasMore && page.messages.isNotEmpty;
        _loadedOlder = true;
      });
    } on ApiException catch (error) {
      _loadError = error.message;
    } finally {
      _loadingOlder = false;
      _notify();
    }
  }

  void _openRest(Map<String, dynamic> privateJwk) => unawaited(
        ChatDisplayMessage.openInBackground(_messages, privateJwk, () => _alive)
            // Nicht schlimm: Dann entschlüsselt die Anzeige selbst.
            .catchError((_) {}),
      );

  /// Lädt ältere Abschnitte, bis [messageId] dabei ist. `false`, wenn es die
  /// Nachricht nicht mehr gibt oder sie zu weit zurückliegt.
  Future<bool> loadMessage(int messageId) async {
    for (var page = 0; page < 25; page++) {
      while (_loadingOlder) {
        await (_inFlight?.future ?? Future<void>.value());
      }
      if (_messages.any((message) => message.item.id == messageId)) return true;
      final oldest = _messages.firstOrNull?.item.id;
      if (!_hasMore || oldest == null || oldest < messageId) return false;
      await loadOlder();
      if (_messages.firstOrNull?.item.id == oldest) return false;
    }
    return false;
  }

  /// Meldet die neueste angezeigte Nachricht als gelesen; Fehler bleiben still.
  Future<void> _markRead() async {
    final newest = _messages.lastOrNull?.item.id ?? 0;
    final before = _readId;
    if (newest <= before) return;
    _readId = newest;
    try {
      await api.markChatRead(room.scope, newest);
    } on ApiException catch (error) {
      // Nicht erreichbar oder überlastet: Der nächste Takt versucht es erneut.
      if (ChatOutbox.isTemporary(error) && _readId == newest) _readId = before;
    }
  }

  // --- Senden und Aktionen ---

  /// Nimmt [text] an; `true`, sobald er gesendet ist oder sicher wartet. Bei
  /// `false` bleibt der Entwurf beim Aufrufer, der Grund steht in [issue].
  Future<bool> send(
    String text, {
    List<String> mediaIds = const [],
    int? replyTo,
  }) async {
    // Der Grund steht bereits über dem Verlauf.
    if (_busy || text.isEmpty || !session.isUnlocked || blocker != null) return false;
    final data = _data;
    if (data != null && !data.members.any((key) => key.hasKeys)) return false;
    var sent = false;
    await _act(() async {
      try {
        // Warten darf nur, wessen Empfänger dieses Gerät schon kennt.
        if (api.chatPlusEnabled && (_keyCheck != null || _restored)) {
          if (data != null && (await checker.check(data.members)).blocked) {
            throw const RecipientCheckException();
          }
          await outbox.add(room, text, mediaIds: mediaIds, replyTo: replyTo);
          _sends++;
          unawaited(_flushAndReload());
          return sent = true;
        }
        if (data == null) throw const E2eeException('Noch nicht geladen.');
        await room.send(
          api,
          checker,
          data,
          text,
          mediaIds: mediaIds,
          replyTo: replyTo,
        );
        sent = true;
        _sends++;
        await _reload();
        return true;
      } on RecipientCheckException {
        // Was zu prüfen ist, steht nach dem Neuladen über dem Verlauf.
        await _reload();
        _issue = const ChatIssue(ChatProblem.checkFirst);
      } on ApiException catch (error) {
        // Etwa ein neues Mitglied: Der nächste Versuch braucht die neuen
        // Schlüssel.
        if (error.statusCode == 422) await _reload();
        rethrow;
      } on Object {
        _issue = const ChatIssue(ChatProblem.sendFailed);
      }
      return false;
    });
    return sent;
  }

  Future<void> _flushAndReload() async {
    await outbox.flush();
    if (_alive &&
        outbox.forRoom(room).any((item) => item.state == PendingState.sent)) {
      await _reload();
    }
  }

  Future<void> retryPending(PendingChatMessage message) async {
    await outbox.retry(message);
    await _flushAndReload();
  }

  Future<void> discardPending(PendingChatMessage message) => outbox.discard(message);

  /// Eigene Nachricht für alle löschen.
  Future<bool> deleteMessage(int messageId) => _act(() async {
        await api.deleteChatMessage(room.scope, messageId);
        await _reload();
        return true;
      });

  /// [text] ist der entschlüsselte Wortlaut, den die Person vorher gesehen hat.
  Future<bool> reportMessage(int messageId, {required String reason, required String text}) =>
      _act(() async {
        await api.reportChatMessage(room.scope, messageId, reason: reason, text: text);
        return true;
      });

  /// Einzelchat sperren oder freigeben.
  Future<bool> setBlocked({required bool blocked}) => _act(() async {
        final other = room.otherId;
        if (other == null) return false;
        await api.setChatBlocked(other, blocked: blocked);
        _blocked = blocked;
        return true;
      });
}
