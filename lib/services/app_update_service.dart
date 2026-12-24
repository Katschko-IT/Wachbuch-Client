import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

/// Selbst-Update der Android-Variante „direct“ (APK von app.katschko.de).
///
/// Ablauf, Format und Sicherheitsregeln: `docs/UPDATES.md`. Die Varianten für
/// Google Play und iOS enthalten den nativen Teil nicht; dort bleibt [enabled]
/// falsch und nichts hiervon läuft.
class AppRelease {
  const AppRelease({
    required this.versionCode,
    required this.versionName,
    required this.page,
    required this.apk,
    required this.sha256,
    required this.certSha256,
    this.notes = '',
  });

  static const host = 'app.katschko.de';
  static const _apkPrefix = '/download/staffeta/';
  static const maxNotesLength = 1000;
  static final _hex64 = RegExp(r'^[0-9a-f]{64}$');
  static final _version = RegExp(r'^\d{1,4}\.\d{1,4}\.\d{1,4}$');

  final int versionCode;
  final String versionName;
  final Uri page;
  final Uri apk;
  final String sha256;
  final String certSha256;
  final String notes;

  /// Liest `version.json` streng; jede Abweichung ist ein [FormatException].
  factory AppRelease.parse(String source) {
    final Object? json = jsonDecode(source);
    if (json is! Map<String, dynamic>) {
      throw const FormatException('version.json: kein Objekt');
    }
    String text(String key) {
      final value = json[key];
      if (value is! String || value.isEmpty) {
        throw FormatException('version.json: $key fehlt');
      }
      return value;
    }

    String hex(String key) {
      final value = text(key).toLowerCase();
      if (!_hex64.hasMatch(value)) {
        throw FormatException('version.json: $key ist kein SHA-256');
      }
      return value;
    }

    final code = json['versionCode'];
    if (code is! int || code <= 0) {
      throw const FormatException('version.json: versionCode ungültig');
    }
    final name = text('versionName');
    if (!_version.hasMatch(name)) {
      throw const FormatException('version.json: versionName ungültig');
    }
    final apk = _ownUri(text('apk'));
    if (!apk.path.startsWith(_apkPrefix) || !apk.path.endsWith('.apk')) {
      throw const FormatException('version.json: apk-Pfad unzulässig');
    }
    final notes = json['notes'];
    final cleanNotes = notes is String ? notes.trim() : '';
    return AppRelease(
      versionCode: code,
      versionName: name,
      page: _ownUri(text('url')),
      apk: apk,
      sha256: hex('sha256'),
      certSha256: hex('cert_sha256'),
      notes: cleanNotes.length > maxNotesLength
          ? cleanNotes.substring(0, maxNotesLength)
          : cleanNotes,
    );
  }

  static Uri _ownUri(String value) {
    final uri = Uri.tryParse(value);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host != host ||
        uri.hasPort ||
        uri.userInfo.isNotEmpty) {
      throw const FormatException('version.json: fremde Adresse');
    }
    return uri;
  }
}

enum AppUpdatePhase {
  idle,
  checking,
  checkFailed,
  permissionNeeded,
  downloading,
  verifying,
  installing,
  failed,
}

enum AppUpdateError { network, verification, aborted, install }

class AppUpdateService extends ChangeNotifier {
  AppUpdateService({
    http.Client Function()? clientFactory,
    MethodChannel? channel,
    DateTime Function()? clock,
    Future<int> Function()? installedVersionCode,
    bool? enabled,
  })  : _clientFactory = clientFactory ?? http.Client.new,
        _channel = channel ?? const MethodChannel(channelName),
        _clock = clock ?? DateTime.now,
        _installedVersionCode = installedVersionCode ?? _readVersionCode,
        enabled = enabled ?? isDirectBuild {
    if (this.enabled) _channel.setMethodCallHandler(_onNativeCall);
  }

  static const channelName = 'de.katschko.staffeta/update';
  static const checkInterval = Duration(hours: 24);
  static const _maxManifestBytes = 64 * 1024;
  static const _keyLastAttempt = 'app_update_last_attempt';
  static const _keyAuto = 'app_update_auto';
  static const _keyDismissed = 'app_update_dismissed_code';
  static final manifestUri = Uri.https(AppRelease.host, '/staffeta/version.json');
  static final downloadPage = Uri.https(AppRelease.host, '/staffeta/');

  static bool get isDirectBuild =>
      !kIsWeb && Platform.isAndroid && appFlavor == 'direct';

  static Future<int> _readVersionCode() async =>
      int.parse((await PackageInfo.fromPlatform()).buildNumber);

  final http.Client Function() _clientFactory;
  final MethodChannel _channel;
  final DateTime Function() _clock;
  final Future<int> Function() _installedVersionCode;
  final bool enabled;

  AppUpdatePhase _phase = AppUpdatePhase.idle;
  AppRelease? _available;
  AppUpdateError? _error;
  double? _progress;
  bool _checked = false;
  bool _disposed = false;

  AppUpdatePhase get phase => _phase;

  /// Neuere Version als die installierte, sonst `null`.
  AppRelease? get available => _available;
  AppUpdateError? get error => _error;

  /// Anteil des Downloads (0 bis 1), `null` bei unbekannter Größe.
  double? get progress => _progress;

  /// Mindestens eine Prüfung war seit dem App-Start erfolgreich.
  bool get checked => _checked;

  bool get busy =>
      _phase == AppUpdatePhase.checking ||
      _phase == AppUpdatePhase.downloading ||
      _phase == AppUpdatePhase.verifying ||
      _phase == AppUpdatePhase.installing;

  Future<bool> autoCheckEnabled() async =>
      (await SharedPreferences.getInstance()).getBool(_keyAuto) ?? true;

  Future<void> setAutoCheck(bool value) async =>
      (await SharedPreferences.getInstance()).setBool(_keyAuto, value);

  /// Prüfung beim App-Start: höchstens einmal je [checkInterval] und nur, wenn
  /// sie eingeschaltet ist. Liefert eine Version nur, wenn sie noch nicht mit
  /// „Später“ zurückgestellt wurde.
  Future<AppRelease?> checkOnStart() async {
    if (!enabled) return null;
    final prefs = await SharedPreferences.getInstance();
    if (!(prefs.getBool(_keyAuto) ?? true)) return null;
    final last = prefs.getInt(_keyLastAttempt);
    if (last != null) {
      final age = _clock().difference(DateTime.fromMillisecondsSinceEpoch(last));
      // Eine Uhr, die zurückgestellt wurde, darf die Prüfung nicht sperren.
      if (!age.isNegative && age < checkInterval) return null;
    }
    await check();
    final release = _available;
    if (release == null || prefs.getInt(_keyDismissed) == release.versionCode) {
      return null;
    }
    return release;
  }

  /// Fragt `version.json` ab. Gesendet wird keine Version und keine Kennung.
  Future<void> check() async {
    if (!enabled || busy) return;
    _set(AppUpdatePhase.checking);
    final client = _clientFactory();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_keyLastAttempt, _clock().millisecondsSinceEpoch);
      final body = await _loadManifest(client).timeout(const Duration(seconds: 15));
      final release = AppRelease.parse(body);
      final installed = await _installedVersionCode();
      _available = release.versionCode > installed ? release : null;
      _checked = true;
      _set(AppUpdatePhase.idle);
    } catch (error) {
      debugPrint('Update-Prüfung fehlgeschlagen: $error');
      _set(AppUpdatePhase.checkFailed);
    } finally {
      client.close();
    }
  }

  Future<String> _loadManifest(http.Client client) async {
    final request = http.Request('GET', manifestUri)
      ..followRedirects = false
      ..headers['User-Agent'] = 'Staffeta (Android)';
    final response = await client.send(request);
    if (response.statusCode != 200) {
      throw HttpException('HTTP ${response.statusCode}');
    }
    final bytes = <int>[];
    await for (final chunk in response.stream) {
      bytes.addAll(chunk);
      if (bytes.length > _maxManifestBytes) {
        throw const FormatException('version.json zu groß');
      }
    }
    return utf8.decode(bytes);
  }

  /// „Später“: diese Version beim Start nicht mehr anbieten. Unter „Konto“
  /// bleibt sie sichtbar, eine neuere Version wird wieder angeboten.
  Future<void> dismiss(AppRelease release) async =>
      (await SharedPreferences.getInstance())
          .setInt(_keyDismissed, release.versionCode);

  /// Startet Download, Prüfung und Installation. Alles Sicherheitsrelevante
  /// prüft der native Teil an der geladenen Datei.
  Future<void> install() async {
    final release = _available;
    if (!enabled || busy || release == null) return;
    try {
      final allowed = await _channel.invokeMethod<bool>('canInstall') ?? false;
      if (!allowed) {
        _set(AppUpdatePhase.permissionNeeded);
        return;
      }
      _progress = null;
      _set(AppUpdatePhase.downloading);
      await _channel.invokeMethod<void>('install', {
        'apk': release.apk.toString(),
        'sha256': release.sha256,
        'certSha256': release.certSha256,
      });
    } on PlatformException {
      _fail(AppUpdateError.install);
    } on MissingPluginException {
      _fail(AppUpdateError.install);
    }
  }

  Future<void> openInstallSettings() async {
    try {
      await _channel.invokeMethod<bool>('openInstallSettings');
    } on PlatformException {
      _fail(AppUpdateError.install);
    }
    if (_phase == AppUpdatePhase.permissionNeeded) _set(AppUpdatePhase.idle);
  }

  Future<void> cancel() async {
    _set(AppUpdatePhase.idle);
    try {
      await _channel.invokeMethod<void>('cancel');
    } on PlatformException {
      // Schon beendet.
    }
  }

  Future<bool> openDownloadPage() =>
      launchUrl(downloadPage, mode: LaunchMode.externalApplication);

  Future<void> _onNativeCall(MethodCall call) async {
    final args = call.arguments;
    if (call.method != 'onState' || args is! Map) return;
    // Nach „Abbrechen“ noch eintreffende Meldungen ignorieren.
    if (_phase != AppUpdatePhase.downloading &&
        _phase != AppUpdatePhase.verifying &&
        _phase != AppUpdatePhase.installing) {
      return;
    }
    switch (args['state']) {
      case 'downloading':
        final received = args['received'];
        final total = args['total'];
        _progress = received is int && total is int && total > 0
            ? (received / total).clamp(0, 1).toDouble()
            : null;
        _set(AppUpdatePhase.downloading);
      case 'verifying':
        _set(AppUpdatePhase.verifying);
      case 'installing':
        _set(AppUpdatePhase.installing);
      case 'idle':
        _set(AppUpdatePhase.idle);
      case 'error':
        _fail(switch (args['code']) {
          'network' => AppUpdateError.network,
          'aborted' => AppUpdateError.aborted,
          'install' => AppUpdateError.install,
          _ => AppUpdateError.verification,
        });
    }
  }

  void _fail(AppUpdateError error) {
    _error = error;
    _set(AppUpdatePhase.failed);
  }

  void _set(AppUpdatePhase phase) {
    if (_disposed) return;
    _phase = phase;
    if (phase != AppUpdatePhase.failed) _error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    if (enabled) _channel.setMethodCallHandler(null);
    super.dispose();
  }
}
