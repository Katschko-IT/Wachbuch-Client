/// Holds the unlocked E2EE private key for the current app session only.
///
/// Mirrors the web client, which keeps the decrypted private JWK in
/// `sessionStorage`: it lives in memory, is never written to disk, and is
/// cleared on logout. Persisting it would weaken the passphrase protection.
library;

import 'package:flutter/foundation.dart';

class CryptoSession extends ChangeNotifier {
  CryptoSession();

  /// Process-wide session used by the app shell; tests inject their own.
  static final CryptoSession instance = CryptoSession();

  Map<String, dynamic>? _privateJwk;

  bool get isUnlocked => _privateJwk != null;

  Map<String, dynamic>? get privateJwk => _privateJwk;

  /// Mit einer Passphrase entsperrt, die die heutigen Regeln nicht erfüllt.
  bool get weakPassphrase => _weakPassphrase;
  bool _weakPassphrase = false;

  set weakPassphrase(bool value) {
    _weakPassphrase = value;
    notifyListeners();
  }

  void unlockWith(Map<String, dynamic> privateJwk, {bool weakPassphrase = false}) {
    _privateJwk = Map<String, dynamic>.unmodifiable(privateJwk);
    _weakPassphrase = weakPassphrase;
    notifyListeners();
  }

  void lock() {
    _privateJwk = null;
    _weakPassphrase = false;
    notifyListeners();
  }
}
