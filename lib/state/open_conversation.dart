import 'package:flutter/foundation.dart';

/// Adresse der Unterhaltung, die gerade oben liegt, sonst `null`.
///
/// Für sie zeigt das Gerät keine Push-Meldung an.
abstract final class OpenConversation {
  static final ValueNotifier<String?> path = ValueNotifier(null);
  static Object? _owner;

  static void enter(Object owner, String conversationPath) {
    _owner = owner;
    path.value = conversationPath;
  }

  /// Wirkt nur für die Seite, die zuletzt oben lag: Beim Wechsel meldet sich
  /// die neue Seite, bevor die alte abgebaut wird.
  static void leave(Object owner) {
    if (!identical(_owner, owner)) return;
    _owner = null;
    path.value = null;
  }
}
