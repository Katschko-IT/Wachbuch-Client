import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/services/crew_reminder_service.dart'
    show reminderIdFor;

/// Ziel einer Push-Benachrichtigung innerhalb der App.
///
/// Akzeptiert ausschließlich bekannte relative Pfade des eigenen Servers;
/// externe URLs oder unbekannte Pfade fallen sicher auf [notices] zurück.
enum MobilePushDestination {
  overview,
  handovers,
  defects,
  assets,
  checklists,
  coffee,
  calendar,
  readingObligations,
  pinboard,
  chat,
  privateChat,
  groupChat,
  notices,
}

/// Schnittstelle für natives FCM-/APNs-Token-Handling.
///
/// Die Standardimplementierung ([MethodChannelPushTokenProvider]) spricht über
/// einen `MethodChannel`, damit die App ohne eingebundene Firebase-/APNs-Schlüssel
/// weiter sauber baut und läuft (fail-safe bei `MissingPluginException`).
abstract class PushTokenProvider {
  /// `'ios'`, `'android'` oder `null`, falls die Plattform kein Push anbietet.
  String? get platform;

  Future<String?> getToken();

  /// Verwirft das Token auf dem Gerät und beim Anbieter (Abmelden, Schalter aus).
  Future<void> deleteToken();

  /// Unterhaltung, die gerade offen ist: für sie keine Meldung anzeigen.
  Future<void> setOpenConversation(String? path);

  Stream<String> get onTokenRefresh;

  Stream<String> get onNotificationUrl;

  Future<String?> getInitialNotificationUrl();
}

/// Standard-Provider über `MethodChannel('de.katschko.staffeta/push')`.
class MethodChannelPushTokenProvider implements PushTokenProvider {
  MethodChannelPushTokenProvider({
    MethodChannel? channel,
    String? platformOverride,
  })  : _channel = channel ?? const MethodChannel(channelName),
        _platformOverride = platformOverride;

  static const String channelName = 'de.katschko.staffeta/push';

  /// Offline antworten Google und Apple unter Umständen lange nicht. Ein später
  /// eintreffendes Token kommt über [onTokenRefresh].
  static const _tokenTimeout = Duration(seconds: 30);

  final MethodChannel _channel;
  final String? _platformOverride;
  final StreamController<String> _tokenRefreshController =
      StreamController<String>.broadcast();
  final StreamController<String> _notificationUrlController =
      StreamController<String>.broadcast();
  bool _handlerInstalled = false;

  void _ensureHandler() {
    if (_handlerInstalled) return;
    _handlerInstalled = true;
    _channel.setMethodCallHandler((call) async {
      final arg = call.arguments;
      final value = arg is String
          ? arg.trim()
          : (arg is Map ? (arg['token'] ?? arg['url'])?.toString().trim() : null);
      if (value == null || value.isEmpty) return;
      if (call.method == 'onTokenRefresh') {
        _tokenRefreshController.add(value);
      } else if (call.method == 'onNotificationUrl') {
        _notificationUrlController.add(value);
      }
    });
  }

  @override
  String? get platform {
    if (_platformOverride != null) return _platformOverride;
    if (kIsWeb) return null;
    return switch (defaultTargetPlatform) {
      TargetPlatform.iOS => 'ios',
      TargetPlatform.android => 'android',
      _ => null,
    };
  }

  @override
  Future<String?> getToken() async {
    if (platform == null) return null;
    _ensureHandler();
    try {
      final token = await _channel
          .invokeMethod<String>('getToken')
          .timeout(_tokenTimeout, onTimeout: () => null);
      final trimmed = token?.trim();
      return trimmed == null || trimmed.isEmpty ? null : trimmed;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<void> deleteToken() => _send('deleteToken');

  @override
  Future<void> setOpenConversation(String? path) =>
      _send('setOpenConversation', path);

  Future<void> _send(String method, [Object? argument]) async {
    if (platform == null) return;
    try {
      await _channel.invokeMethod<void>(method, argument);
    } on MissingPluginException {
      // Ohne Push im Build gibt es nichts zu tun.
    } on PlatformException {
      // Best effort: Der Server kennt das Token nach dem Abmelden nicht mehr.
    }
  }

  @override
  Future<String?> getInitialNotificationUrl() async {
    if (platform == null) return null;
    _ensureHandler();
    try {
      final url = await _channel.invokeMethod<String>('getInitialNotificationUrl');
      final trimmed = url?.trim();
      return trimmed == null || trimmed.isEmpty ? null : trimmed;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  @override
  Stream<String> get onTokenRefresh {
    _ensureHandler();
    return _tokenRefreshController.stream;
  }

  @override
  Stream<String> get onNotificationUrl {
    _ensureHandler();
    return _notificationUrlController.stream;
  }
}

/// Gespeicherter Zustand einer Push-Registrierung.
class PushRegistration {
  const PushRegistration({
    required this.platform,
    required this.token,
    required this.serverKey,
  });

  final String platform;
  final String token;
  final String serverKey;
}

/// Lokaler Speicher (Schalter + zuletzt registriertes Token).
class MobilePushStore {
  MobilePushStore({SharedPreferences? prefs}) : _prefs = prefs;

  static const _enabledKey = 'staffeta_push_enabled';
  static const _platformKey = 'staffeta_push_platform';
  static const _tokenKey = 'staffeta_push_token';
  static const _serverKey = 'staffeta_push_server';
  static const _registeredAtKey = 'staffeta_push_registered_at';

  /// So oft meldet sich ein unverändertes Gerät neu an. Der Server entfernt
  /// Geräte auch von sich aus (etwa bei gesperrtem Konto); die App erfährt das
  /// nicht.
  static const _renewAfter = Duration(days: 1);

  SharedPreferences? _prefs;

  Future<SharedPreferences> _instance() async =>
      _prefs ??= await SharedPreferences.getInstance();

  Future<bool> readEnabled() async {
    final prefs = await _instance();
    return prefs.getBool(_enabledKey) ?? true;
  }

  Future<void> writeEnabled(bool enabled) async {
    final prefs = await _instance();
    await prefs.setBool(_enabledKey, enabled);
  }

  Future<PushRegistration?> readRegistered() async {
    final prefs = await _instance();
    final platform = prefs.getString(_platformKey);
    final token = prefs.getString(_tokenKey);
    final serverKey = prefs.getString(_serverKey);
    if (platform == null ||
        platform.isEmpty ||
        token == null ||
        token.isEmpty ||
        serverKey == null ||
        serverKey.isEmpty) {
      return null;
    }
    return PushRegistration(
      platform: platform,
      token: token,
      serverKey: serverKey,
    );
  }

  Future<void> writeRegistered(PushRegistration registration) async {
    final prefs = await _instance();
    await prefs.setString(_platformKey, registration.platform);
    await prefs.setString(_tokenKey, registration.token);
    await prefs.setString(_serverKey, registration.serverKey);
    await prefs.setInt(_registeredAtKey, DateTime.now().millisecondsSinceEpoch);
  }

  Future<bool> registeredRecently() async {
    final prefs = await _instance();
    final age = DateTime.now().millisecondsSinceEpoch -
        (prefs.getInt(_registeredAtKey) ?? 0);
    return age >= 0 && age < _renewAfter.inMilliseconds;
  }

  /// Der nächste Abgleich meldet das Gerät neu an, auch nach einem Neustart.
  Future<void> expireRegistration() async {
    final prefs = await _instance();
    await prefs.remove(_registeredAtKey);
  }

  Future<void> clearRegistered() async {
    final prefs = await _instance();
    await prefs.remove(_platformKey);
    await prefs.remove(_tokenKey);
    await prefs.remove(_serverKey);
    await prefs.remove(_registeredAtKey);
  }
}

/// Synchronisiert das native Push-Token mit `/api/v1/push/geraete/`.
///
/// - Keine Übertragung im Demo-Modus, bei deaktiviertem Schalter oder ohne
///   Benachrichtigungserlaubnis; erst mit beidem entsteht überhaupt ein Token.
/// - Token-Wechsel meldet das alte Token best-effort ab.
/// - 401/403/404/410 verwerfen die lokale Registrierung.
/// - Abmelden meldet das gespeicherte Token best-effort ab und löscht es lokal.
class MobilePushService {
  MobilePushService({
    required this.api,
    required this.provider,
    required this.store,
    this.notificationsAllowed,
  });

  final WachbuchApi api;
  final PushTokenProvider provider;
  final MobilePushStore store;

  /// Erlaubt das System Benachrichtigungen? Ohne Angabe gilt „ja“.
  final Future<bool> Function()? notificationsAllowed;
  bool _syncing = false;

  String get _serverKey {
    final root = api.baseUrl.endsWith('/')
        ? api.baseUrl.substring(0, api.baseUrl.length - 1)
        : api.baseUrl;
    // An das Konto gebunden: Nach einem Kontowechsel auf demselben Server muss
    // das unveränderte Geräte-Token für das neue Konto registriert werden.
    return '$root|${reminderIdFor(api.token ?? '')}';
  }

  Future<void>? _running;

  Future<void> sync({String appVersion = ''}) async {
    if (_syncing) return;
    await (_running = _sync(appVersion));
  }

  /// Nach einem Passwortwechsel: Der Server hat Push auf allen Geräten beendet,
  /// auch auf diesem. Ohne neue Anmeldung blieben Meldungen still aus.
  Future<void> registerAgain({String appVersion = ''}) async {
    try {
      // Ein laufender Abgleich kann noch vor dem Wechsel angemeldet haben.
      await _running;
    } catch (_) {
      // Darum kümmert sich, wer ihn gestartet hat.
    }
    // Scheitert der Abgleich, holt ihn die Rückkehr in die App nach.
    await store.expireRegistration();
    await sync(appVersion: appVersion);
  }

  Future<void> _sync(String appVersion) async {
    _syncing = true;
    try {
      final enabled = await store.readEnabled();
      if (!enabled) return;
      final platform = provider.platform;
      if (platform != 'ios' && platform != 'android') return;
      if (await notificationsAllowed?.call() == false) {
        // Erlaubnis entzogen: nichts mehr an Google oder Apple schicken.
        if (await store.readRegistered() != null) await unregisterOnLogout();
        return;
      }
      final token = (await provider.getToken())?.trim();
      if (token == null || token.isEmpty) return;
      // Währenddessen abgeschaltet oder abgemeldet.
      if (api.sessionEnded || !await store.readEnabled()) return;

      final existing = await store.readRegistered();
      if (existing != null &&
          await store.registeredRecently() &&
          existing.serverKey == _serverKey &&
          existing.platform == platform &&
          existing.token == token) {
        return;
      }

      if (existing != null &&
          (existing.token != token || existing.platform != platform)) {
        try {
          await api.unregisterPushDevice(
            platform: existing.platform,
            token: existing.token,
          );
        } catch (_) {
          // Die Abmeldung des alten Tokens darf die neue Registrierung nicht blockieren.
        }
      }

      // Während der Abfrage abgemeldet: das Gerät nicht mehr anmelden.
      if (api.sessionEnded) return;
      try {
        await api.registerPushDevice(
          platform: platform!,
          token: token,
          appVersion: appVersion,
        );
        // Währenddessen abgeschaltet oder abgemeldet: Diese Anmeldung kannte
        // `unregisterOnLogout` noch nicht.
        if (api.sessionEnded || !await store.readEnabled()) {
          try {
            await api.unregisterPushDevice(platform: platform, token: token);
          } catch (_) {
            // Lokal bleibt nichts gespeichert; das Token ist schon gelöscht.
          }
          return;
        }
        await store.writeRegistered(
          PushRegistration(
            platform: platform,
            token: token,
            serverKey: _serverKey,
          ),
        );
      } on ApiException catch (error) {
        if (error.statusCode == 401 ||
            error.statusCode == 403 ||
            error.statusCode == 404 ||
            error.statusCode == 410) {
          await store.clearRegistered();
        }
        if (error.isSessionInvalid) rethrow;
      }
    } finally {
      _syncing = false;
    }
  }

  Future<void> setEnabled(bool enabled, {String appVersion = ''}) async {
    await store.writeEnabled(enabled);
    if (enabled) {
      await sync(appVersion: appVersion);
      return;
    }
    await unregisterOnLogout();
  }

  Future<void> unregisterOnLogout() async {
    final existing = await store.readRegistered();
    if (existing != null) {
      try {
        await api.unregisterPushDevice(
          platform: existing.platform,
          token: existing.token,
        );
      } catch (_) {
        // Offline-Abmeldung muss lokal trotzdem vollständig abschließen.
      }
    }
    await store.clearRegistered();
    await provider.deleteToken();
  }

  static final _privateChatPath = RegExp(r'^/chat/privat/(?:(\d{1,15})/?)?$');
  static final _groupChatPath = RegExp(r'^/chat/gruppe/(?:(\d{1,15})/?)?$');

  /// Nummer der Unterhaltung, wenn [url] auf einen Einzel- oder Gruppenchat zeigt.
  static int? conversationId(String? url) {
    final pattern = switch (resolveRoute(url)) {
      MobilePushDestination.privateChat => _privateChatPath,
      MobilePushDestination.groupChat => _groupChatPath,
      _ => null,
    };
    if (pattern == null) return null;
    final path = Uri.parse(url!.trim()).path;
    return int.tryParse(pattern.firstMatch(path)?.group(1) ?? '');
  }

  /// Ordnet einen relativen Server-Pfad sicher einem App-Ziel zu.
  /// Externe URLs (fremder Host/Schema) werden nie übernommen.
  static MobilePushDestination resolveRoute(String? url) {
    final raw = url?.trim() ?? '';
    if (raw.isEmpty || !raw.startsWith('/') || raw.startsWith('//')) {
      return MobilePushDestination.notices;
    }
    final parsed = Uri.tryParse(raw);
    if (parsed == null || parsed.hasScheme || parsed.hasAuthority) {
      return MobilePushDestination.notices;
    }
    final path = parsed.path;
    if (path.startsWith('/uebersicht')) return MobilePushDestination.overview;
    if (path.startsWith('/uebergaben')) return MobilePushDestination.handovers;
    if (path.startsWith('/maengel')) return MobilePushDestination.defects;
    if (path.startsWith('/fuhrpark') || path.startsWith('/geraete')) {
      return MobilePushDestination.assets;
    }
    if (path.startsWith('/checklisten')) return MobilePushDestination.checklists;
    if (path.startsWith('/kaffeekasse')) return MobilePushDestination.coffee;
    if (path.startsWith('/kalender')) return MobilePushDestination.calendar;
    if (path.startsWith('/dienstanweisungen')) {
      return MobilePushDestination.readingObligations;
    }
    if (path.startsWith('/pinnwand')) return MobilePushDestination.pinboard;
    if (_privateChatPath.hasMatch(path)) {
      return MobilePushDestination.privateChat;
    }
    if (_groupChatPath.hasMatch(path)) return MobilePushDestination.groupChat;
    if (path == '/chat' || path == '/chat/') return MobilePushDestination.chat;
    if (path.startsWith('/benachrichtigungen')) {
      return MobilePushDestination.notices;
    }
    return MobilePushDestination.notices;
  }
}
