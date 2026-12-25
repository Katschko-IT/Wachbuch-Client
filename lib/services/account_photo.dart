/// Profilbild aufnehmen oder auswählen und auf dem Gerät verkleinern.
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_picker_android/image_picker_android.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart'
    show ImagePickerPlatform;
import 'package:wachbuch_mobile/services/chat_media_device.dart';

/// JPEG ohne Metadaten, `null` bei Abbruch. In Tests ersetzbar.
typedef AccountPhotoPicker = Future<Uint8List?> Function(ImageSource source);

/// Wirft [ChatMediaDeviceException], wenn Kamera, Mediathek oder Format
/// nicht nutzbar sind.
Future<Uint8List?> pickAccountPhoto(ImageSource source) async {
  final platform = ImagePickerPlatform.instance;
  // Systemauswahl von Android: kein Recht auf die Mediathek nötig.
  if (platform is ImagePickerAndroid) platform.useAndroidPhotoPicker = true;
  final XFile? picked;
  try {
    picked = await ImagePicker().pickImage(
      source: source,
      requestFullMetadata: false,
    );
  } on PlatformException {
    throw const ChatMediaDeviceException(ChatMediaProblem.unavailable);
  }
  if (picked == null) return null;
  final file = File(picked.path);
  try {
    // Schreibt das Bild neu: höchstens 1280 px, ohne EXIF und Aufnahmeort.
    return (await shrinkChatImage(await file.readAsBytes())).bytes;
  } on FileSystemException {
    throw const ChatMediaDeviceException(ChatMediaProblem.failed);
  } finally {
    discardPicked(file);
  }
}
