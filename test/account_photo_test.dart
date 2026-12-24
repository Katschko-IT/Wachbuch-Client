import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:wachbuch_mobile/services/account_photo.dart';
import 'package:wachbuch_mobile/services/chat_media_device.dart';

class _FakePicker extends ImagePickerPlatform {
  _FakePicker(this.answer);

  final Future<XFile?> Function(ImagePickerOptions options) answer;

  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) =>
      answer(options);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  final original = ImagePickerPlatform.instance;

  setUp(() => dir = Directory.systemTemp.createTempSync('profilbild'));
  tearDown(() {
    ImagePickerPlatform.instance = original;
    dir.deleteSync(recursive: true);
  });

  test('verkleinert, entfernt EXIF und löscht die Kopie', () async {
    final photo = img.Image(width: 2000, height: 1000);
    photo.exif.imageIfd['Make'] = 'Kamera';
    final file = File('${dir.path}/foto.jpg')
      ..writeAsBytesSync(img.encodeJpg(photo));
    expect(img.decodeJpgExif(file.readAsBytesSync())?.imageIfd.make, 'Kamera');
    ImagePickerPlatform.instance = _FakePicker((options) async {
      expect(options.requestFullMetadata, isFalse);
      return XFile(file.path);
    });

    final bytes = (await pickAccountPhoto(ImageSource.gallery))!;

    final result = img.decodeJpg(bytes)!;
    expect((result.width, result.height), (1280, 640));
    expect(img.decodeJpgExif(bytes)?.imageIfd.make, isNull);
    expect(file.existsSync(), isFalse);
  });

  test('Abbruch, fehlendes Recht und unlesbare Datei', () async {
    ImagePickerPlatform.instance = _FakePicker((_) async => null);
    expect(await pickAccountPhoto(ImageSource.camera), isNull);

    Matcher problem(ChatMediaProblem value) => throwsA(
          isA<ChatMediaDeviceException>().having((e) => e.problem, 'problem', value),
        );
    ImagePickerPlatform.instance = _FakePicker(
      (_) async => throw PlatformException(code: 'camera_access_denied'),
    );
    await expectLater(
      pickAccountPhoto(ImageSource.camera),
      problem(ChatMediaProblem.unavailable),
    );

    final file = File('${dir.path}/text.jpg')..writeAsStringSync('kein Bild');
    ImagePickerPlatform.instance = _FakePicker((_) async => XFile(file.path));
    await expectLater(
      pickAccountPhoto(ImageSource.gallery),
      problem(ChatMediaProblem.unsupported),
    );
    expect(file.existsSync(), isFalse);
  });
}
