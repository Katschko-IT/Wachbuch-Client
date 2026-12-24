import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wachbuch_mobile/ui/server_page.dart';

/// Information about an available update
class UpdateInfo {
  final bool hasUpdate;
  final String currentVersion;
  final String latestVersion;
  final int? versionCode;
  final String platform;
  final DateTime? releaseDate;
  final List<ChangelogEntry> changelog;
  final String? downloadUrl;
  final bool forceUpdate;
  final String? minRequiredVersion;

  const UpdateInfo({
    required this.hasUpdate,
    required this.currentVersion,
    required this.latestVersion,
    this.versionCode,
    required this.platform,
    this.releaseDate,
    required this.changelog,
    this.downloadUrl,
    this.forceUpdate = false,
    this.minRequiredVersion,
  });

  /// Download-Adresse, nur wenn sie HTTPS nutzt. Der Server bestimmt sie und
  /// darf damit keine anderen App-Schemata oder HTTP-Downloads auslösen.
  Uri? get downloadUri {
    final uri = Uri.tryParse(downloadUrl ?? '');
    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty
        ? uri
        : null;
  }

  factory UpdateInfo.fromJson(Map<String, dynamic> json) {
    return UpdateInfo(
      hasUpdate: json['has_update'] as bool? ?? false,
      currentVersion: json['current_version'] as String? ?? '',
      latestVersion: json['latest_version'] as String? ?? '',
      versionCode: json['version_code'] as int?,
      platform: json['platform'] as String? ?? '',
      releaseDate: json['release_date'] != null
          ? DateTime.parse(json['release_date'] as String)
          : null,
      changelog: (json['changelog'] as List<dynamic>?)
          ?.map((e) => ChangelogEntry.fromJson(e as Map<String, dynamic>))
          .toList() ?? [],
      downloadUrl: json['download_url'] as String?,
      forceUpdate: json['force_update'] as bool? ?? false,
      minRequiredVersion: json['min_required_version'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'has_update': hasUpdate,
    'current_version': currentVersion,
    'latest_version': latestVersion,
    'version_code': versionCode,
    'platform': platform,
    'release_date': releaseDate?.toIso8601String(),
    'changelog': changelog.map((e) => e.toJson()).toList(),
    'download_url': downloadUrl,
    'force_update': forceUpdate,
    'min_required_version': minRequiredVersion,
  };
}

/// A single changelog entry for a version
class ChangelogEntry {
  final String version;
  final String date;
  final List<String> changes;

  const ChangelogEntry({
    required this.version,
    required this.date,
    required this.changes,
  });

  factory ChangelogEntry.fromJson(Map<String, dynamic> json) {
    return ChangelogEntry(
      version: json['version'] as String? ?? '',
      date: json['date'] as String? ?? '',
      changes: (json['changes'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ?? [],
    );
  }

  Map<String, dynamic> toJson() => {
    'version': version,
    'date': date,
    'changes': changes,
  };
}

/// Service for checking app updates
class UpdateService {
  static const String _checkUpdateUrl = '/api/v1/check-update/';
  static const String _lastUpdateCheckKey = 'last_update_check';
  static const String _lastUpdateServerKey = 'last_update_check_server';
  static const String _ignoredVersionKey = 'ignored_update_version';
  static const String _forcedUpdateKey = 'forced_update';
  static const Duration _updateCheckInterval = Duration(hours: 24);

  final String baseUrl;
  final http.Client client;

  /// Öffnet den Download im Browser; in Tests ersetzbar.
  final ServerPageOpener openPage;

  UpdateService({
    required this.baseUrl,
    http.Client? client,
    this.openPage = openServerPageExternally,
  }) : client = client ?? http.Client();

  /// Check if there's an update available
  ///
  /// Ein gemeldetes Pflicht-Update bleibt gespeichert und gilt bei jedem Start
  /// weiter, bis der Server es zurücknimmt oder die App aktualisiert ist. Die
  /// Sperrzeit und „Version überspringen“ gelten nur für freiwillige Hinweise.
  Future<UpdateInfo?> checkForUpdates() async {
    UpdateInfo? forced;
    try {
      // Get current app version
      final packageInfo = await PackageInfo.fromPlatform();
      final currentVersion = packageInfo.version;
      final platform = _getPlatform();

      final prefs = await SharedPreferences.getInstance();
      forced = _storedForcedUpdate(prefs, currentVersion);

      // Rate limiting: at most one network check per interval and server.
      final lastServer = prefs.getString(_lastUpdateServerKey);
      final lastCheck =
          DateTime.tryParse(prefs.getString(_lastUpdateCheckKey) ?? '');
      if (!prefs.containsKey(_forcedUpdateKey) &&
          lastCheck != null &&
          (lastServer == null || lastServer == baseUrl)) {
        final age = DateTime.now().difference(lastCheck);
        if (!age.isNegative && age < _updateCheckInterval) {
          return null; // Too soon to check again
        }
      }

      // Make request to server
      final uri = Uri.parse(
        '$baseUrl$_checkUpdateUrl?current_version=$currentVersion&platform=$platform',
      );

      final response = await client
          .get(uri)
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;

        if (data['ok'] as bool? ?? false) {
          final updateInfo = UpdateInfo.fromJson(data);

          // Save last check time
          await prefs.setString(_lastUpdateCheckKey, DateTime.now().toIso8601String());
          await prefs.setString(_lastUpdateServerKey, baseUrl);

          if (updateInfo.hasUpdate && updateInfo.forceUpdate) {
            await prefs.setString(
              _forcedUpdateKey,
              jsonEncode({
                'server': baseUrl,
                'installed': currentVersion,
                'info': updateInfo.toJson(),
              }),
            );
            return updateInfo;
          }
          forced = null;
          await prefs.remove(_forcedUpdateKey);

          // Honour a previously ignored version. `ignoreUpdate()` stores the
          // *latest* (offered) version, so the comparison must be against the
          // version the server just reported — not the installed version.
          final ignoredVersion = prefs.getString(_ignoredVersionKey);
          if (ignoredVersion != null &&
              ignoredVersion.isNotEmpty &&
              ignoredVersion == updateInfo.latestVersion) {
            return null; // User ignored this version
          }

          return updateInfo;
        }
      }
    } catch (e) {
      debugPrint('Failed to check for updates: $e');
    }
    return forced;
  }

  /// Zuletzt gemeldetes Pflicht-Update dieses Servers, solange noch dieselbe
  /// App-Version installiert ist.
  UpdateInfo? _storedForcedUpdate(SharedPreferences prefs, String installed) {
    try {
      final stored = jsonDecode(prefs.getString(_forcedUpdateKey) ?? 'null');
      if (stored is! Map ||
          stored['server'] != baseUrl ||
          stored['installed'] != installed) {
        return null;
      }
      return UpdateInfo.fromJson(stored['info'] as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  /// Mark an update as ignored by the user
  Future<void> ignoreUpdate(String version) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_ignoredVersionKey, version);
  }

  /// Check if the current version is below the minimum required version
  Future<bool> isVersionForced() async {
    try {
      final updateInfo = await checkForUpdates();
      if (updateInfo != null && updateInfo.forceUpdate) {
        return true;
      }
    } catch (e) {
      debugPrint('Failed to check forced update: $e');
    }
    return false;
  }

  /// Open the download URL in a browser, `false` if that is not possible.
  /// Ohne `canLaunchUrl`: Das meldet ab Android 11 ohne `queries`-Eintrag im
  /// Manifest auch dann `false`, wenn ein Browser vorhanden ist.
  Future<bool> openDownloadUrl(UpdateInfo updateInfo) async {
    final uri = updateInfo.downloadUri;
    return uri != null && await openPage(uri);
  }

  /// Get the current platform
  String _getPlatform() {
    if (Platform.isAndroid) {
      return 'android';
    } else if (Platform.isIOS) {
      return 'ios';
    } else {
      return 'web';
    }
  }
}
