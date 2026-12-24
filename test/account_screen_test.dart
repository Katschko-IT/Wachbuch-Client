import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart' show ImageSource;
import 'package:wachbuch_mobile/api/api_cache.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/demo/demo_api.dart';
import 'package:wachbuch_mobile/demo/demo_profiles.dart';
import 'package:wachbuch_mobile/screens/account_screen.dart';
import 'package:wachbuch_mobile/screens/home_shell.dart';
import 'package:wachbuch_mobile/services/chat_media_device.dart';
import 'package:wachbuch_mobile/services/connectivity_service.dart';
import 'package:wachbuch_mobile/state/account_state.dart';
import 'package:wachbuch_mobile/theme/app_theme.dart';

import 'test_localization.dart';

final Uint8List _jpeg = img.encodeJpg(img.Image(width: 4, height: 4));

/// Antwortet wie `core/api/account.py`; zeichnet jede Anfrage auf.
class _Server {
  final requests = <http.Request>[];
  String firstName = 'Mara';
  String lastName = 'Muster';
  String email = 'mara@example.org';
  bool picture = false;
  int pictureVersion = 1;
  bool canEdit = true;
  bool canChangePassword = true;
  bool tokenKept = true;
  bool offline = false;
  Map<String, Object?> twoFactor = {
    'available': true,
    'enabled': true,
    'authenticator': true,
    'passkey_count': 1,
    'required': false,
    'manage_url': '/konto/mfa/',
  };

  /// Hält die Antwort auf den Passwortwechsel zurück.
  Completer<void>? gate;

  /// Antwort statt des Regelfalls, etwa ein Fehler; `null` = Regelfall.
  http.Response? Function(http.Request request)? override;

  static http.Response json(Object body, [int status = 200]) => http.Response(
        jsonEncode(body),
        status,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );

  static http.Response error(
    int status,
    String message, [
    Map<String, List<String>> fields = const {},
  ]) =>
      json({
        'ok': false,
        'error': {'code': 'validation_error', 'message': message},
        'fields': fields,
      }, status);

  Map<String, Object?> get _avatar => {
        'exists': picture,
        'updated_at': picture ? 'v$pictureVersion' : null,
        'url': '/api/v1/me/profilbild/',
      };

  Future<http.Response> handle(http.Request request) async {
    requests.add(request);
    if (request.url.path.endsWith('/passwort/')) await gate?.future;
    if (offline) throw http.ClientException('weg');
    if (override?.call(request) case final response?) return response;
    switch ((request.method, request.url.path)) {
      case ('PATCH', '/api/v1/me/profil/'):
        final body = jsonDecode(request.body) as Map;
        firstName = body['first_name'] as String? ?? firstName;
        lastName = body['last_name'] as String? ?? lastName;
        email = body['email'] as String? ?? email;
        continue profile;
      profile:
      case ('GET', '/api/v1/me/profil/'):
        return json({
          'ok': true,
          'user': {
            'id': 7,
            'username': 'mara',
            'first_name': firstName,
            'last_name': lastName,
            'email': email,
          },
          'avatar': _avatar,
          'two_factor': twoFactor,
          'can_edit': canEdit,
          'can_change_password': canChangePassword,
        });
      case ('GET', '/api/v1/me/profilbild/'):
        return picture
            ? http.Response.bytes(_jpeg, 200, headers: {'content-type': 'image/jpeg'})
            : error(404, 'Kein Profilbild hinterlegt.');
      case ('POST', '/api/v1/me/profilbild/'):
        picture = true;
        pictureVersion++;
        return json({'ok': true, 'avatar': _avatar}, 201);
      case ('DELETE', '/api/v1/me/profilbild/'):
        picture = false;
        return json({'ok': true, 'avatar': _avatar});
      case ('POST', '/api/v1/me/passwort/'):
        return json({'ok': true, 'token_kept': tokenKept, 'revoked_tokens': 2});
      case ('GET', '/api/v1/me/'):
        return json({
          'user': {'id': 7, 'username': 'mara'},
          'membership': {
            'role': 'member',
            'role_label': 'Mitglied',
            'station': {'id': 1, 'name': 'Wache Nord', 'modules': {}},
          },
        });
    }
    return json({'results': <Object>[]});
  }

  Iterable<http.Request> sent(String method, String path) =>
      requests.where((r) => r.method == method && r.url.path == '/api/v1/me/$path/');
}

class _MemoryCache extends Fake implements ApiCache {
  final written = <String, Object?>{};

  @override
  Future<void> writeJson(String key, Map<String, dynamic> value) async =>
      written[key] = value;

  @override
  Future<Map<String, dynamic>?> readJson(String key) async => null;

  @override
  Future<void> remove(String key) async {}

  @override
  Future<void> clear() async {}

  @override
  Future<DateTime?> lastUpdatedAt() async => null;
}

class _FakeConnectivity extends Fake implements Connectivity {
  final changes = StreamController<List<ConnectivityResult>>();

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged => changes.stream;

  @override
  Future<List<ConnectivityResult>> checkConnectivity() async =>
      [ConnectivityResult.wifi];
}

void main() {
  late _Server server;
  late _MemoryCache cache;
  late int logouts;
  late List<Uri> opened;

  setUp(() {
    server = _Server();
    cache = _MemoryCache();
    logouts = 0;
    opened = [];
  });

  WachbuchApi newApi() => WachbuchApi(
        baseUrl: 'https://wache.example.org',
        token: 'wb_test',
        client: MockClient(server.handle),
        cache: cache,
        onUnauthorized: (_) => logouts++,
      );

  Future<AccountState> open(
    WidgetTester tester, {
    Size size = const Size(400, 2400),
    double textScale = 1,
    Locale locale = const Locale('de'),
    ConnectivityService? connectivity,
    Future<Uint8List?> Function(ImageSource source)? picker,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = AccountState(api: newApi());
    addTearDown(state.dispose);
    await tester.pumpWidget(localizedApp(
      locale: locale,
      theme: buildWachbuchTheme(Brightness.light),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: AccountScreen(
        state: state,
        connectivity: connectivity,
        onLogout: () async => logouts++,
        photoPicker: picker ?? (_) async => _jpeg,
        openPage: (uri) async {
          opened.add(uri);
          return true;
        },
      ),
    ));
    await tester.pumpAndSettle();
    return state;
  }

  Finder key(String name) => find.byKey(Key(name));

  bool enabled(WidgetTester tester, String name) =>
      tester.widget<ButtonStyleButton>(key(name)).enabled;

  Future<void> tap(WidgetTester tester, String name) async {
    await tester.ensureVisible(key(name));
    await tester.tap(key(name));
    await tester.pumpAndSettle();
  }

  Map<String, dynamic> body(http.Request request) =>
      jsonDecode(request.body) as Map<String, dynamic>;

  group('Angaben', () {
    testWidgets('Name geht ohne Passwort und sendet nur das geänderte Feld',
        (tester) async {
      await open(tester);
      expect(find.text('mara@example.org'), findsOneWidget);
      expect(enabled(tester, 'account-save'), isFalse);

      await tester.enterText(key('account-first_name'), ' Marie ');
      await tester.pump();
      expect(key('account-current_password'), findsNothing);
      await tap(tester, 'account-save');

      final request = server.sent('PATCH', 'profil').single;
      expect(body(request), {'first_name': 'Marie'});
      expect(request.headers['Accept-Language'], 'de');
      expect(find.text('Angaben gespeichert.'), findsOneWidget);
      expect(enabled(tester, 'account-save'), isFalse);
    });

    testWidgets('andere E-Mail verlangt das aktuelle Passwort', (tester) async {
      await open(tester);
      await tester.enterText(key('account-email'), 'neu@example.org');
      await tester.pump();
      await tap(tester, 'account-save');
      expect(server.sent('PATCH', 'profil'), isEmpty);
      expect(find.text('Bitte das aktuelle Passwort eingeben.'), findsOneWidget);

      server.override = (r) => r.method == 'PATCH'
          ? _Server.error(422, 'Bitte die Angaben prüfen.', {
              'current_password': ['Das aktuelle Passwort ist falsch.'],
            })
          : null;
      await tester.enterText(key('account-current_password'), 'falsch');
      await tap(tester, 'account-save');
      expect(find.text('Das aktuelle Passwort ist falsch.'), findsOneWidget);
      expect(find.text('neu@example.org'), findsOneWidget);
      expect(logouts, 0);

      server.override = null;
      await tester.enterText(key('account-current_password'), 'richtig');
      await tap(tester, 'account-save');
      expect(body(server.sent('PATCH', 'profil').last), {
        'email': 'neu@example.org',
        'current_password': 'richtig',
      });
      expect(key('account-current_password'), findsNothing);
    });

    testWidgets('Netzfehler behält die Eingabe', (tester) async {
      await open(tester);
      await tester.enterText(key('account-last_name'), 'Neu');
      await tester.pump();
      server.offline = true;
      await tap(tester, 'account-save');
      expect(
        find.text('Keine Verbindung zum Server. Bitte erneut versuchen.'),
        findsOneWidget,
      );
      expect(find.text('Neu'), findsOneWidget);
      expect(enabled(tester, 'account-save'), isTrue);
    });
  });

  group('Profilbild', () {
    testWidgets('aufnehmen, anzeigen und entfernen', (tester) async {
      ImageSource? used;
      final state = await open(tester, picker: (source) async {
        used = source;
        return _jpeg;
      });
      expect(find.text('MM'), findsOneWidget);
      expect(key('account-picture-remove'), findsNothing);

      await tap(tester, 'account-picture-camera');
      expect(used, ImageSource.camera);
      expect(body(server.sent('POST', 'profilbild').single), {
        'content_type': 'image/jpeg',
        'data_base64': base64Encode(_jpeg),
      });
      expect(state.pictureBytes, _jpeg);
      expect(find.text('Profilbild gespeichert.'), findsOneWidget);

      await tap(tester, 'account-picture-remove');
      expect(server.sent('DELETE', 'profilbild'), isEmpty);
      await tap(tester, 'account-picture-remove-confirm');
      expect(server.sent('DELETE', 'profilbild'), hasLength(1));
      expect(state.pictureBytes, isNull);
      expect(key('account-picture-remove'), findsNothing);
    });

    testWidgets('Abbruch sendet nichts, fehlendes Recht wird erklärt',
        (tester) async {
      var denied = false;
      await open(tester, picker: (_) async {
        if (denied) {
          throw const ChatMediaDeviceException(ChatMediaProblem.unavailable);
        }
        return null;
      });
      await tap(tester, 'account-picture-gallery');
      expect(find.text('Profilbild gespeichert.'), findsNothing);
      denied = true;
      await tap(tester, 'account-picture-gallery');
      expect(find.textContaining('Prüfe die Berechtigung'), findsOneWidget);
      expect(server.sent('POST', 'profilbild'), isEmpty);
    });

    testWidgets('Bild wird nur bei neuer Version geladen', (tester) async {
      server.picture = true;
      final state = await open(tester);
      expect(server.sent('GET', 'profilbild'), hasLength(1));
      await state.load();
      expect(server.sent('GET', 'profilbild'), hasLength(1));
      server.pictureVersion++;
      await state.load();
      expect(server.sent('GET', 'profilbild'), hasLength(2));
    });
  });

  test('Passwortwechsel löst die neue Push-Anmeldung aus, auch ohne klare Antwort',
      () async {
    for (final status in [200, 502]) {
      var sent = 0;
      final state = AccountState(
        api: WachbuchApi(
          baseUrl: 'https://wache.example.org',
          token: 'wb_test',
          client: MockClient((_) async => http.Response(
                '{"ok": ${status == 200}, "token_kept": true}',
                status,
              )),
        ),
        onPasswordSent: () => sent++,
      );
      try {
        await state.changePassword(current: 'alt', next: 'neu');
        expect(status, 200);
      } on ApiException {
        expect(status, 502);
      }
      expect(sent, 1);
      state.dispose();
    }
  });

  group('Passwort', () {
    Future<void> fill(WidgetTester tester, String next, [String? repeat]) async {
      await tester.enterText(key('password-current'), 'alt-geheim');
      await tester.enterText(key('password-new'), next);
      await tester.enterText(key('password-repeat'), repeat ?? next);
      await tap(tester, 'password-submit');
    }

    testWidgets('prüft vor dem Senden und zeigt Felder an und verbirgt sie',
        (tester) async {
      await open(tester);
      await tap(tester, 'account-password');
      await tap(tester, 'password-submit');
      expect(find.text('Bitte das aktuelle Passwort eingeben.'), findsOneWidget);
      await fill(tester, 'neu-geheim-1', 'neu-geheim-2');
      expect(find.textContaining('stimmen nicht überein'), findsOneWidget);
      expect(server.sent('POST', 'passwort'), isEmpty);

      bool obscured() => tester
          .widget<EditableText>(find.descendant(
            of: key('password-new'),
            matching: find.byType(EditableText),
          ))
          .obscureText;
      expect(obscured(), isTrue);
      await tester.tap(find.descendant(
        of: key('password-new'),
        matching: find.byTooltip('Anzeigen'),
      ));
      await tester.pump();
      expect(obscured(), isFalse);
    });

    testWidgets('App bleibt angemeldet, Felder sind danach leer', (tester) async {
      await open(tester);
      await tap(tester, 'account-password');
      await fill(tester, 'neu-geheim-1');
      expect(body(server.sent('POST', 'passwort').single), {
        'current_password': 'alt-geheim',
        'new_password': 'neu-geheim-1',
      });
      expect(find.textContaining('Passwort geändert.'), findsOneWidget);
      expect(key('password-submit'), findsNothing);
      expect(logouts, 0);

      await tap(tester, 'account-password');
      expect(find.text('alt-geheim'), findsNothing);
      expect(find.text('neu-geheim-1'), findsNothing);
      expect('${cache.written}', isNot(contains('geheim')));
      expect('${cache.written}', isNot(contains('mara@example.org')));
    });

    testWidgets('beendetes Token: erklärt und meldet dann ab', (tester) async {
      server.tokenKept = false;
      await open(tester);
      await tap(tester, 'account-password');
      await fill(tester, 'neu-geheim-1');
      expect(find.text('Bitte neu anmelden'), findsOneWidget);
      expect(logouts, 0);
      await tester.tap(find.text('Zur Anmeldung'));
      await tester.pumpAndSettle();
      expect(logouts, 1);
    });

    testWidgets('zeigt die Regeln des Servers am Feld', (tester) async {
      server.override = (r) => r.url.path.endsWith('/passwort/')
          ? _Server.error(422, 'Das Passwort wurde nicht geändert.', {
              'new_password': ['Zu kurz.', 'Zu häufig.'],
            })
          : null;
      await open(tester);
      await tap(tester, 'account-password');
      await fill(tester, '1234');
      expect(find.text('Zu kurz. Zu häufig.'), findsOneWidget);
      expect(logouts, 0);
    });

    testWidgets('Sperre und Netzfehler werden nie automatisch wiederholt',
        (tester) async {
      server.override = (r) => r.url.path.endsWith('/passwort/')
          ? _Server.error(429, 'Zu viele Versuche.')
          : null;
      await open(tester);
      await tap(tester, 'account-password');
      await fill(tester, 'neu-geheim-1');
      expect(find.text('Zu viele Versuche.'), findsOneWidget);
      server.offline = true;
      await tap(tester, 'password-submit');
      expect(find.textContaining('Es ist unklar'), findsOneWidget);
      expect(server.sent('POST', 'passwort'), hasLength(2));
    });

    testWidgets('Fehlerseite statt Antwort: Ergebnis gilt als unklar',
        (tester) async {
      for (final status in [200, 502, 504]) {
        server.override = (r) => r.url.path.endsWith('/passwort/')
            ? http.Response('<html>Proxy</html>', status)
            : null;
        await open(tester);
        await tap(tester, 'account-password');
        await fill(tester, 'neu-geheim-1');
        expect(find.textContaining('Es ist unklar'), findsOneWidget,
            reason: '$status');
        expect(logouts, 0);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('Seite vor der Antwort geschlossen: Fehlschlag wird gemeldet',
        (tester) async {
      final gate = Completer<void>();
      server
        ..gate = gate
        ..override = (r) => r.url.path.endsWith('/passwort/')
            ? _Server.error(422, 'Das Passwort wurde nicht geändert.', {
                'current_password': ['Das alte Passwort war falsch.'],
              })
            : null;
      await open(tester);
      await tap(tester, 'account-password');
      await tester.enterText(key('password-current'), 'falsch');
      await tester.enterText(key('password-new'), 'neu-geheim-1');
      await tester.enterText(key('password-repeat'), 'neu-geheim-1');
      await tester.tap(key('password-submit'));
      await tester.pump();
      await tester.tap(find.byType(BackButton));
      // Der Fortschrittskreis dreht endlos: nicht pumpAndSettle.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(key('password-submit'), findsNothing);
      gate.complete();
      await tester.pumpAndSettle();
      expect(find.textContaining('Das Passwort wurde nicht geändert.'),
          findsOneWidget);
    });
  });

  group('Zwei-Faktor', () {
    testWidgets('zeigt den Stand und öffnet die Webseite', (tester) async {
      await open(tester);
      expect(
        find.text('Eingeschaltet: Authenticator-App, 1 Passkey'),
        findsOneWidget,
      );
      await tap(tester, 'account-two-factor');
      expect(opened, [Uri.parse('https://wache.example.org/konto/mfa/')]);
    });

    testWidgets('lädt den Stand nach der Rückkehr neu, Eingaben bleiben',
        (tester) async {
      await open(tester);
      await tester.enterText(key('account-first_name'), 'Marie');
      server.twoFactor = {...server.twoFactor, 'enabled': false, 'required': true};
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pumpAndSettle();
      expect(find.text('Ausgeschaltet'), findsOneWidget);
      expect(find.textContaining('verlangt einen zweiten Faktor'), findsOneWidget);
      expect(find.text('Marie'), findsOneWidget);
    });

    testWidgets('im Browser geänderte Angaben gelten nicht als eigene Eingabe',
        (tester) async {
      final state = await open(tester);
      await tester.enterText(key('account-first_name'), 'Marie');
      server
        ..email = 'neu@example.org'
        ..lastName = 'Beispiel';
      await state.load();
      await tester.pumpAndSettle();
      expect(find.text('neu@example.org'), findsOneWidget);
      expect(key('account-current_password'), findsNothing);
      await tap(tester, 'account-save');
      expect(body(server.sent('PATCH', 'profil').single), {'first_name': 'Marie'});
      expect(server.email, 'neu@example.org');
    });

    testWidgets('ohne Zwei-Faktor auf dem Server kein Knopf', (tester) async {
      server.twoFactor = {'available': false};
      await open(tester);
      expect(find.text('Auf diesem Server nicht eingeschaltet.'), findsOneWidget);
      expect(key('account-two-factor'), findsNothing);
    });

    testWidgets('fremde Adresse vom Server wird nicht geöffnet', (tester) async {
      server.twoFactor = {
        ...server.twoFactor,
        'manage_url': 'https://boese.example/konto/',
      };
      await open(tester);
      await tap(tester, 'account-two-factor');
      expect(opened, isEmpty);
      expect(find.text('Die Seite konnte nicht geöffnet werden.'), findsOneWidget);
    });
  });

  group('Grenzen', () {
    testWidgets('älterer Server: klarer Hinweis und Weg in den Browser',
        (tester) async {
      server.override = (_) => http.Response('<h1>Not Found</h1>', 404);
      await open(tester);
      expect(find.textContaining('unterstützt das Ändern'), findsOneWidget);
      expect(key('account-save'), findsNothing);
      await tap(tester, 'account-open-web');
      expect(opened, [Uri.parse('https://wache.example.org/konto/')]);
      expect(logouts, 0);
    });

    testWidgets('Anmeldung ohne Schreibrecht: nur lesen', (tester) async {
      server
        ..canEdit = false
        ..picture = true;
      await open(tester);
      expect(find.textContaining('einmal ab und wieder an'), findsOneWidget);
      for (final name in [
        'account-save',
        'account-password',
        'account-picture-camera',
        'account-picture-gallery',
        'account-picture-remove',
      ]) {
        expect(key(name), findsNothing, reason: name);
      }
      expect(
        tester.widget<TextField>(key('account-first_name')).enabled,
        isFalse,
      );
    });

    testWidgets('ohne Verbindung geöffnet: Hinweis, dann erneut laden',
        (tester) async {
      server.offline = true;
      await open(tester);
      expect(find.textContaining('Ohne Verbindung'), findsOneWidget);
      server.offline = false;
      await tap(tester, 'account-retry');
      expect(find.text('mara@example.org'), findsOneWidget);
    });

    testWidgets('Verbindung bricht ab: Ändern gesperrt', (tester) async {
      final fake = _FakeConnectivity();
      final connectivity = ConnectivityService(connectivity: fake)..start();
      addTearDown(connectivity.dispose);
      await open(tester, connectivity: connectivity);
      await tester.enterText(key('account-first_name'), 'Marie');
      await tester.pump();
      expect(enabled(tester, 'account-save'), isTrue);
      fake.changes.add([ConnectivityResult.none]);
      await tester.pumpAndSettle();
      expect(find.textContaining('Ohne Verbindung'), findsOneWidget);
      for (final name in [
        'account-save',
        'account-password',
        'account-picture-camera',
        'account-two-factor',
      ]) {
        expect(enabled(tester, name), isFalse, reason: name);
      }
    });

    testWidgets('schmal mit großer Schrift, auf Englisch', (tester) async {
      server.picture = true;
      await open(
        tester,
        size: const Size(320, 568),
        textScale: 2,
        locale: const Locale('en'),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Personal details'), findsOneWidget);
      for (final name in [
        'account-picture-camera',
        'account-picture-gallery',
        'account-picture-remove',
        'account-save',
        'account-password',
        'account-two-factor',
      ]) {
        expect(tester.getSize(key(name)).height, greaterThanOrEqualTo(48),
            reason: name);
      }
      await tap(tester, 'account-password');
      expect(find.textContaining('At least 8 characters'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Bereich „Konto“', () {
    Future<void> openTab(WidgetTester tester, WachbuchApi api) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(localizedApp(
        home: HomeShell(
          api: api,
          onLogout: () async => logouts++,
          onChangeServer: () async {},
        ),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Konto'));
      await tester.pumpAndSettle();
    }

    testWidgets('zeigt das eigene Bild und öffnet „Mein Konto“', (tester) async {
      server.picture = true;
      await openTab(tester, newApi());
      final avatar = tester.widget<Container>(
        find.descendant(
          of: find.byType(OwnAvatar),
          matching: find.byType(Container),
        ),
      );
      final photo = avatar.foregroundDecoration! as BoxDecoration;
      expect((photo.image!.image as MemoryImage).bytes, _jpeg);
      await tap(tester, 'open-my-account');
      expect(key('account-save'), findsOneWidget);
    });

    testWidgets('Demo: gesperrt mit Hinweis', (tester) async {
      await openTab(
        tester,
        DemoWachbuchApi(profile: demoProfileFor(DemoService.rettungsdienst)),
      );
      expect(find.text('In der Demo nicht verfügbar.'), findsOneWidget);
      await tap(tester, 'open-my-account');
      expect(find.byType(AccountScreen), findsNothing);
    });
  });
}
