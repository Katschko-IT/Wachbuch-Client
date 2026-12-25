/// Dateien einer Unterhaltung hochladen und laden.
library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/crypto/chat_media.dart';
import 'package:wachbuch_mobile/services/chat_media_device.dart';
import 'package:wachbuch_mobile/state/chat_media_store.dart';

class ChatMediaService {
  ChatMediaService({
    required this.api,
    required this.scope,
    ChatMediaDevice? device,
    ChatMediaStore? store,
  })  : device = device ?? ChatMediaDevice(store: store),
        store = store ?? ChatMediaStore.instance;

  final WachbuchApi api;

  /// `station`, `private:<id>` oder `group:<id>`.
  final String scope;
  final ChatMediaDevice device;
  final ChatMediaStore store;
  final _loading = <String, Future<Uint8List>>{};

  /// Verschlüsselt [media] und lädt den Block hoch.
  Future<ChatMediaItem> upload(PreparedChatMedia media) async {
    final encrypted = await encryptChatMedia(media.bytes);
    final id = await api.uploadChatMedia(scope, encrypted.ciphertext);
    return ChatMediaItem(
      id: id,
      kind: media.kind,
      size: media.bytes.length,
      width: media.width,
      height: media.height,
      durationMs: media.durationMs,
      key: encrypted.key,
      nonce: encrypted.nonce,
      sha256: encrypted.sha256,
    );
  }

  Future<Uint8List> _open(
    ChatMediaItem item, {
    void Function(double progress)? onProgress,
  }) async {
    final epoch = store.epoch;
    final ciphertext = await api.downloadChatMedia(
      item.id,
      expectedBytes: item.encryptedSize,
      onProgress: onProgress,
    );
    final plain = await decryptChatMedia(item, ciphertext);
    // Währenddessen abgemeldet: Entschlüsseltes verwerfen.
    if (epoch != store.epoch) throw const ChatMediaException('Sitzung beendet');
    return plain;
  }

  /// Geprüftes Bild, möglichst aus dem Arbeitsspeicher.
  Future<Uint8List> loadImage(ChatMediaItem item) {
    // Dieselbe Kennung mit anderem Schlüssel oder Inhalt ist eine andere Datei.
    final cacheKey = '${item.id}/${item.sha256}';
    final cached = store.image(cacheKey);
    if (cached != null) return Future.value(cached);
    return _loading[cacheKey] ??= () async {
      try {
        final epoch = store.epoch;
        final bytes = await _open(item);
        store.putImage(cacheKey, bytes, epoch: epoch);
        return bytes;
      } finally {
        unawaited(_loading.remove(cacheKey));
      }
    }();
  }

  /// Geprüftes Video als Datei. Wer sie bekommt, löscht sie mit
  /// [ChatMediaStore.deleteFile].
  Future<File> loadVideo(
    ChatMediaItem item, {
    void Function(double progress)? onProgress,
  }) async {
    final bytes = await _open(item, onProgress: onProgress);
    // Synchron, damit ein Abmelden nicht dazwischenkommt.
    return store.newFile()..writeAsBytesSync(bytes);
  }
}
