import 'dart:async';
import 'dart:convert';
import 'dart:io' show HandshakeException;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wachbuch_mobile/api/api_cache.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/api/server_links.dart';
import 'package:wachbuch_mobile/api/server_trust.dart';
import 'package:wachbuch_mobile/auth/session_store.dart';
import 'package:wachbuch_mobile/main.dart';
import 'package:wachbuch_mobile/screens/home_shell.dart';
import 'package:wachbuch_mobile/screens/login_screen.dart';
import 'package:wachbuch_mobile/screens/server_setup_screen.dart';
import 'package:wachbuch_mobile/services/app_update_service.dart';
import 'package:wachbuch_mobile/services/crew_reminder_service.dart';
import 'package:wachbuch_mobile/services/mobile_push_service.dart';
import 'package:wachbuch_mobile/state/crypto_session.dart';
import 'package:wachbuch_mobile/ui/app_update_card.dart';
import 'package:wachbuch_mobile/widgets/update_dialog.dart';

const _serverA = 'https://wache.example.org';
const _serverB = 'https://andere.example.org';
const _code = 'kopplungscode-1234567';
final _pinA = 'a' * 64;
final _pinB = 'b' * 64;
const _confirm = Key('link-confirm');

String _link(String url, {String? pin, bool pair = false}) => Uri(
      scheme: 'wachbuch',
      host: 'connect',
      queryParameters: {
        'url': url,
        if (pin != null) 'pin': 'sha256/$pin',
        if (pair) 'pair': _code,
      },
    ).toString();

class _Links implements ServerLinkSource {
  _Links([this.initial]);

  final Uri? initial;
  final controller = StreamController<Uri>.broadcast();

  @override
  Future<Uri?> getInitialLink() async => initial;

  /// Wie app_links: Der Startlink kommt im Stream noch einmal.
  @override
  Stream<Uri> get uriLinkStream async* {
    if (initial != null) yield initial!;
    yield* controller.stream;
  }
}

class _Scheduler implements ReminderScheduler {
  final scheduled = <int>{};

  @override
  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required DateTime at,
  }) async =>
      scheduled.add(id);

  @override
  Future<void> cancel(int id) async {
    await cancelGate?.future;
    scheduled.remove(id);
  }

  Completer<void>? cancelGate;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      invocation.memberName == #requestPermission
          ? Future<void>.value()
          : Future<bool>.value(true);
}

class _PushProvider implements PushTokenProvider {
  @override
  String? get platform => 'ios';

  @override
  Future<String?> getToken() async => 'geraet-1';

  @override
  Future<void> deleteToken() async => calls.add('deleteToken');

  @override
  Future<void> setOpenConversation(String? path) async =>
      calls.add('open $path');

  static final calls = <String>[];

  @override
  Future<String?> getInitialNotificationUrl() async => null;

  @override
  Stream<String> get onTokenRefresh => const Stream.empty();

  @override
  Stream<String> get onNotificationUrl => const Stream.empty();
}

/// Zwei Konten: `tok_a` (Wache-A) und das gekoppelte `tok_b` (Wache-B).
class _Server {
  final log = <String>[];
  bool revoked = false;
  Object? pairingError;
  Completer<void>? signOffGate;

  Future<http.Response> handle(http.Request request) async {
    final auth = request.headers['Authorization']?.split(' ').last ?? '-';
    log.add('$auth ${request.method} ${request.url.origin}${request.url.path}');
    final path = request.url.path;
    if (request.method == 'DELETE') {
      await signOffGate?.future;
      return http.Response('', 204);
    }
    if (path == '/api/v1/token/kopplung/') {
      if (pairingError != null) throw pairingError!;
      return http.Response(jsonEncode({'ok': true, 'token': 'tok_b'}), 200);
    }
    if (revoked) {
      return http.Response(
        jsonEncode({
          'ok': false,
          'error': {'code': 'auth_required', 'message': 'widerrufen'},
        }),
        401,
      );
    }
    final b = auth == 'tok_b';
    return http.Response(
      jsonEncode({
        'ok': true,
        'results': [
          if (path == '/api/v1/fahrzeuge/sperren/' && !b)
            {
              'key': 'sperre-1',
              'vehicle': 'RTW 1',
              'locked_until': DateTime.now()
                  .add(const Duration(hours: 1))
                  .toUtc()
                  .toIso8601String(),
            },
        ],
        if (path == '/api/v1/me/') ...{
          'user': {'id': b ? 2 : 1, 'username': b ? 'berta' : 'anton'},
          'membership': {
            'role': 'member',
            'station': {'id': b ? 2 : 1, 'name': b ? 'Wache-B' : 'Wache-A'},
          },
        },
      }),
      200,
    );
  }
}

/// Schlüsselspeicher, der auf Wunsch jeden Zugriff auf das Token verweigert.
class _BrokenStore extends SessionStore {
  bool clearFails = false;
  bool writeFails = false;

  @override
  Future<void> clearToken() async {
    if (clearFails) throw PlatformException(code: 'keystore');
    await super.clearToken();
  }

  @override
  Future<void> writeToken(String token, {DateTime? expiresAt}) async {
    if (writeFails) throw PlatformException(code: 'keystore');
    await super.writeToken(token, expiresAt: expiresAt);
  }
}

class _App {
  final server = _Server();
  final store = _BrokenStore();
  final scheduler = _Scheduler();
  late final _Links links;

  Future<void> pump(
    WidgetTester tester, {
    String? url = _serverA,
    String? token = 'tok_a',
    String? initialLink,
    AppUpdateService Function()? appUpdate,
  }) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    links = _Links(initialLink == null ? null : Uri.parse(initialLink));
    if (url != null) await store.writeServerUrl(url);
    if (token != null) await store.writeToken(token);
    await tester.pumpWidget(
      WachbuchApp(
        store: store,
        linkSource: links,
        reminderSchedulerFactory: () => scheduler,
        pushTokenProviderFactory: _PushProvider.new,
        appUpdateServiceFactory: appUpdate,
        apiFactory: (baseUrl, {token, onUnauthorized}) => WachbuchApi(
          baseUrl: baseUrl,
          token: token,
          client: MockClient(server.handle),
          cache: token == null
              ? null
              : SecureApiCache.forSession(baseUrl: baseUrl, token: token),
          onUnauthorized: onUnauthorized,
        ),
      ),
    );
    await tester.binding.setLocale('de', '');
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester, String link) async {
    links.controller.add(Uri.parse(link));
    await tester.pumpAndSettle();
  }

  Future<List<String>> cacheKeys() async =>
      (await const FlutterSecureStorage().readAll())
          .keys
          .where((key) => key.startsWith('wachbuch_cache_'))
          .toList();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    // Die Update-Prüfung läuft über einen eigenen Client: hier stilllegen.
    SharedPreferences.setMockInitialValues({
      'last_update_check': DateTime.now().toIso8601String(),
    });
    PackageInfo.setMockInitialValues(
      appName: 'Staffeta',
      packageName: 'de.wachbuch.mobile',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
    ServerTrust.resetForTest();
    CryptoSession.instance.lock();
  });

  group('Link von außen', () {
    testWidgets('Kopplungslink wirkt erst nach Bestätigung', (tester) async {
      final app = _App();
      await app.pump(tester);
      await app.open(tester, _link(_serverB, pin: _pinB, pair: true));

      expect(
        tester.widget<Text>(find.byKey(const Key('link-confirm-server'))).data,
        _serverB,
      );
      expect(find.text('Du wirst dabei auf diesem Gerät abgemeldet.'), findsOneWidget);
      expect(app.server.log.where((e) => e.contains(_serverB)), isEmpty);

      await tester.tap(find.text('Abbrechen'));
      await tester.pumpAndSettle();
      expect(await app.store.readToken(), 'tok_a');
      expect(await app.store.readServerUrl(), _serverA);
      expect(app.server.log.where((e) => e.contains(_serverB)), isEmpty);
      expect(ServerTrust.pinFor(_serverB), isNull);
    });

    testWidgets('Kaltstart fragt genau einmal nach', (tester) async {
      final app = _App();
      await app.pump(tester, initialLink: _link(_serverB));

      expect(find.byKey(_confirm), findsOneWidget);
      expect(await app.store.readToken(), 'tok_a');
      await tester.tap(find.text('Abbrechen'));
      await tester.pumpAndSettle();
      expect(find.byKey(_confirm), findsNothing);
      expect(find.byType(HomeShell), findsOneWidget);
      expect(await app.store.readServerUrl(), _serverA);
    });

    testWidgets('ersetzt den Fingerabdruck eines bekannten Servers nie',
        (tester) async {
      await ServerTrust.remember(_serverA, _pinA);
      final app = _App();
      await app.pump(tester);
      for (final pair in [false, true]) {
        await app.open(tester, _link(_serverA, pin: _pinB, pair: pair));
        expect(find.text('Link nicht übernommen'), findsOneWidget);
        await tester.tap(find.text('Schließen'));
        await tester.pumpAndSettle();
      }
      expect(ServerTrust.pinFor(_serverA), _pinA);
      expect(await app.store.readToken(), 'tok_a');
    });

    testWidgets('Serverwechsel übernimmt neuen und verwirft alten Fingerabdruck',
        (tester) async {
      await ServerTrust.remember(_serverA, _pinA);
      final app = _App();
      await app.pump(tester);
      await app.open(tester, _link(_serverB, pin: _pinB));
      await tester.tap(find.byKey(_confirm));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(ServerTrust.pinFor(_serverA), isNull);
      expect(ServerTrust.pinFor(_serverB), _pinB);
      expect(app.server.log, contains('tok_a DELETE $_serverA/api/v1/token/'));
    });

    testWidgets('fehlgeschlagene Kopplung meldet sich und behält die Sitzung',
        (tester) async {
      final app = _App();
      await app.pump(tester);
      app.server.pairingError = const HandshakeException('abgelaufen');
      await app.open(tester, _link(_serverB, pin: _pinB, pair: true));
      await tester.tap(find.byKey(_confirm));
      await tester.pumpAndSettle();

      expect(find.text('Kopplung fehlgeschlagen'), findsOneWidget);
      expect(find.textContaining('Zertifikat des Servers'), findsOneWidget);
      expect(await app.store.readToken(), 'tok_a');
      expect(ServerTrust.pinFor(_serverB), isNull);
    });
  });

  testWidgets('Kopplung während einer Anmeldung trennt beide Konten',
      (tester) async {
    final app = _App();
    await app.pump(tester);
    expect(find.text('Wache-A'), findsWidgets);
    expect(app.scheduler.scheduled, isNotEmpty);
    expect(app.server.log, contains('tok_a POST $_serverA/api/v1/push/geraete/'));
    CryptoSession.instance.unlockWith(const {'kty': 'EC'});
    unawaited(tester.state<NavigatorState>(find.byType(Navigator).first).push(
          MaterialPageRoute<void>(builder: (_) => const Text('Unterseite A')),
        ));
    await tester.pumpAndSettle();
    app.server.log.clear();

    await app.open(tester, _link(_serverA, pair: true));
    await tester.tap(find.byKey(_confirm));
    await tester.pumpAndSettle();

    expect(find.text('Unterseite A'), findsNothing);
    expect(find.text('Wache-A'), findsNothing);
    expect(find.text('Wache-B'), findsWidgets);
    expect(await app.store.readToken(), 'tok_b');
    expect(CryptoSession.instance.isUnlocked, isFalse);
    expect(app.scheduler.scheduled, isEmpty);
    final a = app.server.log.where((e) => e.startsWith('tok_a')).toList();
    expect(a, [
      'tok_a DELETE $_serverA/api/v1/push/geraete/',
      'tok_a DELETE $_serverA/api/v1/token/',
    ]);
    expect(app.server.log, contains('tok_b POST $_serverA/api/v1/push/geraete/'));
    expect(_PushProvider.calls, contains('deleteToken'));
  });

  group('Verspätete Antwort nach einem bestätigten Kopplungslink', () {
    Future<void> pairDuringRequest(
      WidgetTester tester, {
      required String? url,
      required Future<void> Function() start,
    }) async {
      final gate = Completer<void>();
      var reached = false;
      await http.runWithClient(() async {
        final app = _App();
        await app.pump(tester, url: url, token: null);
        await start();
        // Knöpfe zeigen währenddessen eine Ladeanzeige: kein pumpAndSettle.
        await tester.pump(const Duration(milliseconds: 100));
        expect(reached, isTrue);
        app.links.controller.add(Uri.parse(_link(_serverB, pair: true)));
        for (var i = 0; i < 5; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        await tester.tap(find.byKey(_confirm));
        await tester.pumpAndSettle();
        expect(find.text('Wache-B'), findsWidgets);

        gate.complete();
        await tester.pumpAndSettle();
        expect(find.byType(HomeShell), findsOneWidget);
        expect(await app.store.readToken(), 'tok_b');
        expect(await app.store.readServerUrl(), _serverB);
      }, () => MockClient((request) async {
            if (request.url.path.contains('check-update')) {
              return http.Response('{}', 404);
            }
            reached = true;
            await gate.future;
            return http.Response(jsonEncode({'ok': true, 'token': 'tok_alt'}), 200);
          }));
    }

    testWidgets('der Anmeldung ersetzt die neue Sitzung nicht', (tester) async {
      await pairDuringRequest(tester, url: _serverA, start: () async {
        await tester.enterText(find.byType(TextFormField).at(0), 'anton');
        await tester.enterText(find.byType(TextFormField).at(1), 'geheim123');
        await tester.testTextInput.receiveAction(TextInputAction.done);
      });
    });

    testWidgets('der Servereinrichtung beendet die neue Sitzung nicht',
        (tester) async {
      await pairDuringRequest(tester, url: null, start: () async {
        await tester.enterText(find.byType(TextFormField), _serverA);
        await tester.pump();
        await tester.tap(find.widgetWithText(FilledButton, 'Bestätigen'));
      });
    });
  });

  testWidgets('hängende Abmeldung verdrängt eine neue Kopplung nicht',
      (tester) async {
    final app = _App();
    await app.pump(tester);
    app.scheduler.cancelGate = Completer<void>();
    await tester.tap(find.text('Konto'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Abmelden'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abmelden'));
    await tester.pumpAndSettle();
    await app.open(tester, _link(_serverB, pair: true));
    await tester.tap(find.byKey(_confirm));
    await tester.pumpAndSettle();
    expect(find.text('Wache-B'), findsWidgets);

    app.scheduler.cancelGate!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(HomeShell), findsOneWidget);
    expect(await app.store.readToken(), 'tok_b');
  });

  testWidgets('401 schließt geöffnete Seiten und Bottom-Sheets', (tester) async {
    final app = _App();
    await app.pump(tester);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
    unawaited(navigator.push(
      MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('Chat'))),
    ));
    await tester.pumpAndSettle();
    unawaited(showModalBottomSheet<void>(
      context: tester.element(find.text('Chat')),
      builder: (_) => const Text('Blatt'),
    ));
    await tester.pumpAndSettle();

    app.server.revoked = true;
    // Nächster Abgleich der Erinnerungen liefert 401.
    await tester.pump(const Duration(minutes: 3));
    await tester.pumpAndSettle();

    expect(find.text('Chat', skipOffstage: false), findsNothing);
    expect(find.text('Blatt', skipOffstage: false), findsNothing);
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('Abmelden gelingt auch bei gestörtem Schlüsselspeicher',
      (tester) async {
    final app = _App();
    await app.pump(tester);
    app.store.clearFails = true;
    await tester.tap(find.text('Konto'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Abmelden'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abmelden'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(await app.cacheKeys(), isEmpty);
    expect(app.server.log, contains('tok_a DELETE $_serverA/api/v1/token/'));
  });

  test('clearAll verwirft die Adresse auch ohne Schlüsselspeicher', () async {
    final store = _BrokenStore();
    await store.writeServerUrl(_serverA);
    store.clearFails = true;
    await expectLater(store.clearAll(), throwsA(isA<PlatformException>()));
    expect(await store.readServerUrl(), isNull);
  });

  testWidgets('Kopplung ohne speicherbares Token endet auf der Anmeldeseite',
      (tester) async {
    final app = _App();
    await app.pump(tester);
    app.store.writeFails = true;
    await app.open(tester, _link(_serverB, pin: _pinB, pair: true));
    await tester.tap(find.byKey(_confirm));
    await tester.pumpAndSettle();

    expect(find.text('Kopplung fehlgeschlagen'), findsOneWidget);
    await tester.tap(find.text('Schließen'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(HomeShell), findsNothing);
    expect(await app.store.readServerUrl(), _serverB);
    expect(ServerTrust.pinFor(_serverB), _pinB);
  });

  testWidgets('Abmelden wartet nicht auf den Server', (tester) async {
    final app = _App();
    await app.pump(tester);
    expect(await app.cacheKeys(), isNotEmpty);
    app.server.signOffGate = Completer<void>();

    await tester.tap(find.text('Konto'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Abmelden'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abmelden'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(await app.store.readToken(), isNull);
    expect(await app.cacheKeys(), isEmpty);
    // Push-Abmeldung und Widerruf brechen nach kurzer Zeit ab.
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(seconds: 5));
    expect(app.server.log.last, 'tok_a DELETE $_serverA/api/v1/token/');
    app.server.signOffGate!.complete();
    await tester.pump();
  });

  group('Pflicht-Update des Wachen-Servers', () {
    http.Client updateServer() => MockClient(
          (_) async => http.Response(
            jsonEncode({
              'ok': true,
              'has_update': true,
              'latest_version': '9.9.9',
              'download_url': 'https://fremd.example.org/app.apk',
              'force_update': true,
            }),
            200,
          ),
        );

    setUp(() => SharedPreferences.setMockInitialValues({}));

    testWidgets('wird auch nach dem Einrichten des Servers geprüft',
        (tester) async {
      await http.runWithClient(() async {
        final app = _App();
        await app.pump(tester, url: null, token: null);
        expect(find.byType(ForcedUpdateDialog), findsNothing);
        await app.open(tester, _link(_serverB));
        await tester.tap(find.byKey(_confirm));
        await tester.pumpAndSettle();
        expect(find.byType(ForcedUpdateDialog), findsOneWidget);
      }, updateServer);
    });

    testWidgets('führt in der Variante „direct“ nur zum eigenen Update',
        (tester) async {
      final requests = <http.BaseRequest>[];
      await http.runWithClient(() async {
        await _App().pump(
          tester,
          appUpdate: () => AppUpdateService(
            enabled: true,
            clientFactory: () => MockClient((request) async {
              requests.add(request);
              return http.Response('', 503);
            }),
          ),
        );
        expect(find.byType(AppUpdateRequiredDialog), findsOneWidget);
        expect(find.byType(ForcedUpdateDialog), findsNothing);
        expect(find.textContaining('fremd.example.org'), findsNothing);
        expect(requests, isEmpty);
      }, updateServer);
    });
  });

  testWidgets('Token ohne Server (iOS-Neuinstallation) wird verworfen',
      (tester) async {
    await ServerTrust.remember(_serverA, _pinA);
    await SecureApiCache.forSession(baseUrl: _serverA, token: 'tok_a')
        .writeJson('me', {'schema_version': 1});
    final app = _App();
    await app.pump(tester, url: null);

    expect(find.byType(ServerSetupScreen), findsOneWidget);
    expect(await app.store.readToken(), isNull);
    expect(await app.cacheKeys(), isEmpty);
    expect(ServerTrust.pinFor(_serverA), isNull);
  });
}
