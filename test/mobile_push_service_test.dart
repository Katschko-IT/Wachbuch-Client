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
  Future<String?> getToken() async {
    asked++;
    await gate?.future;
    return token;
  }

  Completer<void>? gate;

  int asked = 0;
  int deleted = 0;

  @override
  Future<void> deleteToken() async => deleted++;

  @override
  Future<void> setOpenConversation(String? path) async {}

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

    test('meldet ein unverändertes Gerät nach einem Tag erneut an', () async {
      // Der Server kann das Gerät inzwischen entfernt haben.
      final calls = <String>[];
      final provider = _FakePushProvider(platform: 'android', token: 'fcm-1');
      final service = MobilePushService(
        api: WachbuchApi(
          baseUrl: 'https://wache.example.org',
          token: 'tok-1',
          client: MockClient((request) async {
            calls.add(request.method);
            return http.Response(jsonEncode({'ok': true}), 201);
          }),
        ),
        provider: provider,
        store: MobilePushStore(),
      );
      await service.sync();
      await service.sync();
      expect(calls, ['POST']);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(
        'staffeta_push_registered_at',
        DateTime.now().subtract(const Duration(days: 2)).millisecondsSinceEpoch,
      );
      await service.sync();
      await service.sync();
      expect(calls, ['POST', 'POST'], reason: 'erneuert, ohne vorher abzumelden');
      provider.dispose();
    });

    test('nach einem Passwortwechsel meldet sich das Gerät neu an', () async {
      // Der Server hat Push auf allen Geräten beendet, auch auf diesem.
      var posts = 0;
      final provider = _FakePushProvider(platform: 'android', token: 'fcm-1');
      final service = MobilePushService(
        api: WachbuchApi(
          baseUrl: 'https://wache.example.org',
          token: 'tok-1',
          client: MockClient((request) async {
            posts++;
            return http.Response(
              jsonEncode({'ok': posts != 2}),
              posts == 2 ? 422 : 201,
            );
          }),
        ),
        provider: provider,
        store: MobilePushStore(),
      );
      // Ein Abgleich läuft noch: Seine Anmeldung kann vor dem Wechsel liegen.
      final gate = provider.gate = Completer<void>();
      final running = service.sync();
      final again = service.registerAgain();
      gate.complete();
      await running;
      await again;
      expect(posts, 2);
      // Der Versuch scheiterte; der nächste Abgleich holt ihn einmal nach.
      await service.sync();
      await service.sync();
      expect(posts, 3);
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

    test('anderes Konto auf demselben Server registriert das Token neu', () async {
      final registered = <String?>[];
      final provider = _FakePushProvider(platform: 'ios', token: 'apns-1');
      for (final token in ['tok-a', 'tok-a', 'tok-b']) {
        final api = WachbuchApi(
          baseUrl: 'https://wache.example.org',
          token: token,
          client: MockClient((request) async {
            registered.add(request.headers['Authorization']);
            return http.Response(jsonEncode({'ok': true}), 200);
          }),
        );
        await MobilePushService(
          api: api,
          provider: provider,
          store: MobilePushStore(),
        ).sync();
      }
      expect(registered, ['Token tok-a', 'Token tok-b']);
      provider.dispose();
    });

    test('Abmelden während der Registrierung meldet das Gerät wieder ab', () async {
      final calls = <String>[];
      late final WachbuchApi api;
      api = WachbuchApi(
        baseUrl: 'https://wache.example.org',
        token: 'tok-1',
        client: MockClient((request) async {
          calls.add(request.method);
          api.endSession();
          return http.Response(jsonEncode({'ok': true}), 200);
        }),
      );
      final provider = _FakePushProvider(platform: 'ios', token: 'apns-1');
      final store = MobilePushStore();
      final service = MobilePushService(api: api, provider: provider, store: store);

      await service.sync();
      expect(calls, ['POST', 'DELETE']);
      expect(await store.readRegistered(), isNull);

      await service.sync();
      expect(calls, ['POST', 'DELETE']);
      provider.dispose();
    });

    test('Abschalten während der Registrierung meldet das Gerät wieder ab', () async {
      final calls = <String>[];
      final store = MobilePushStore();
      final provider = _FakePushProvider(platform: 'ios', token: 'apns-1');
      late final MobilePushService service;
      final api = WachbuchApi(
        baseUrl: 'https://wache.example.org',
        token: 'tok-1',
        client: MockClient((request) async {
          calls.add(request.method);
          if (request.method == 'POST') await service.setEnabled(false);
          return http.Response(jsonEncode({'ok': true}), 200);
        }),
      );
      service = MobilePushService(api: api, provider: provider, store: store);

      await service.sync();

      expect(calls, ['POST', 'DELETE']);
      expect(await store.readRegistered(), isNull);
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
      expect(provider.deleted, 1);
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

    test('ohne Erlaubnis des Systems: kein Token, alte Registrierung weg', () async {
      final calls = <String>[];
      final api = WachbuchApi(
        baseUrl: 'https://wache.example.org',
        token: 'tok-1',
        client: MockClient((request) async {
          calls.add(request.method);
          return http.Response(jsonEncode({'ok': true}), 200);
        }),
      );
      final provider = _FakePushProvider(platform: 'android', token: 'fcm-1');
      final store = MobilePushStore();
      var allowed = true;
      final service = MobilePushService(
        api: api,
        provider: provider,
        store: store,
        notificationsAllowed: () async => allowed,
      );

      await service.sync();
      allowed = false;
      await service.sync();
      await service.sync();

      expect(provider.asked, 1);
      expect(provider.deleted, 1);
      expect(calls, ['POST', 'DELETE']);
      expect(await store.readRegistered(), isNull);
      expect(await store.readEnabled(), isTrue);
      provider.dispose();
    });

    test('Abschalten während der Token-Anfrage registriert nichts', () async {
      final calls = <String>[];
      final api = WachbuchApi(
        baseUrl: 'https://wache.example.org',
        token: 'tok-1',
        client: MockClient((request) async {
          calls.add(request.method);
          return http.Response(jsonEncode({'ok': true}), 200);
        }),
      );
      final provider = _FakePushProvider(platform: 'ios', token: 'apns-1')
        ..gate = Completer<void>();
      final store = MobilePushStore();
      final service = MobilePushService(api: api, provider: provider, store: store);

      final sync = service.sync();
      await pumpEventQueue();
      await service.setEnabled(false);
      provider.gate!.complete();
      await sync;

      expect(calls, isEmpty);
      expect(await store.readRegistered(), isNull);
      provider.dispose();
    });

    test('MethodChannelPushTokenProvider spricht den nativen Vertrag', () async {
      const channel = MethodChannel('de.katschko.staffeta/push_test2');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final calls = <(String, Object?)>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add((call.method, call.arguments));
        return switch (call.method) {
          'getToken' => ' fcm-1 ',
          'getInitialNotificationUrl' => '/chat/privat/7/',
          _ => null,
        };
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final provider = MethodChannelPushTokenProvider(
        channel: channel,
        platformOverride: 'android',
      );
      expect(await provider.getToken(), 'fcm-1');
      expect(await provider.getInitialNotificationUrl(), '/chat/privat/7/');
      await provider.setOpenConversation('/chat/');
      await provider.deleteToken();
      expect(calls, [
        ('getToken', null),
        ('getInitialNotificationUrl', null),
        ('setOpenConversation', '/chat/'),
        ('deleteToken', null),
      ]);

      Future<void> native(String method, Object? argument) =>
          messenger.handlePlatformMessage(
            channel.name,
            channel.codec.encodeMethodCall(MethodCall(method, argument)),
            (_) {},
          );
      final urls = <String>[];
      final tokens = <String>[];
      provider.onNotificationUrl.listen(urls.add);
      provider.onTokenRefresh.listen(tokens.add);
      await native('onNotificationUrl', '/chat/');
      await native('onTokenRefresh', 'fcm-2');
      await native('onNotificationUrl', null);
      await native('unbekannt', 'x');
      await pumpEventQueue();
      expect(urls, ['/chat/']);
      expect(tokens, ['fcm-2']);
    });

    testWidgets('getToken wartet nicht endlos auf Google oder Apple', (tester) async {
      const channel = MethodChannel('de.katschko.staffeta/push_test3');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        (_) => Completer<String?>().future,
      );
      final provider = MethodChannelPushTokenProvider(
        channel: channel,
        platformOverride: 'ios',
      );
      Object? token = 'offen';
      unawaited(provider.getToken().then((value) => token = value));
      await tester.pump(const Duration(seconds: 29));
      expect(token, 'offen');
      await tester.pump(const Duration(seconds: 2));
      expect(token, isNull);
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
      expect(MobilePushService.resolveRoute('/chat/privat/'), MobilePushDestination.privateChat);
      expect(MobilePushService.resolveRoute('/chat/privat/12/'), MobilePushDestination.privateChat);
      expect(MobilePushService.resolveRoute('/chat/gruppe/3/'), MobilePushDestination.groupChat);
      expect(MobilePushService.conversationId('/chat/privat/12/'), 12);
      expect(MobilePushService.conversationId('/chat/gruppe/3/'), 3);
      expect(MobilePushService.conversationId('/chat/privat/'), isNull);
      expect(MobilePushService.conversationId('/chat/'), isNull);
      for (final url in [
        '/chat/privat/12/loeschen/',
        '/chat/privat/-1/',
        '/chat/privat/abc/',
        '/chat/5/ausblenden/',
        '/chat/schluessel.json',
        '/chatte/',
        'https://evil.example/chat/privat/12/',
        '//evil.example/chat/privat/12/',
      ]) {
        expect(MobilePushService.resolveRoute(url), MobilePushDestination.notices, reason: url);
        expect(MobilePushService.conversationId(url), isNull, reason: url);
      }
      expect(MobilePushService.resolveRoute('/benachrichtigungen/'), MobilePushDestination.notices);
      expect(MobilePushService.resolveRoute('https://evil.example/fuhrpark/'), MobilePushDestination.notices);
      expect(MobilePushService.resolveRoute('//evil.example/chat/'), MobilePushDestination.notices);
      expect(MobilePushService.resolveRoute(null), MobilePushDestination.notices);
    });
  });
}
