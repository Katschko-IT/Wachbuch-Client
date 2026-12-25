/// Bild oder Video wählen und auf dem Gerät verkleinern (ADR-0003).
library;

import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show Widget;
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:image_picker_android/image_picker_android.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart'
    show ImagePickerPlatform;
import 'package:wachbuch_mobile/crypto/chat_media.dart';
import 'package:wachbuch_mobile/state/chat_media_store.dart';
import 'package:wachbuch_mobile/ui/chat_media_view.dart' show ChatVideoView;

const int chatImageEdge = 1280;
const int chatImageTargetBytes = 400 * 1024;
const int chatVideoShortSide = 480;
const int chatVideoBitrate = 1000000;

enum ChatMediaSource { takePhoto, recordVideo, library }

enum ChatMediaProblem { unavailable, unsupported, tooLarge, failed }

class ChatMediaDeviceException implements Exception {
  const ChatMediaDeviceException(this.problem);
  final ChatMediaProblem problem;
  @override
  String toString() => 'ChatMediaDeviceException($problem)';
}

/// Verkleinerte Datei, bereit zum Verschlüsseln.
class PreparedChatMedia {
  const PreparedChatMedia({
    required this.kind,
    required this.bytes,
    required this.width,
    required this.height,
    this.durationMs,
    this.shortened = false,
    this.file,
  });

  final ChatMediaKind kind;
  final Uint8List bytes;
  final int width;
  final int height;
  final int? durationMs;

  /// Das Video war länger als 30 Sekunden und wurde gekürzt.
  final bool shortened;

  /// Bei Videos die Datei für die Vorschau; wer sie bekommt, löscht sie.
  final File? file;
}

/// Zugriff auf Kamera, Mediathek und Video-Kodierer. In Tests ersetzbar.
class ChatMediaDevice {
  ChatMediaDevice({ChatMediaStore? store}) : store = store ?? ChatMediaStore.instance;

  static const channel = MethodChannel('de.katschko.staffeta/media');

  final ChatMediaStore store;

  /// Kopie der gewählten Datei; `null`, wenn abgebrochen.
  Future<File?> pick(ChatMediaSource source) async {
    final platform = ImagePickerPlatform.instance;
    // Systemauswahl von Android: kein Recht auf die Mediathek nötig.
    if (platform is ImagePickerAndroid) platform.useAndroidPhotoPicker = true;
    final picker = ImagePicker();
    final XFile? file;
    try {
      file = switch (source) {
        ChatMediaSource.takePhoto =>
          await picker.pickImage(source: ImageSource.camera, requestFullMetadata: false),
        ChatMediaSource.recordVideo => await picker.pickVideo(
            source: ImageSource.camera,
            maxDuration: const Duration(milliseconds: maxChatVideoMs),
          ),
        ChatMediaSource.library => await picker.pickMedia(requestFullMetadata: false),
      };
    } on PlatformException {
      throw const ChatMediaDeviceException(ChatMediaProblem.unavailable);
    }
    return file == null ? null : File(file.path);
  }

  /// Abspielfläche für ein lokales Video.
  Widget videoView(File file) => ChatVideoView(file: file);

  /// Verkleinert [original] und löscht es danach immer.
  Future<PreparedChatMedia> prepare(
    File original, {
    void Function(double progress)? onProgress,
  }) async {
    try {
      final head = await original.openRead(0, 12).expand((chunk) => chunk).toList();
      return _isVideo(head)
          ? await _prepareVideo(original, onProgress)
          : await shrinkChatImage(await original.readAsBytes());
    } on FileSystemException {
      throw const ChatMediaDeviceException(ChatMediaProblem.failed);
    } finally {
      discardPicked(original);
    }
  }

  /// Bricht ein laufendes Verkleinern ab.
  Future<void> cancel() async {
    try {
      await channel.invokeMethod<void>('cancel');
    } on PlatformException {
      // Nichts zu tun.
    } on MissingPluginException {
      // Nichts zu tun.
    }
  }

  /// `ftyp` mit einer Marke, die kein Einzelbild (HEIC/AVIF) bezeichnet, sowie
  /// die übrigen Behälter, die Kameras und Android schreiben.
  static bool _isVideo(List<int> head) {
    if (head.length < 12) return false;
    final type = String.fromCharCodes(head, 4, 8);
    if (type == 'ftyp') {
      const stills = {'heic', 'heix', 'heim', 'heis', 'mif1', 'msf1', 'hevc', 'avif', 'avis'};
      return !stills.contains(String.fromCharCodes(head, 8, 12));
    }
    final isMatroska =
        head[0] == 0x1a && head[1] == 0x45 && head[2] == 0xdf && head[3] == 0xa3;
    return isMatroska || const {'moov', 'mdat', 'wide', 'free', 'skip'}.contains(type);
  }

  Future<PreparedChatMedia> _prepareVideo(
    File original,
    void Function(double progress)? onProgress,
  ) async {
    final epoch = store.epoch;
    final output = store.newFile();
    channel.setMethodCallHandler((call) async {
      final value = call.arguments;
      if (call.method == 'progress' && value is num) {
        onProgress?.call(value.clamp(0, 1).toDouble());
      }
    });
    var keep = false;
    try {
      final result = await channel.invokeMapMethod<String, Object?>('compressVideo', {
        'input': original.path,
        'output': output.path,
        'shortSide': chatVideoShortSide,
        'maxDurationMs': maxChatVideoMs,
        'videoBitrate': chatVideoBitrate,
      });
      final width = result?['width'];
      final height = result?['height'];
      final duration = result?['durationMs'];
      final source = result?['sourceDurationMs'];
      final bytes = await output.readAsBytes();
      if (width is! int ||
          height is! int ||
          duration is! int ||
          width < 1 ||
          height < 1 ||
          duration < 1 ||
          epoch != store.epoch) {
        throw const ChatMediaDeviceException(ChatMediaProblem.failed);
      }
      if (bytes.length + chatMediaTagBytes > ChatMediaKind.video.maxBytes) {
        throw const ChatMediaDeviceException(ChatMediaProblem.tooLarge);
      }
      try {
        checkChatMediaContent(ChatMediaKind.video, bytes, width: width, height: height);
      } on ChatMediaException {
        throw const ChatMediaDeviceException(ChatMediaProblem.failed);
      }
      // Der Kodierer entfernt den Aufnahmeort; hier wird es nachgeprüft.
      if (mp4HasLocation(bytes)) {
        throw const ChatMediaDeviceException(ChatMediaProblem.failed);
      }
      keep = true;
      return PreparedChatMedia(
        kind: ChatMediaKind.video,
        bytes: bytes,
        width: width,
        height: height,
        durationMs: duration > maxChatVideoMs ? maxChatVideoMs : duration,
        shortened: source is int && source > maxChatVideoMs + 500,
        file: output,
      );
    } on PlatformException catch (error) {
      throw ChatMediaDeviceException(
        error.code == 'unsupported'
            ? ChatMediaProblem.unsupported
            : ChatMediaProblem.failed,
      );
    } on MissingPluginException {
      throw const ChatMediaDeviceException(ChatMediaProblem.unavailable);
    } finally {
      channel.setMethodCallHandler(null);
      if (!keep) ChatMediaStore.deleteFile(output);
    }
  }
}

final RegExp _uuidDirectory = RegExp(r'/[0-9a-fA-F-]{36}$');

/// Löscht die Kopie, die `image_picker` im Cache der App angelegt hat, samt
/// ihrem Einzelordner. Das Original in der Mediathek bleibt unberührt.
void discardPicked(File file) {
  ChatMediaStore.deleteFile(file);
  if (!_uuidDirectory.hasMatch(file.parent.path)) return;
  try {
    file.parent.deleteSync();
  } on FileSystemException {
    // Nicht leer.
  }
}

/// Längste Kante 1280 px, JPEG um 400 KB. Das Bild wird neu geschrieben; EXIF
/// und Aufnahmeort des Originals kommen dabei nicht mit.
Future<PreparedChatMedia> shrinkChatImage(
  Uint8List original, {
  int targetBytes = chatImageTargetBytes,
}) async {
  final int width;
  final int height;
  final ByteData? pixels;
  try {
    // Flutter dreht das Bild dabei schon nach seiner EXIF-Ausrichtung.
    final codec = await ui.instantiateImageCodecWithSize(
      await ui.ImmutableBuffer.fromUint8List(original),
      getTargetSize: (width, height) {
        final longest = width > height ? width : height;
        if (longest <= chatImageEdge) return ui.TargetImageSize(width: width, height: height);
        int scaled(int edge) => (edge * chatImageEdge / longest).round().clamp(1, chatImageEdge);
        return ui.TargetImageSize(width: scaled(width), height: scaled(height));
      },
    );
    final image = (await codec.getNextFrame()).image;
    width = image.width;
    height = image.height;
    pixels = await image.toByteData();
    image.dispose();
    codec.dispose();
  } on Object {
    throw const ChatMediaDeviceException(ChatMediaProblem.unsupported);
  }
  if (pixels == null) throw const ChatMediaDeviceException(ChatMediaProblem.failed);
  final rgba = pixels.buffer.asUint8List(pixels.offsetInBytes, pixels.lengthInBytes);
  final bytes = await Isolate.run(() => _encodeJpeg(rgba, width, height, targetBytes));
  if (bytes.length + chatMediaTagBytes > ChatMediaKind.image.maxBytes) {
    throw const ChatMediaDeviceException(ChatMediaProblem.tooLarge);
  }
  return PreparedChatMedia(
    kind: ChatMediaKind.image,
    bytes: bytes,
    width: width,
    height: height,
  );
}

Uint8List _encodeJpeg(Uint8List rgba, int width, int height, int targetBytes) {
  // Durchsichtige Stellen auf Weiß: Farben sind bereits mit Alpha verrechnet.
  final rgb = Uint8List(width * height * 3);
  for (var from = 0, to = 0; to < rgb.length; from += 4, to += 3) {
    final white = 255 - rgba[from + 3];
    rgb[to] = rgba[from] + white;
    rgb[to + 1] = rgba[from + 1] + white;
    rgb[to + 2] = rgba[from + 2] + white;
  }
  final image = img.Image.fromBytes(width: width, height: height, bytes: rgb.buffer);
  var bytes = Uint8List(0);
  for (final quality in [80, 65, 50, 35]) {
    bytes = img.encodeJpg(image, quality: quality);
    if (bytes.length <= targetBytes) break;
  }
  return bytes;
}
