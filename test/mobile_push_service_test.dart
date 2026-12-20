import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/demo/demo_api.dart';
import 'package:wachbuch_mobile/demo/demo_profiles.dart';
import 'package:wachbuch_mobile/services/mobile_push_service.dart';

class _FakePushProvider implements PushTokenProvider {
  _FakePushProvider({this.platform = 'ios', this.token});

  @override
  String? platform;
  String? token;
  final StreamController<String> refreshController =
      StreamController<String>.broadcast();
  final StreamController<String> urlController =
      StreamController<String>.broadcast();

  @override
  Future<String?> getToken() async => token;

  @override
  Stream<String> get onTokenRefresh => refreshController.stream;

  @override
  Stream<String> get onNotificationUrl => urlController.stream;

  @override
  Future<String?> getInitialNotificationUrl() async => null;

  void dispose() {
    refreshController.close();
    urlController.close();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('MobilePushService', () {
    test('registers device token and is idempotent when unchanged', () async {
      final requests = <String>[];
      final api = WachbuchApi(
        baseUrl: 'https://wache.example.org',
        token: 'tok-1',
        client: MockClient((request) async {
          requests.add('${request.method} ${request.url.path} ${request.body}');
          return http.Response(
            jsonEncode({'ok': true, 'registered': true, 'id': 42}),
            201,
          );
        }),
      );
      final provider = _FakePushProvider(platform: 'ios', token: 'apns-token-1');
      final store = MobilePushStore();
      final service = MobilePushService(
        api: api,
        provider: provider,
        store: store,
      );

      await service.sync(appVersion: '1.2.0+14');
      await service.sync(appVersion: '1.2.0+14');

      expect(requests, hasLength(1));
      expect(requests.single, startsWith('POST /api/v1/push/geraete/ '));
      expect(requests.single, contains('"platform":"ios"'));
      expect(requests.single, contains('"token":"apns-token-1"'));
      expect(requests.single, contains('"app_version":"1.2.0+14"'));
      final stored = await store.readRegistered();
      expect(stored?.token, 'apns-token-1');
      provider.dispose();
    });

    test('rotates token by unregistering old token before registering new one', () async {
      final calls = <String>[];
      final api = WachbuchApi(
        baseUrl: 'https://wache.example.org',
        token: 'tok-1',
        client: MockClient((request) async {
          calls.add('${request.method}:${jsonDecode(request.body)['token']}');
          return http.Response(jsonEncode({'ok': true}), 201);
        }),
      );
      final provider = _FakePushProvider(platform: 'android', token: 'fcm-1');
      final service = MobilePushService(
        api: api,
        provider: provider,
        store: MobilePushStore(),
      );

      await service.sync();
      provider.token = 'fcm-2';
      await service.sync();

      expect(calls, ['POST:fcm-1', 'DELETE:fcm-1', 'POST:fcm-2']);
      provider.dispose();
    });

    test('disabling switch unregisters and clears stored registration', () async {
      final calls = <String>[];
      final api = WachbuchApi(
        baseUrl: 'https://wache.example.org',
        token: 'tok-1',
        client: MockClient((request) async {
          calls.add(request.method);
          return http.Response(jsonEncode({'ok': true}), 200);
        }),
      );
      final provider = _FakePushProvider(platform: 'ios', token: 'apns-2');
      final store = MobilePushStore();
      final service = MobilePushService(api: api, provider: provider, store: store);

      await service.sync();
      await service.setEnabled(false);
      await service.sync();

      expect(calls, ['POST', 'DELETE']);
      expect(await store.readEnabled(), isFalse);
      expect(await store.readRegistered(), isNull);
      provider.dispose();
    });

    test('logout clears local registration even when server is unreachable', () async {
      final store = MobilePushStore();
      await store.writeRegistered(
        const PushRegistration(
          platform: 'ios',
          token: 'apns-offline',
          serverKey: 'https://wache.example.org',
        ),
      );
      final api = WachbuchApi(
        baseUrl: 'https://wache.example.org',
        token: 'tok-1',
        client: MockClient((_) async => throw http.ClientException('offline')),
      );
      final provider = _FakePushProvider(platform: 'ios', token: 'apns-offline');
      final service = MobilePushService(api: api, provider: provider, store: store);

      await service.unregisterOnLogout();

      expect(await store.readRegistered(), isNull);
      provider.dispose();
    });

    test('clears stored registration on 404 or 410 during sync', () async {
      final store = MobilePushStore();
      await store.writeRegistered(
        const PushRegistration(
          platform: 'ios',
          token: 'stale-token',
          serverKey: 'https://wache.example.org',
        ),
      );
      final api = WachbuchApi(
        baseUrl: 'https://wache.example.org',
        token: 'tok-1',
        client: MockClient((_) async => http.Response(jsonEncode({'error': 'gone'}), 410)),
      );
      final provider = _FakePushProvider(platform: 'ios', token: 'new-token');
      final service = MobilePushService(api: api, provider: provider, store: store);

      await service.sync();

      expect(await store.readRegistered(), isNull);
      provider.dispose();
    });

    test('skips registration when token is null or demo API is used', () async {
      final demo = DemoWachbuchApi(profile: demoProfileFor(DemoService.rettungsdienst));
      final provider = _FakePushProvider(platform: 'ios', token: null);
      final store = MobilePushStore();
      final service = MobilePushService(api: demo, provider: provider, store: store);

      await service.sync();
      await demo.registerPushDevice(platform: 'ios', token: 'x');
      await demo.unregisterPushDevice(platform: 'ios', token: 'x');

      expect(await store.readRegistered(), isNull);
      provider.dispose();
    });

    test('MethodChannelPushTokenProvider handles MissingPluginException safely', () async {
      const channel = MethodChannel('de.katschko.staffeta/push_test');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      final provider = MethodChannelPushTokenProvider(
        channel: channel,
        platformOverride: 'ios',
      );
      expect(await provider.getToken(), isNull);
      expect(await provider.getInitialNotificationUrl(), isNull);
    });

    test('resolveRoute maps known server paths and rejects external URLs', () {
      expect(MobilePushService.resolveRoute('/uebersicht/'), MobilePushDestination.overview);
      expect(MobilePushService.resolveRoute('/uebergaben/12/'), MobilePushDestination.handovers);
      expect(MobilePushService.resolveRoute('/maengel/'), MobilePushDestination.defects);
      expect(MobilePushService.resolveRoute('/fuhrpark/v/rtw-1/'), MobilePushDestination.assets);
      expect(MobilePushService.resolveRoute('/geraete/'), MobilePushDestination.assets);
      expect(MobilePushService.resolveRoute('/checklisten/'), MobilePushDestination.checklists);
      expect(MobilePushService.resolveRoute('/kaffeekasse/kasse/'), MobilePushDestination.coffee);
      expect(MobilePushService.resolveRoute('/kalender/'), MobilePushDestination.calendar);
      expect(MobilePushService.resolveRoute('/dienstanweisungen/'), MobilePushDestination.readingObligations);
      expect(MobilePushService.resolveRoute('/pinnwand/'), MobilePushDestination.pinboard);
      expect(MobilePushService.resolveRoute('/chat/'), MobilePushDestination.chat);
      expect(MobilePushService.resolveRoute('/benachrichtigungen/'), MobilePushDestination.notices);
      expect(MobilePushService.resolveRoute('https://evil.example/fuhrpark/'), MobilePushDestination.notices);
      expect(MobilePushService.resolveRoute('//evil.example/chat/'), MobilePushDestination.notices);
      expect(MobilePushService.resolveRoute(null), MobilePushDestination.notices);
    });
  });
}
