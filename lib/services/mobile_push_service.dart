import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wachbuch_mobile/api/client.dart';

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
      final token = await _channel.invokeMethod<String>('getToken');
      final trimmed = token?.trim();
      return trimmed == null || trimmed.isEmpty ? null : trimmed;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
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
  }

  Future<void> clearRegistered() async {
    final prefs = await _instance();
    await prefs.remove(_platformKey);
    await prefs.remove(_tokenKey);
    await prefs.remove(_serverKey);
  }
}

/// Synchronisiert das native Push-Token mit `/api/v1/push/geraete/`.
///
/// - Keine Übertragung im Demo-Modus oder bei deaktiviertem Schalter.
/// - Token-Wechsel meldet das alte Token best-effort ab.
/// - 401/403/404/410 verwerfen die lokale Registrierung.
/// - Abmelden meldet das gespeicherte Token best-effort ab und löscht es lokal.
class MobilePushService {
  MobilePushService({
    required this.api,
    required this.provider,
    required this.store,
  });

  final WachbuchApi api;
  final PushTokenProvider provider;
  final MobilePushStore store;
  bool _syncing = false;

  String get _serverKey {
    final root = api.baseUrl.endsWith('/')
        ? api.baseUrl.substring(0, api.baseUrl.length - 1)
        : api.baseUrl;
    return root;
  }

  Future<void> sync({String appVersion = ''}) async {
    if (_syncing) return;
    _syncing = true;
    try {
      final enabled = await store.readEnabled();
      if (!enabled) return;
      final platform = provider.platform;
      if (platform != 'ios' && platform != 'android') return;
      final token = (await provider.getToken())?.trim();
      if (token == null || token.isEmpty) return;

      final existing = await store.readRegistered();
      if (existing != null &&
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

      try {
        await api.registerPushDevice(
          platform: platform!,
          token: token,
          appVersion: appVersion,
        );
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
    if (path.startsWith('/chat')) return MobilePushDestination.chat;
    if (path.startsWith('/benachrichtigungen')) {
      return MobilePushDestination.notices;
    }
    return MobilePushDestination.notices;
  }
}
