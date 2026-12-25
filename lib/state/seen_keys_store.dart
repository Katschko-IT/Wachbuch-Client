import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Was dieses Gerät über Chat-Schlüssel schon gesehen hat (ADR-0004).
///
/// Je Konto und Server: die erste bzw. zuletzt angenommene Sicherheitsnummer
/// jeder Person, wer in einer Unterhaltung war und die eigene Nummer. Nur
/// Konto-IDs und Sicherheitsnummern, keine Namen, Texte oder Schlüssel.
/// Persönlich bestätigte Nummern stehen getrennt im `VerifiedKeysStore`.
class SeenKeys {
  SeenKeys({
    Map<int, String>? seen,
    Set<int>? replaced,
    Map<String, Set<int>>? rooms,
    this.own,
  })  : seen = seen ?? {},
        replaced = replaced ?? {},
        rooms = rooms ?? {};

  factory SeenKeys.fromJson(Object? json) {
    if (json is! Map) return SeenKeys();
    Set<int> ids(Object? value) =>
        value is List ? value.whereType<int>().toSet() : <int>{};
    final seen = json['seen'];
    final rooms = json['rooms'];
    final own = json['own'];
    return SeenKeys(
      seen: {
        if (seen is Map)
          for (final entry in seen.entries)
            if (int.tryParse('${entry.key}') != null && entry.value is String)
              int.parse('${entry.key}'): entry.value as String,
      },
      replaced: ids(json['replaced']),
      rooms: {
        if (rooms is Map)
          for (final entry in rooms.entries) '${entry.key}': ids(entry.value),
      },
      own: own is String ? own : null,
    );
  }

  final Map<int, String> seen;

  /// Neuer Schlüssel ohne persönlichen Vergleich angenommen.
  final Set<int> replaced;

  /// Unterhaltung -> Personen, die man dort schon gesehen hat.
  final Map<String, Set<int>> rooms;

  /// Eigene Sicherheitsnummer, zuletzt hier entsperrt.
  String? own;

  Map<String, dynamic> toJson() => {
        'seen': {for (final entry in seen.entries) '${entry.key}': entry.value},
        'replaced': replaced.toList(),
        'rooms': {
          for (final entry in rooms.entries) entry.key: entry.value.toList(),
        },
        if (own != null) 'own': own,
      };
}

class SeenKeysStore {
  const SeenKeysStore({required this.accountKey, required this.baseUrl});

  static const storageKey = 'wachbuch_seen_chat_keys_v1';

  final String accountKey;
  final String baseUrl;

  // Lesen und Schreiben nacheinander: Zwei Seiten können gleichzeitig prüfen.
  static Future<void>? _running;

  Future<SeenKeys> read() => update((_) {});

  /// Wahr, wenn [own] auf diesem Server schon zu einem anderen Konto gehörte.
  ///
  /// Die Konto-ID nennt der Server. Behauptet er für denselben eigenen Schlüssel
  /// eine andere, wäre das Gedächtnis leer und jeder fremde Schlüssel gälte als
  /// erster Kontakt.
  Future<bool> ownKnownForOtherAccount(String own) async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final all = jsonDecode(prefs.getString(storageKey) ?? '{}');
      return all is Map &&
          all.entries.any(
            (account) =>
                account.key != accountKey &&
                account.value is Map &&
                SeenKeys.fromJson((account.value as Map)[baseUrl]).own == own,
          );
    } on FormatException {
      return false; // Beschädigter Speicher: wie beim ersten Mal.
    }
  }

  /// Ändert den Stand und gibt ihn zurück. Geschrieben wird nur bei Änderung.
  Future<SeenKeys> update(void Function(SeenKeys keys) change) async {
    final previous = _running;
    final done = Completer<void>();
    _running = done.future;
    if (previous != null) await previous;
    try {
      return await _update(change);
    } finally {
      if (identical(_running, done.future)) _running = null;
      done.complete();
    }
  }

  Future<SeenKeys> _update(void Function(SeenKeys keys) change) async {
    final prefs = await SharedPreferences.getInstance();
    var all = <String, dynamic>{};
    try {
      final decoded = jsonDecode(prefs.getString(storageKey) ?? '{}');
      if (decoded is Map<String, dynamic>) all = decoded;
    } on FormatException {
      // Beschädigter Speicher: wie beim ersten Mal.
    }
    final servers = all[accountKey] is Map<String, dynamic>
        ? all[accountKey] as Map<String, dynamic>
        : <String, dynamic>{};
    final keys = SeenKeys.fromJson(servers[baseUrl]);
    final before = jsonEncode(keys.toJson());
    change(keys);
    if (jsonEncode(keys.toJson()) != before) {
      servers[baseUrl] = keys.toJson();
      all[accountKey] = servers;
      if (!await prefs.setString(storageKey, jsonEncode(all))) {
        throw StateError('Unable to persist seen chat keys');
      }
    }
    return keys;
  }
}
