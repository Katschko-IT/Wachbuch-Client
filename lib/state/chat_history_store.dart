/// Gespeicherter Verlauf für den schnellen Einstieg (ADR-0005): nur Umschläge
/// vom Server, nie Klartext.
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/models/chat.dart';

/// Trennt Gespeichertes nach Server, Sitzung, Konto und Wache. `null`, bis der
/// Server das Konto in dieser Sitzung bestätigt hat: So lange wird nichts
/// gelesen oder geschrieben. Nach dem Abmelden ebenso.
String? chatStorageNamespace(WachbuchApi api) {
  final identity = api.accountIdentity;
  if (identity == null || api.sessionEnded) return null;
  return sha256
      .convert(utf8.encode('${api.baseUrl}|${api.token}|$identity'))
      .toString()
      .substring(0, 24);
}

/// Bewusst synchron wie `ChatMediaStore`: Nach [clearAll] ist sicher nichts
/// mehr da. Räumt das System den Cache auf, lädt der Chat neu.
class ChatHistoryStore {
  const ChatHistoryStore(this.namespace);

  /// `Directory.systemTemp` liegt auf Android und iOS im privaten Bereich der
  /// App und in keiner Datensicherung. Nur für Tests änderbar.
  static Directory root =
      Directory('${Directory.systemTemp.path}/staffeta-chat-history');

  final String namespace;

  Directory get _directory => Directory('${root.path}/$namespace');

  File _file(String scope) =>
      File('${_directory.path}/${scope.replaceAll(':', '-')}.json');

  ChatPage? read(String scope) {
    try {
      final data = jsonDecode(_file(scope).readAsStringSync());
      if (data is! Map || data['messages'] is! List) return null;
      return ChatPage(
        messages: [
          for (final entry in data['messages'] as List)
            ChatFeedItem.fromJson(Map<String, dynamic>.from(entry as Map)),
        ],
        hasMore: data['has_more'] == true,
      );
    } on Object {
      return null; // Fehlt oder ist beschädigt: Der Server liefert ihn neu.
    }
  }

  void write(String scope, ChatPage page) {
    try {
      // Anderes Konto oder andere Wache: Das Alte darf nicht liegen bleiben.
      if (!_directory.existsSync()) clearAll();
      _directory.createSync(recursive: true);
      final file = _file(scope);
      // Erst daneben, dann umbenennen: Ein Abbruch hinterlässt nichts Halbes.
      File('${file.path}.tmp')
        ..writeAsStringSync(jsonEncode({
          'has_more': page.hasMore,
          'messages': [
            for (final item in page.messages)
              // Alte unverschlüsselte Zeilen wären hier Klartext.
              if (item.isEncrypted) item.toJson()..remove('legacy_body'),
          ],
        }))
        ..renameSync(file.path);
    } on FileSystemException catch (error) {
      debugPrint('Verlauf nicht gespeichert: ${error.osError}');
    }
  }

  void remove(String scope) {
    try {
      _file(scope).deleteSync();
    } on FileSystemException {
      // Nichts gespeichert.
    }
  }

  /// Löscht, was zu einer anderen Anmeldung oder Wache gehört.
  static void keepOnly(String? namespace) {
    if (namespace == null) return clearAll();
    try {
      if (!root.existsSync()) return;
      for (final entry in root.listSync()) {
        if (entry.path != ChatHistoryStore(namespace)._directory.path) {
          entry.deleteSync(recursive: true);
        }
      }
    } on FileSystemException catch (error) {
      debugPrint('Verlauf nicht vollständig entfernt: ${error.osError}');
    }
  }

  static void clearAll() {
    try {
      if (root.existsSync()) root.deleteSync(recursive: true);
    } on FileSystemException catch (error) {
      debugPrint('Verlauf nicht vollständig entfernt: ${error.osError}');
    }
  }
}
