/// Entschlüsselte Chat-Dateien auf diesem Gerät: Bilder nur im Arbeitsspeicher,
/// Videos nur als kurzlebige Datei im Cache-Verzeichnis der App.
///
/// Nichts davon geht in den Offline-Cache oder in die Galerie. [clear] läuft
/// beim App-Start und bei jedem Ende einer Sitzung (`main.dart`).
library;

import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ChatMediaStore {
  /// [directory] nur für Tests. `Directory.systemTemp` liegt auf Android und
  /// iOS im privaten Cache-Bereich der App.
  ChatMediaStore({Directory? directory, this.maxCacheBytes = 12 * 1024 * 1024})
      : _directory = directory ??
            Directory('${Directory.systemTemp.path}/staffeta-chat-media');

  static ChatMediaStore instance = ChatMediaStore();

  static const _hintKey = 'chat_media_hint_seen';

  final Directory _directory;
  final int maxCacheBytes;
  final _images = <String, Uint8List>{};
  int _cachedBytes = 0;
  int _epoch = 0;

  /// Ändert sich mit jedem [clear]. Wer vorher begonnen hat, darf danach nichts
  /// mehr ablegen oder anzeigen.
  int get epoch => _epoch;

  Uint8List? image(String id) {
    final bytes = _images.remove(id);
    // Zuletzt genutzt ans Ende: Verdrängt wird vorn.
    if (bytes != null) _images[id] = bytes;
    return bytes;
  }

  void putImage(String id, Uint8List bytes, {required int epoch}) {
    if (epoch != _epoch || bytes.length > maxCacheBytes) return;
    _cachedBytes += bytes.length - (_images.remove(id)?.length ?? 0);
    _images[id] = bytes;
    while (_cachedBytes > maxCacheBytes) {
      _cachedBytes -= _images.remove(_images.keys.first)!.length;
    }
  }

  /// Neuer, zufälliger Dateiname im eigenen Verzeichnis. Die Datei selbst legt
  /// der Aufrufer an und löscht sie mit [deleteFile].
  File newFile() {
    _directory.createSync(recursive: true);
    final name = List.generate(
      16,
      (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    return File('${_directory.path}/$name.mp4');
  }

  static void deleteFile(File file) {
    try {
      file.deleteSync();
    } on FileSystemException {
      // Schon weg, oder [clear] räumt sie später ab.
    }
  }

  /// Verwirft alles, auch die entpackten Bilder von Flutter. Bewusst synchron:
  /// Danach ist sicher nichts mehr da.
  void clear() {
    _epoch++;
    _images.clear();
    _cachedBytes = 0;
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
    try {
      if (_directory.existsSync()) _directory.deleteSync(recursive: true);
    } on FileSystemException catch (error) {
      debugPrint('Chat-Dateien nicht vollständig entfernt: ${error.osError}');
    }
  }

  /// Nach dem Abmelden sieht die nächste Person den Hinweis zu Patienten- und
  /// Einsatzfotos wieder.
  static Future<void> forgetHint() async {
    await (await SharedPreferences.getInstance()).remove(_hintKey);
  }

  Future<bool> hintSeen() async =>
      (await SharedPreferences.getInstance()).getBool(_hintKey) ?? false;

  Future<void> markHintSeen() async {
    await (await SharedPreferences.getInstance()).setBool(_hintKey, true);
  }
}
