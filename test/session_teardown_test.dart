import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wachbuch_mobile/auth/session_store.dart';
import 'package:wachbuch_mobile/demo/demo_profiles.dart';
import 'package:wachbuch_mobile/main.dart';
import 'package:wachbuch_mobile/screens/login_screen.dart';
import 'package:wachbuch_mobile/screens/server_setup_screen.dart';
import 'package:wachbuch_mobile/security/chat_biometrics.dart';
import 'package:wachbuch_mobile/security/secure_storage.dart';
import 'package:wachbuch_mobile/services/crew_reminder_service.dart';
import 'package:wachbuch_mobile/services/mobile_push_service.dart';
import 'package:wachbuch_mobile/state/chat_history_store.dart';
import 'package:wachbuch_mobile/state/chat_media_store.dart';
import 'package:wachbuch_mobile/state/crypto_session.dart';

class _MemorySessionStore extends SessionStore {
  _MemorySessionStore({this.url, this.token});

  String? url;
  String? token;
  DateTime? expiresAt;

  @override
  Future<String?> readServerUrl() async => url;

  @override
  Future<String?> readToken() async => token;

  @override
  Future<DateTime?> readTokenExpiresAt() async => expiresAt;

  @override
  Future<void> writeServerUrl(String value) async => url = value;

  @override
  Future<void> writeToken(String value, {DateTime? expiresAt}) async {
    token = value;
    this.expiresAt = expiresAt;
  }

  @override
  Future<void> clearToken() async {
    token = null;
    expiresAt = null;
  }

  @override
  Future<void> clearAll() async {
    url = null;
    token = null;
    expiresAt = null;
  }

  @override
  Future<bool> isTokenExpired({DateTime? now}) async => false;
}

const _jwk = {'kty': 'EC', 'crv': 'P-256', 'd': 'geheim'};

void _usePhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    CryptoSession.instance.lock();
    // Build ohne Push: Die native Seite antwortet sofort mit null.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel(MethodChannelPushTokenProvider.channelName),
      (_) async => null,
    );
  });

  testWidgets('Abmelden sperrt die entschlüsselte Chat-Identität', (tester) async {
    _usePhone(tester);
    final demo = DemoService.rettungsdienst;
    final store = _MemorySessionStore(
      url: demo.serverUrl,
      token: 'wb_demo_${demo.id}',
    );
    await tester.pumpWidget(WachbuchApp(store: store));
    await tester.binding.setLocale('de', '');
    await tester.pumpAndSettle();

    CryptoSession.instance.unlockWith(_jwk);
    expect(CryptoSession.instance.isUnlocked, isTrue);

    await tester.tap(find.text('Konto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abmelden'));
    await tester.pumpAndSettle();

    expect(CryptoSession.instance.isUnlocked, isFalse);
  });

  testWidgets('App-Start und Abmelden verwerfen entschlüsselte Chat-Dateien',
      (tester) async {
    _usePhone(tester);
    final media = ChatMediaStore.instance;
    final leftover = media.newFile()..writeAsStringSync('Video vom letzten Lauf');
    final demo = DemoService.rettungsdienst;
    await tester.pumpWidget(WachbuchApp(
      store: _MemorySessionStore(
        url: demo.serverUrl,
        token: 'wb_demo_${demo.id}',
      ),
    ));
    await tester.binding.setLocale('de', '');
    await tester.pumpAndSettle();
    expect(leftover.existsSync(), isFalse);

    final open = media.newFile()..writeAsStringSync('offenes Video');
    media.putImage('bild', Uint8List(3), epoch: media.epoch);
    await media.markHintSeen();
    final epoch = media.epoch;
    await tester.tap(find.text('Konto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abmelden'));
    await tester.pumpAndSettle();

    expect(open.existsSync(), isFalse);
    expect(media.image('bild'), isNull);
    expect(media.epoch, isNot(epoch));
    expect(await media.hintSeen(), isFalse);
  });

  testWidgets('App-Start ohne Anmeldung und Abmelden löschen alle Chat-Daten',
      (tester) async {
    _usePhone(tester);
    var biometricsCleared = 0;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(ChatBiometrics.channel, (call) async {
      if (call.method == 'clear') biometricsCleared++;
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(ChatBiometrics.channel, null),
    );
    final root = Directory.systemTemp.createTempSync('abmelden-test');
    ChatHistoryStore.root = root;
    addTearDown(ChatHistoryStore.clearAll);
    final storage = createWachbuchSecureStorage();
    const waiting = 'wachbuch_chat_outbox_abc';
    Future<void> leaveBehind() async {
      root.createSync(recursive: true);
      File('${root.path}/station.json').writeAsStringSync('{}');
      await storage.write(key: waiting, value: '[]');
    }

    await leaveBehind();
    await tester.pumpWidget(WachbuchApp(
      key: UniqueKey(),
      store: _MemorySessionStore(url: 'https://wache.example.org'),
    ));
    await tester.pumpAndSettle();
    expect(root.existsSync(), isFalse);
    expect(await storage.read(key: waiting), isNull);
    expect(biometricsCleared, 1);

    // Mit gültiger Anmeldung bleibt beim Start alles liegen.
    await leaveBehind();
    final demo = DemoService.rettungsdienst;
    await tester.pumpWidget(WachbuchApp(
      key: UniqueKey(),
      store: _MemorySessionStore(
        url: demo.serverUrl,
        token: 'wb_demo_${demo.id}',
      ),
    ));
    await tester.binding.setLocale('de', '');
    await tester.pumpAndSettle();
    expect(root.existsSync(), isTrue);
    expect(await storage.read(key: waiting), isNotNull);
    expect(biometricsCleared, 1);

    await tester.tap(find.text('Konto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abmelden'));
    await tester.pumpAndSettle();
    expect(root.existsSync(), isFalse);
    expect(await storage.read(key: waiting), isNull);
    expect(biometricsCleared, 2);
  });

  testWidgets('andere Wache: Der alte Chatverlauf verschwindet beim Start',
      (tester) async {
    _usePhone(tester);
    ChatHistoryStore.root = Directory.systemTemp.createTempSync('wache-test');
    addTearDown(ChatHistoryStore.clearAll);
    final old = File('${ChatHistoryStore.root.path}/alte-wache/station.json')
      ..createSync(recursive: true);
    final client = MockClient((request) async => request.url.path == '/api/v1/me/'
        ? http.Response(
            jsonEncode(<String, dynamic>{
              'ok': true,
              'user': {'id': 1, 'username': 'ich'},
              'membership': {
                'role': 'member',
                'station': {'id': 8, 'name': 'Neu', 'modules': <String, bool>{}},
              },
            }),
            200,
          )
        : http.Response('{}', 404));
    await tester.pumpWidget(WachbuchApp(
      store: _MemorySessionStore(url: 'https://wache.example.org', token: 'wb_x'),
      apiFactory: (baseUrl, {token, onUnauthorized}) =>
          WachbuchApi(baseUrl: baseUrl, token: token, client: client),
      reminderSchedulerFactory: () => _NoopScheduler(),
    ));
    await tester.binding.setLocale('de', '');
    await tester.pumpAndSettle();
    expect(old.existsSync(), isFalse);
  });

  testWidgets('Serverwechsel sperrt die entschlüsselte Chat-Identität', (tester) async {
    _usePhone(tester);
    final store = _MemorySessionStore(url: 'https://wache.example.org');
    await tester.pumpWidget(WachbuchApp(store: store));
    await tester.binding.setLocale('de', '');
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);

    CryptoSession.instance.unlockWith(_jwk);
    await tester.tap(find.byTooltip('Server ändern'));
    await tester.pumpAndSettle();

    expect(find.byType(ServerSetupScreen), findsOneWidget);
    expect(CryptoSession.instance.isUnlocked, isFalse);
  });

  group('zentrale Abmeldung bei 401/403', () {
    Future<_MemorySessionStore> pumpWithServer(
      WidgetTester tester,
      int status,
      String message,
    ) async {
      _usePhone(tester);
      final store = _MemorySessionStore(
        url: 'https://wache.example.org',
        token: 'wb_alt',
      );
      CryptoSession.instance.unlockWith(_jwk);
      final client = MockClient((request) async {
        if (request.method == 'DELETE') return http.Response('', 401);
        return http.Response(
          jsonEncode(<String, dynamic>{
            'ok': false,
            'error': {
              'code': status == 401 ? 'auth_required' : 'forbidden',
              'message': message,
            },
          }),
          status,
        );
      });
      await tester.pumpWidget(
        WachbuchApp(
          store: store,
          apiFactory: (baseUrl, {token, onUnauthorized}) => WachbuchApi(
            baseUrl: baseUrl,
            token: token,
            client: client,
            onUnauthorized: onUnauthorized,
          ),
          reminderSchedulerFactory: () => _NoopScheduler(),
        ),
      );
      await tester.binding.setLocale('de', '');
      await tester.pumpAndSettle();
      return store;
    }

    testWidgets('401 meldet app-weit ab und sperrt die Krypto-Sitzung', (tester) async {
      final store = await pumpWithServer(
        tester,
        401,
        'Ungültiges oder widerrufenes API-Token.',
      );

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(store.token, isNull);
      expect(CryptoSession.instance.isUnlocked, isFalse);
      expect(
        find.text('Anmeldung abgelaufen oder widerrufen. Bitte erneut anmelden.'),
        findsOneWidget,
      );
    });

    testWidgets('403 ohne aktive Mitgliedschaft zeigt eigenen Hinweis', (tester) async {
      final store = await pumpWithServer(tester, 403, 'Kein aktiver Wachenzugang.');

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(store.token, isNull);
      expect(
        find.text(
          'Für dieses Konto gibt es keinen aktiven Wachenzugang. '
          'Bitte an die Wachenleitung wenden.',
        ),
        findsOneWidget,
      );
    });
  });
}

class _NoopScheduler implements ReminderScheduler {
  @override
  Future<void> requestPermission() async {}

  @override
  Future<bool> notificationsAllowed() async => true;

  @override
  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required DateTime at,
  }) async {}

  @override
  Future<bool> show({
    required int id,
    required String title,
    required String body,
    ReminderChannel channel = ReminderChannel.vehicleRelease,
  }) async =>
      true;

  @override
  Future<void> cancel(int id) async {}
}
