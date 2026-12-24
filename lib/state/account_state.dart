import 'package:flutter/foundation.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/models/own_account.dart';

/// Eigenes Konto und Profilbild dieser Sitzung, nur im Arbeitsspeicher.
///
/// Passwörter werden nur an den Server durchgereicht und nie gehalten.
class AccountState extends ChangeNotifier {
  AccountState({required this.api, this.onPasswordSent});

  /// Der Server hat vielleicht schon ein neues Passwort und damit Push beendet.
  final void Function()? onPasswordSent;

  final WachbuchApi api;

  OwnAccount? _account;
  Uint8List? _pictureBytes;
  String? _pictureVersion;
  ApiException? _error;
  Future<void>? _pending;
  bool _disposed = false;

  /// Zählt eigene Änderungen: Eine Abfrage, die davor begann, ist überholt.
  int _revision = 0;

  OwnAccount? get account => _account;
  Uint8List? get pictureBytes => _pictureBytes;
  bool get loading => _pending != null;

  /// Fehler der letzten Abfrage.
  ApiException? get error => _error;

  /// Älterer Server ohne Kontoverwaltung in der App.
  bool get unsupported {
    final error = _error;
    return error != null && WachbuchApi.isModuleUnavailable(error);
  }

  Future<void> load() => _pending ??= _load().whenComplete(() {
        _pending = null;
        _notify();
      });

  Future<void> _load() async {
    final revision = _revision;
    _error = null;
    _notify();
    try {
      final account = await api.ownAccount();
      if (_disposed || revision != _revision) return;
      _account = account;
      await _syncPicture();
    } on ApiException catch (error) {
      _error = error;
    } catch (_) {
      _error = ApiException(500, 'Der Server hat eine ungültige Antwort gesendet.');
    }
  }

  /// Sendet nur die geänderten Felder; eine andere E-Mail-Adresse verlangt
  /// [currentPassword].
  Future<void> saveProfile(
    Map<String, String> changes, {
    String? currentPassword,
    String? language,
  }) async {
    final account = await api.updateOwnAccount(
      changes,
      currentPassword: currentPassword,
      language: language,
    );
    _revision++;
    _account = account;
    _error = null;
    _notify();
  }

  Future<void> savePicture(Uint8List jpeg, {String? language}) async {
    final picture = await api.uploadOwnPicture(jpeg, language: language);
    _revision++;
    _account = _account?.withPicture(picture);
    // Bis das zugeschnittene Bild vom Server da ist, gilt das gesendete.
    _pictureBytes = jpeg;
    _pictureVersion = null;
    _notify();
    await _syncPicture();
  }

  Future<void> removePicture({String? language}) async {
    await api.deleteOwnPicture(language: language);
    _revision++;
    _account = _account?.withPicture(const OwnPicture());
    await _syncPicture();
  }

  /// `true`, wenn diese App angemeldet bleibt.
  Future<bool> changePassword({
    required String current,
    required String next,
    String? language,
  }) async {
    try {
      return await api.changeOwnPassword(
        currentPassword: current,
        newPassword: next,
        language: language,
      );
    } finally {
      // Auch ohne lesbare Antwort kann das neue Passwort schon gelten.
      onPasswordSent?.call();
    }
  }

  /// Lädt das Bild nur, wenn der Server ein anderes hat. Ohne Bild bleiben
  /// die Initialen; ein Fehler hier macht das Konto nicht unbrauchbar.
  Future<void> _syncPicture() async {
    final picture = _account?.picture;
    if (picture == null || !picture.exists) {
      _pictureBytes = null;
      _pictureVersion = null;
      _notify();
      return;
    }
    if (_pictureBytes != null && _pictureVersion == picture.version) return;
    final revision = _revision;
    try {
      final bytes = await api.downloadOwnPicture();
      if (_disposed || revision != _revision) return;
      _pictureBytes = bytes;
      _pictureVersion = picture.version;
      _notify();
    } on ApiException {
      // Nächster Versuch bei der nächsten Abfrage.
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
