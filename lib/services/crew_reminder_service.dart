import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/l10n/generated/app_localizations.dart';
import 'package:wachbuch_mobile/models/crew_notice.dart';

/// Erinnert die Besatzung, wenn ein Fahrzeug nach der Desinfektion
/// freigegeben werden kann.
///
/// Der Server gibt Fahrzeuge nie automatisch frei. Die App fragt die laufenden
/// Sperren der eigenen Fahrzeuge ab und plant zur Sperrzeit (`locked_until`)
/// eine **lokale** Benachrichtigung – sie erscheint auch bei geschlossener App
/// und ohne Netz. Eine Sperre ohne `locked_until` plant nichts. Zusätzlich
/// zeigt sie neue Einträge aus dem Posteingang an, sofern dieselbe Sperre
/// nicht schon lokal erinnert wurde – aber nur bekannte Arten
/// ([CrewNotice.shownKinds]: ab App 1.2 auch Fristen-Erinnerungen,
/// Wochenübersicht, Lesefristen, MPG-Einweisung und technische Hinweise);
/// andere bleiben ungelesen auf dem Server. Gemeldet wird genau jeder
/// angezeigte Hinweis einzeln (`/benachrichtigungen/<id>/gelesen/`).
///
/// Hinweise, deren Text eine Person nennen kann
/// ([CrewNotice.personalDetailKinds], z. B. fehlende MPG-Einweisung),
/// erscheinen auf dem Gerät nur mit Titel und neutralem Text, damit kein
/// Name auf dem Sperrbildschirm steht; den vollen Text zeigt „Hinweise“.
class CrewReminderService {
  CrewReminderService({
    required this.api,
    required this.scheduler,
    required this.store,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final WachbuchApi api;
  final ReminderScheduler scheduler;
  final ReminderStore store;
  final DateTime Function() _clock;
  bool _syncing = false;
  bool _permissionRequested = false;
  String? _userKey;

  /// Schlüssel für „schon angezeigt“: Server + `user.id` aus `/me/`, damit
  /// eine neue Anmeldung desselben Kontos (neues Token) nichts wiederholt.
  Future<String?> _resolveUserKey() async {
    final cached = _userKey;
    if (cached != null) return cached;
    final me = await api.me();
    final id = (me['user'] as Map?)?['id']?.toString().trim();
    if (id == null || id.isEmpty) return null;
    return _userKey = '${api.baseUrl}|$id';
  }

  /// Plant fällige Erinnerungen und zeigt neue Hinweise. Fehler (offline,
  /// alter Server) lassen bestehende Planungen unverändert. Eine ungültige
  /// Sitzung (401, 403 ohne Wachenzugang) entfernt alle Planungen und wird
  /// als [ApiException] weitergeworfen.
  Future<void> sync() async {
    if (_syncing) return;
    _syncing = true;
    try {
      if (!_permissionRequested) {
        _permissionRequested = true;
        await scheduler.requestPermission();
      }
      // Ohne Benachrichtigungserlaubnis nichts planen und nichts als gelesen
      // melden. Frühere Planungen verfallen, damit sie nicht als bereits
      // erinnert gelten; nach der Freigabe plant der nächste Lauf neu.
      final allowed = await scheduler.notificationsAllowed();
      if (!allowed) await clear();
      final now = _clock().toUtc();
      final scheduled = await store.readScheduled();

      final List<VehicleLock> locks;
      try {
        locks = await api.vehicleLocks();
      } on ApiException catch (error) {
        if (error.isSessionInvalid) rethrow;
        return;
      }
      // Während der Abfrage abgemeldet: nichts mehr für dieses Konto planen.
      if (api.sessionEnded) return;
      for (final lock in locks) {
        final at = lock.lockedUntil!;
        if (!allowed || !at.isAfter(now)) continue;
        if (scheduled[lock.key] != at) {
          await scheduler.schedule(
            id: reminderIdFor(lock.key),
            title: lock.title,
            body: lock.body,
            at: at,
          );
          scheduled[lock.key] = at;
        }
      }
      // Sperren, die vor Ablauf weggefallen sind (z. B. neu desinfiziert oder
      // anders freigegeben), nicht mehr erinnern. Bereits fällige Einträge
      // bleiben stehen, damit eine angezeigte Nachricht sichtbar bleibt.
      final active = locks.map((lock) => lock.key).toSet();
      for (final entry in scheduled.entries.toList()) {
        if (!active.contains(entry.key) && entry.value.isAfter(now)) {
          await scheduler.cancel(reminderIdFor(entry.key));
          scheduled.remove(entry.key);
        }
      }
      await store.writeScheduled(_pruneScheduled(scheduled, now));
      if (api.sessionEnded) {
        await clear();
        return;
      }

      final List<CrewNotice> notices;
      try {
        notices = await api.crewNotices();
      } on ApiException catch (error) {
        if (error.isSessionInvalid) rethrow;
        return;
      }
      final unread = notices
          .where((notice) =>
              !notice.read && notice.key.isNotEmpty && notice.isShownKind)
          .toList(growable: false);
      if (!allowed || unread.isEmpty) return;
      final String? userKey;
      try {
        userKey = await _resolveUserKey();
      } on ApiException catch (error) {
        if (error.isSessionInvalid) rethrow;
        return;
      }
      // Ohne bekannte Benutzer-ID lieber nichts zeigen als doppelt.
      if (userKey == null) return;
      final shown = await store.readShown(userKey);
      for (final notice in unread) {
        if (api.sessionEnded) return;
        if (!shown.contains(notice.key)) {
          final localAt = scheduled[notice.key];
          final alreadyRemindedLocally =
              localAt != null && !localAt.isAfter(now);
          if (!alreadyRemindedLocally) {
            final displayed = await scheduler.show(
              id: reminderIdFor(notice.key),
              title: notice.title,
              body: notice.mayNamePerson
                  ? deviceLocalizations().noticePrivateBody
                  : notice.body,
              channel: notice.kind == CrewNotice.vehicleReady
                  ? ReminderChannel.vehicleRelease
                  : ReminderChannel.stationNotices,
            );
            // Nicht angezeigt: ungelesen lassen, nächster Lauf versucht es neu.
            if (!displayed) continue;
          }
          shown.add(notice.key);
          await store.writeShown(userKey, shown);
        }
        await _markRead(notice);
      }
    } on ApiException catch (error) {
      if (error.isSessionInvalid) {
        // Sitzung ungültig: nichts mehr für dieses Konto erinnern und den
        // Fehler an die App weitergeben, damit sie abmeldet.
        await clear();
        rethrow;
      }
      debugPrint('Erinnerungen konnten nicht synchronisiert werden: $error');
    } catch (error) {
      debugPrint('Erinnerungen konnten nicht synchronisiert werden: $error');
    } finally {
      _syncing = false;
    }
  }

  /// Dem Server melden, dass der Hinweis angezeigt wurde. Netz- und
  /// Serverfehler sind unkritisch (die lokale Liste verhindert Wiederholung).
  Future<void> _markRead(CrewNotice notice) async {
    if (notice.id <= 0) return;
    try {
      await api.markCrewNoticeRead(notice.id);
    } on ApiException catch (error) {
      if (error.isSessionInvalid) rethrow;
    }
  }

  /// Beim Abmelden oder Serverwechsel: geplante Erinnerungen entfernen.
  /// Die Liste „schon angezeigt“ ist pro Benutzer und bleibt erhalten.
  Future<void> clear() async {
    final scheduled = await store.readScheduled();
    for (final key in scheduled.keys) {
      await scheduler.cancel(reminderIdFor(key));
    }
    await store.clear();
  }

  Map<String, DateTime> _pruneScheduled(Map<String, DateTime> map, DateTime now) {
    // Einträge, die länger als einen Tag zurückliegen, werden nicht mehr gebraucht.
    final cutoff = now.subtract(const Duration(days: 1));
    return {
      for (final entry in map.entries)
        if (entry.value.isAfter(cutoff)) entry.key: entry.value,
    };
  }
}

/// Texte in der Sprache des Geräts (ohne BuildContext), Deutsch als Rückfall.
AppLocalizations deviceLocalizations() {
  final locale = PlatformDispatcher.instance.locale;
  return lookupAppLocalizations(
    AppLocalizations.supportedLocales.any(
      (supported) => supported.languageCode == locale.languageCode,
    )
        ? Locale(locale.languageCode)
        : const Locale('de'),
  );
}

/// Stabile, positive 31-Bit-ID je Ereignisschlüssel (FNV-1a).
int reminderIdFor(String key) {
  var hash = 0x811c9dc5;
  for (final unit in key.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  return hash & 0x7fffffff;
}

/// Benachrichtigungskanal: Fahrzeugfreigabe (wie 1.1) oder die übrigen
/// Hinweise der Wache (Fristen, Lesefristen …, ab 1.2), damit sich beide in
/// den Systemeinstellungen getrennt stummschalten lassen.
enum ReminderChannel { vehicleRelease, stationNotices }

/// Abstraktion über die Plattform-Benachrichtigungen (für Tests ersetzbar).
abstract class ReminderScheduler {
  Future<void> requestPermission();

  /// Darf die App laut System gerade Benachrichtigungen anzeigen?
  Future<bool> notificationsAllowed();
  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required DateTime at,
  });

  /// `true`, wenn die Benachrichtigung an das System übergeben wurde.
  Future<bool> show({
    required int id,
    required String title,
    required String body,
    ReminderChannel channel = ReminderChannel.vehicleRelease,
  });
  Future<void> cancel(int id);
}

/// Merkt sich geplante und bereits angezeigte Erinnerungen über App-Starts hinweg.
class ReminderStore {
  ReminderStore({required this.namespace});

  /// Pro Server und Token getrennt, damit ein Kontowechsel nichts vermischt.
  final String namespace;

  String get _scheduledKey => 'crew_reminders.$namespace.scheduled';

  /// Frühere, tokengebundene Liste „schon angezeigt“ (nur noch zum Aufräumen).
  String get _legacyShownKey => 'crew_reminders.$namespace.shown';

  /// „Schon angezeigt“ pro Server und `user.id` (nicht pro Token).
  static String _shownKeyFor(String userKey) =>
      'crew_reminders.user.${reminderIdFor(userKey)}.shown';

  Future<Map<String, DateTime>> readScheduled() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_scheduledKey) ?? const [];
    final result = <String, DateTime>{};
    for (final line in raw) {
      final split = line.lastIndexOf('|');
      if (split <= 0) continue;
      final at = DateTime.tryParse(line.substring(split + 1));
      if (at != null) result[line.substring(0, split)] = at.toUtc();
    }
    return result;
  }

  Future<void> writeScheduled(Map<String, DateTime> map) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_scheduledKey, [
      for (final entry in map.entries) '${entry.key}|${entry.value.toUtc().toIso8601String()}',
    ]);
  }

  Future<Set<String>> readShown(String userKey) async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_shownKeyFor(userKey)) ?? const []).toSet();
  }

  Future<void> writeShown(String userKey, Set<String> keys) async {
    final prefs = await SharedPreferences.getInstance();
    final list = keys.toList();
    // Nur die jüngsten Einträge behalten.
    await prefs.setStringList(
      _shownKeyFor(userKey),
      list.length > 200 ? list.sublist(list.length - 200) : list,
    );
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_scheduledKey);
    await prefs.remove(_legacyShownKey);
  }
}

/// Lokale Benachrichtigungen über `flutter_local_notifications`.
///
/// Android plant „inexact while idle“: ohne Sonderberechtigung für exakte
/// Wecker, dafür kann das System die Anzeige um wenige Minuten verschieben.
class LocalNotificationScheduler implements ReminderScheduler {
  LocalNotificationScheduler({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  Future<bool>? _ready;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'vehicle_release',
      'Fahrzeugfreigabe',
      channelDescription:
          'Erinnerung, wenn ein Fahrzeug nach der Desinfektion freigegeben werden kann.',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(presentAlert: true, presentSound: true),
  );

  /// Kanal für Hinweise der Wache; Name und Beschreibung in der Sprache des
  /// Geräts ([deviceLocalizations]).
  static NotificationDetails _noticeDetails() {
    final l = deviceLocalizations();
    return NotificationDetails(
      android: AndroidNotificationDetails(
        'station_notices',
        l.noticeChannelName,
        channelDescription: l.noticeChannelDescription,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
      iOS: const DarwinNotificationDetails(presentAlert: true, presentSound: true),
    );
  }

  Future<bool> _ensureReady() {
    return _ready ??= () async {
      try {
        tz_data.initializeTimeZones();
        await _plugin.initialize(
          settings: const InitializationSettings(
            android: AndroidInitializationSettings('@mipmap/ic_launcher'),
            iOS: DarwinInitializationSettings(
              requestAlertPermission: false,
              requestBadgePermission: false,
              requestSoundPermission: false,
            ),
          ),
        );
        return true;
      } on MissingPluginException {
        return false; // Tests oder nicht unterstützte Plattform
      } on PlatformException {
        return false;
      }
    }();
  }

  @override
  Future<void> requestPermission() async {
    if (!await _ensureReady()) return;
    await _guard(() async {
      await _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      await _plugin
          .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, sound: true);
    });
  }

  @override
  Future<bool> notificationsAllowed() async {
    if (!await _ensureReady()) return false;
    var allowed = true;
    final checked = await _guard(() async {
      final android = _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        allowed = await android.areNotificationsEnabled() ?? false;
      }
      final ios = _plugin
          .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
      if (ios != null) {
        final options = await ios.checkPermissions();
        allowed = options != null &&
            (options.isEnabled || options.isProvisionalEnabled);
      }
    });
    return checked && allowed;
  }

  @override
  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required DateTime at,
  }) async {
    if (!await _ensureReady()) return;
    await _guard(() => _plugin.zonedSchedule(
          id: id,
          title: title,
          body: body,
          scheduledDate: tz.TZDateTime.from(at.toUtc(), tz.UTC),
          notificationDetails: _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        ));
  }

  @override
  Future<bool> show({
    required int id,
    required String title,
    required String body,
    ReminderChannel channel = ReminderChannel.vehicleRelease,
  }) async {
    if (!await _ensureReady()) return false;
    final details = channel == ReminderChannel.vehicleRelease
        ? _details
        : _noticeDetails();
    return _guard(() => _plugin.show(id: id, title: title, body: body, notificationDetails: details));
  }

  @override
  Future<void> cancel(int id) async {
    if (!await _ensureReady()) return;
    await _guard(() => _plugin.cancel(id: id));
  }

  /// `false`, wenn die Plattform die Aktion abgelehnt hat.
  Future<bool> _guard(Future<void> Function() action) async {
    try {
      await action();
      return true;
    } on PlatformException catch (error) {
      debugPrint('Benachrichtigung nicht möglich: ${error.message}');
      return false;
    }
  }
}
