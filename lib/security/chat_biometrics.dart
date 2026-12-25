/// Entsperren des Chats mit Fingerabdruck oder Gesicht (ADR-0005).
///
/// Der private Schlüssel liegt mit einem Schlüssel verschlüsselt auf dem Gerät,
/// den Android Keystore bzw. der iOS-Schlüsselbund erst nach erfolgreicher
/// Biometrie freigibt. Das prüft das System, nicht die App. Neue Fingerabdrücke
/// machen ihn ungültig. Nativ umgesetzt (`ChatBiometrics.kt`/`.swift`): eine
/// bloße Ja/Nein-Abfrage würde den Schlüssel nicht schützen.
library;

import 'dart:convert';

import 'package:flutter/services.dart';

enum ChatBiometricProblem {
  /// Abgebrochen; keine Meldung nötig.
  cancelled,

  /// Zu viele Fehlversuche, vorerst nur mit Passphrase.
  lockedOut,

  /// Fingerabdrücke oder Gesicht wurden geändert; der Schlüssel ist gelöscht.
  invalidated,

  /// Gerät ohne (eingerichtete) sichere Biometrie.
  unavailable,
  failed,
}

class ChatBiometricException implements Exception {
  const ChatBiometricException(this.problem);
  final ChatBiometricProblem problem;
  @override
  String toString() => 'ChatBiometricException($problem)';
}

/// Texte der Abfrage; das System zeigt sie an.
class ChatBiometricPrompt {
  const ChatBiometricPrompt({required this.title, required this.cancel});
  final String title;
  final String cancel;
}

class ChatBiometrics {
  const ChatBiometrics();

  static const channel = MethodChannel('de.katschko.staffeta/biometrics');

  /// Das Gerät hat eingerichtete, sichere Biometrie.
  Future<bool> available() => _ask('available');

  /// Ein Schlüssel liegt bereit und ist noch gültig. Fragt nichts ab.
  Future<bool> enabled() => _ask('enabled');

  Future<bool> _ask(String method) async {
    try {
      return await channel.invokeMethod<bool>(method) ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Fragt die Biometrie ab und legt den Schlüssel ab.
  Future<void> save(Map<String, dynamic> privateJwk, ChatBiometricPrompt prompt) =>
      _guarded(() => channel.invokeMethod<void>('save', {
            'secret': jsonEncode(privateJwk),
            'title': prompt.title,
            'cancel': prompt.cancel,
          }));

  /// Fragt die Biometrie ab und liefert den abgelegten Schlüssel.
  Future<Map<String, dynamic>> read(ChatBiometricPrompt prompt) => _guarded(() async {
        final secret = await channel.invokeMethod<String>('read', {
          'title': prompt.title,
          'cancel': prompt.cancel,
        });
        return Map<String, dynamic>.from(jsonDecode(secret!) as Map);
      });

  /// Löscht den abgelegten Schlüssel; läuft auch beim Abmelden.
  Future<void> clear() async {
    try {
      await channel.invokeMethod<void>('clear');
    } on MissingPluginException {
      // Plattform ohne Umsetzung: Es wurde nie etwas abgelegt.
    }
  }

  static Future<T> _guarded<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on PlatformException catch (error) {
      throw ChatBiometricException(
        ChatBiometricProblem.values.asNameMap()[error.code] ??
            ChatBiometricProblem.failed,
      );
    } on MissingPluginException {
      throw const ChatBiometricException(ChatBiometricProblem.unavailable);
    } on Object {
      throw const ChatBiometricException(ChatBiometricProblem.failed);
    }
  }
}
