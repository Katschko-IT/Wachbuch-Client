import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/crypto/chat_media.dart';
import 'package:wachbuch_mobile/services/chat_media_device.dart';
import 'package:wachbuch_mobile/services/chat_media_service.dart';
import 'package:wachbuch_mobile/state/chat_media_store.dart';

const _id = '3f2b8c1e-5a47-4d0e-9b61-0c7d2e9fa318';

Uint8List _box(String type, List<int> content) => Uint8List.fromList([
      ...(ByteData(4)..setUint32(0, content.length + 8)).buffer.asUint8List(),
      ...latin1.encode(type),
      ...content,
    ]);

final _mp4 = Uint8List.fromList([
  ..._box('ftyp', ascii.encode('isom0000')),
  ..._box('moov', List.filled(20, 1)),
  ..._box('mdat', List.filled(100, 7)),
]);

WachbuchApi _api(MockClientHandler handler) => WachbuchApi(
      baseUrl: 'https://wache.example.org',
      token: 'wb_test',
      client: MockClient(handler),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory directory;
  late ChatMediaStore store;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    directory = Directory.systemTemp.createTempSync('chat-media-test');
    store = ChatMediaStore(directory: Directory('${directory.path}/files'));
  });
  tearDown(() => directory.deleteSync(recursive: true));

  Matcher problem(ChatMediaProblem problem) => throwsA(
        isA<ChatMediaDeviceException>().having((e) => e.problem, 'problem', problem),
      );
  Matcher status(int code) =>
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', code));

  group('Bild verkleinern', () {
    img.Image noise(int width, int height) {
      final image = img.Image(width: width, height: height);
      for (final pixel in image) {
        pixel.setRgb((pixel.x * 7) % 256, (pixel.y * 5) % 256, (pixel.x ^ pixel.y) % 256);
      }
      return image;
    }

    test('längste Kante 1280, unter dem Ziel und ohne EXIF', () async {
      final original = noise(2000, 1500);
      original.exif.imageIfd.make = 'Testkamera';
      original.exif.gpsIfd.gpsLatitudeRef = 'N';
      final source = img.encodeJpg(original);
      expect(latin1.decode(source), contains('Exif'));
      expect(latin1.decode(source), contains('Testkamera'));

      final media = await shrinkChatImage(source);
      expect((media.width, media.height), (1280, 960));
      expect(jpegSize(media.bytes), (1280, 960));
      expect(media.bytes.length, lessThanOrEqualTo(chatImageTargetBytes));
      expect(latin1.decode(media.bytes), isNot(contains('Exif')));
      expect(latin1.decode(media.bytes), isNot(contains('Testkamera')));
    });

    test('Ausrichtung aus EXIF wird eingerechnet, kleine Bilder bleiben klein', () async {
      final original = noise(200, 100);
      original.exif.imageIfd.orientation = 6;
      final media = await shrinkChatImage(img.encodeJpg(original));
      expect((media.width, media.height), (100, 200));
    });

    test('durchsichtige Stellen werden weiß', () async {
      final clear = img.Image(width: 20, height: 20, numChannels: 4);
      final media = await shrinkChatImage(img.encodePng(clear));
      final pixel = img.decodeJpg(media.bytes)!.getPixel(10, 10);
      expect(pixel.r, greaterThan(250));
      expect(pixel.g, greaterThan(250));
      expect(pixel.b, greaterThan(250));
    });

    test('Unlesbares wird abgelehnt', () async {
      await expectLater(
        shrinkChatImage(Uint8List.fromList(List.filled(100, 1))),
        problem(ChatMediaProblem.unsupported),
      );
    });

    test('prepare löscht die Kopie der Auswahl immer', () async {
      final folder = Directory('${directory.path}/3f2b8c1e-5a47-4d0e-9b61-0c7d2e9fa318')
        ..createSync();
      final file = File('${folder.path}/a.jpg')..writeAsBytesSync(img.encodeJpg(noise(20, 10)));
      final media = await ChatMediaDevice(store: store).prepare(file);
      expect(media.kind, ChatMediaKind.image);
      expect(folder.existsSync(), isFalse);

      final broken = File('${directory.path}/b.jpg')..writeAsStringSync('kein Bild, nur Text');
      await expectLater(
        ChatMediaDevice(store: store).prepare(broken),
        problem(ChatMediaProblem.unsupported),
      );
      expect(broken.existsSync(), isFalse);
      expect(directory.existsSync(), isTrue);
    });
  });

  group('Video verkleinern', () {
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    late List<MethodCall> calls;
    late File original;

    void native(Object? Function(Map<Object?, Object?> args) handler) {
      messenger.setMockMethodCallHandler(ChatMediaDevice.channel, (call) async {
        calls.add(call);
        if (call.method != 'compressVideo') return null;
        return handler(call.arguments as Map<Object?, Object?>);
      });
    }

    Map<String, Object> result({int durationMs = 30040, int source = 30040}) => {
          'width': 480,
          'height': 854,
          'durationMs': durationMs,
          'sourceDurationMs': source,
        };

    setUp(() {
      calls = [];
      original = File('${directory.path}/aufnahme.mov')
        ..writeAsBytesSync(_box('ftyp', ascii.encode('qt  0000')));
    });
    tearDown(() => messenger.setMockMethodCallHandler(ChatMediaDevice.channel, null));

    test('übergibt die Grenzwerte, meldet Fortschritt, kürzt die Angabe', () async {
      native((args) {
        File(args['output']! as String).writeAsBytesSync(_mp4);
        return result(source: 95000);
      });
      final progress = <double>[];
      final device = ChatMediaDevice(store: store);
      final pending = device.prepare(original, onProgress: progress.add);
      while (calls.isEmpty) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      final media = await pending;
      expect(calls.single.arguments, containsPair('shortSide', 480));
      expect(calls.single.arguments, containsPair('maxDurationMs', 30000));
      expect(calls.single.arguments, containsPair('videoBitrate', 1000000));
      expect(media.kind, ChatMediaKind.video);
      expect(media.durationMs, 30000);
      expect(media.shortened, isTrue);
      expect(media.file!.readAsBytesSync(), _mp4);
      expect(original.existsSync(), isFalse);
      expect(File('${directory.path}/files').parent.existsSync(), isTrue);
    });

    test('Fortschritt vom Gerät kommt an', () async {
      final progress = <double>[];
      messenger.setMockMethodCallHandler(ChatMediaDevice.channel, (call) async {
        await messenger.handlePlatformMessage(
          ChatMediaDevice.channel.name,
          const StandardMethodCodec().encodeMethodCall(const MethodCall('progress', 0.5)),
          (_) {},
        );
        File((call.arguments as Map)['output'] as String).writeAsBytesSync(_mp4);
        return result();
      });
      await ChatMediaDevice(store: store).prepare(original, onProgress: progress.add);
      expect(progress, [0.5]);
    });

    test('Ortsangabe, falsches Format und Übergröße werden nicht gesendet', () async {
      Future<void> expectProblem(List<int> bytes, ChatMediaProblem expected) async {
        original.writeAsBytesSync(_box('ftyp', ascii.encode('qt  0000')));
        native((args) {
          File(args['output']! as String).writeAsBytesSync(bytes);
          return result();
        });
        await expectLater(
          ChatMediaDevice(store: store).prepare(original),
          problem(expected),
        );
        expect(Directory('${directory.path}/files').listSync(), isEmpty);
        expect(original.existsSync(), isFalse);
      }

      await expectProblem(
        [..._mp4, ..._box('udta', latin1.encode('\u00a9xyz+52+7/'))],
        ChatMediaProblem.failed,
      );
      await expectProblem(List.filled(50, 0), ChatMediaProblem.failed);
      await expectProblem(
        [..._mp4, ..._box('free', Uint8List(maxChatVideoBytes))],
        ChatMediaProblem.tooLarge,
      );
    });

    test('Fehler und Abbruch vom Gerät hinterlassen keine Datei', () async {
      for (final (code, expected) in [
        ('unsupported', ChatMediaProblem.unsupported),
        ('cancelled', ChatMediaProblem.failed),
      ]) {
        original.writeAsBytesSync(_box('ftyp', ascii.encode('qt  0000')));
        native((args) => throw PlatformException(code: code));
        await expectLater(ChatMediaDevice(store: store).prepare(original), problem(expected));
      }
      expect(Directory('${directory.path}/files').listSync(), isEmpty);
    });

    test('Abmelden während des Verkleinerns verwirft das Ergebnis', () async {
      native((args) {
        final output = File(args['output']! as String);
        store.clear();
        output
          ..createSync(recursive: true)
          ..writeAsBytesSync(_mp4);
        return result();
      });
      await expectLater(
        ChatMediaDevice(store: store).prepare(original),
        problem(ChatMediaProblem.failed),
      );
      expect(Directory('${directory.path}/files').listSync(), isEmpty);
    });
  });

  group('API', () {
    test('Hochladen: Adresse, Kopf und Binärkörper', () async {
      late http.Request sent;
      final api = _api((request) async {
        sent = request;
        return http.Response('{"ok": true, "id": "$_id"}', 201);
      });
      expect(await api.uploadChatMedia('private:7', Uint8List.fromList([1, 2, 255])), _id);
      expect(sent.url.path, '/api/v1/chat/media/');
      expect(sent.url.queryParameters, {'scope': 'private:7'});
      expect(sent.headers['content-type'], 'application/octet-stream');
      expect(sent.headers['authorization'], 'Token wb_test');
      expect(sent.bodyBytes, [1, 2, 255]);
    });

    test('Hochladen: ungültige Kennung und Fehler, ohne Wiederholung', () async {
      var count = 0;
      final bad = _api((_) async {
        count++;
        return http.Response('{"ok": true, "id": "../x"}', 201);
      });
      await expectLater(bad.uploadChatMedia('station', Uint8List(1)), status(201));
      final failing = _api((_) async {
        count++;
        return http.Response('', 503);
      });
      await expectLater(failing.uploadChatMedia('station', Uint8List(1)), status(503));
      expect(count, 2);
    });

    test('Laden bricht bei zu vielen Bytes ab und meldet 410', () async {
      final api = _api((request) async {
        expect(request.url.path, '/api/v1/chat/media/$_id/');
        return http.Response.bytes(Uint8List(50), 200);
      });
      expect(await api.downloadChatMedia(_id, expectedBytes: 50), hasLength(50));
      await expectLater(api.downloadChatMedia(_id, expectedBytes: 49), status(0));
      expect(() => api.downloadChatMedia('../me', expectedBytes: 1), throwsArgumentError);

      final gone = _api((_) async => http.Response(
            '{"error": {"code": "gone", "message": "Datei abgelaufen."}}',
            410,
          ));
      await expectLater(gone.downloadChatMedia(_id, expectedBytes: 50), status(410));
      final odd = _api((_) async => http.Response('', 204));
      await expectLater(odd.downloadChatMedia(_id, expectedBytes: 50), status(204));
    });

    test('Schalter chat_media kommt aus der Antwort /me/', () async {
      Future<bool> enabled(Object? value) async {
        final api = _api((_) async => http.Response(
              jsonEncode({
                'user': {'id': 1},
                'membership': {
                  'role': 'member',
                  'station': {
                    'modules': {'chat': true, 'chat_media': ?value},
                  },
                },
              }),
              200,
            ));
        expect(api.chatMediaEnabled, isFalse);
        await api.me();
        return api.chatMediaEnabled;
      }

      expect(await enabled(true), isTrue);
      expect(await enabled(false), isFalse);
      expect(await enabled('ja'), isFalse);
      expect(await enabled(null), isFalse);
    });
  });

  group('Senden und Empfangen', () {
    late Uint8List stored;
    late int downloads;
    late ChatMediaService service;
    late PreparedChatMedia image;

    setUp(() async {
      downloads = 0;
      image = await shrinkChatImage(img.encodeJpg(img.Image(width: 40, height: 30)));
      service = ChatMediaService(
        api: _api((request) async {
          if (request.method == 'POST') {
            stored = request.bodyBytes;
            return http.Response('{"id": "$_id"}', 201);
          }
          downloads++;
          return http.Response.bytes(stored, 200);
        }),
        scope: 'station',
        store: store,
      );
    });

    test('Rundlauf; der Server sieht nur Chiffrat, das Bild bleibt im Speicher', () async {
      final item = await service.upload(image);
      expect(stored, hasLength(image.bytes.length + 16));
      expect(jpegSize(stored), isNull);
      final parsed = ChatContent.parse(ChatContent.encode('Text', item)).media!;
      expect(await service.loadImage(parsed), image.bytes);
      await Future.wait([service.loadImage(parsed), service.loadImage(parsed)]);
      expect(downloads, 1);
      store.clear();
      await service.loadImage(parsed);
      expect(downloads, 2);
      expect(directory.listSync(), isEmpty);
    });

    test('vertauschter Block wird abgewiesen und nicht behalten', () async {
      final item = await service.upload(image);
      stored = Uint8List.fromList(stored)..[5] ^= 1;
      await expectLater(service.loadImage(item), throwsA(isA<ChatMediaException>()));
      expect(store.image('${item.id}/${item.sha256}'), isNull);
    });

    test('Video liegt nur bis zum Aufräumen als Datei da', () async {
      final item = await service.upload(PreparedChatMedia(
        kind: ChatMediaKind.video,
        bytes: _mp4,
        width: 480,
        height: 854,
        durationMs: 1000,
      ));
      final file = await service.loadVideo(item);
      expect(file.readAsBytesSync(), _mp4);
      store.clear();
      expect(file.existsSync(), isFalse);
    });

    test('Abmelden während des Ladens verwirft das Ergebnis', () async {
      final item = await service.upload(image);
      final pending = service.loadImage(item);
      store.clear();
      await expectLater(pending, throwsA(isA<ChatMediaException>()));
      expect(store.image('${item.id}/${item.sha256}'), isNull);
    });
  });

  test('Bildspeicher verdrängt das am längsten Unbenutzte', () {
    final small = ChatMediaStore(directory: directory, maxCacheBytes: 10);
    small
      ..putImage('a', Uint8List(4), epoch: 0)
      ..putImage('b', Uint8List(4), epoch: 0);
    expect(small.image('a'), isNotNull);
    small.putImage('c', Uint8List(4), epoch: 0);
    expect(small.image('b'), isNull);
    expect(small.image('a'), isNotNull);
    small.putImage('d', Uint8List(11), epoch: 0);
    expect(small.image('d'), isNull);
    small.putImage('e', Uint8List(1), epoch: 1);
    expect(small.image('e'), isNull);
  });

}
