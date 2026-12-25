import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wachbuch_mobile/l10n/generated/app_localizations.dart';
import 'package:wachbuch_mobile/services/app_update_service.dart';
import 'package:wachbuch_mobile/ui/app_update_card.dart';

Map<String, Object?> _manifest([Map<String, Object?> changes = const {}]) => {
      'versionCode': 16,
      'versionName': '1.4.0',
      'url': 'https://app.katschko.de/staffeta/#download',
      'apk':
          'https://app.katschko.de/download/staffeta/Staffeta_1.4.0-release.apk',
      'sha256': 'a' * 64,
      'cert_sha256': 'b' * 64,
      'notes': 'Neue Funktionen.',
      ...changes,
    };

const _channel = MethodChannel(AppUpdateService.channelName);

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = binding.defaultBinaryMessenger;
  late List<MethodCall> calls;
  late List<http.BaseRequest> requests;
  late bool canInstall;
  late DateTime now;

  AppUpdateService service({
    Object? manifest,
    int status = 200,
    int installed = 15,
    bool enabled = true,
  }) =>
      AppUpdateService(
        enabled: enabled,
        clock: () => now,
        installedVersionCode: () async => installed,
        clientFactory: () => MockClient((request) async {
          requests.add(request);
          return http.Response(jsonEncode(manifest ?? _manifest()), status);
        }),
      );

  Future<void> native(Map<String, Object?> state) =>
      messenger.handlePlatformMessage(
        _channel.name,
        _channel.codec.encodeMethodCall(MethodCall('onState', state)),
        (_) {},
      );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    calls = [];
    requests = [];
    canInstall = true;
    now = DateTime(2026, 12, 24, 9);
    messenger.setMockMethodCallHandler(_channel, (call) async {
      calls.add(call);
      return call.method == 'canInstall' ? canInstall : null;
    });
  });

  group('version.json', () {
    test('gültige Datei', () {
      final release = AppRelease.parse(jsonEncode(_manifest()));
      expect(release.versionCode, 16);
      expect(release.notes, 'Neue Funktionen.');
    });

    final invalid = <String, Map<String, Object?>>{
      'fremder Host': {'apk': 'https://evil.example/download/staffeta/a.apk'},
      'HTTP': {'apk': 'http://app.katschko.de/download/staffeta/a.apk'},
      'anderer Port': {'apk': 'https://app.katschko.de:8443/download/staffeta/a.apk'},
      'Zugangsdaten': {'apk': 'https://a@app.katschko.de/download/staffeta/a.apk'},
      'APK einer anderen App': {'apk': 'https://app.katschko.de/download/lektor/a.apk'},
      'Pfad verlässt den Ordner': {
        'apk': 'https://app.katschko.de/download/staffeta/../lektor/a.apk',
      },
      'fremde Seite': {'url': 'https://evil.example/'},
      'kurze Prüfsumme': {'sha256': 'abc'},
      'Zertifikat fehlt': {'cert_sha256': null},
      'Versionscode als Text': {'versionCode': '16'},
      'Versionsname mit Text': {'versionName': '1.4.0 <b>'},
    };
    invalid.forEach((name, changes) {
      test('abgelehnt: $name', () {
        expect(
          () => AppRelease.parse(jsonEncode(_manifest(changes))),
          throwsFormatException,
        );
      });
    });
  });

  test('ohne Selbst-Update keine Anfrage', () async {
    final s = service(enabled: false);
    expect(await s.checkOnStart(), isNull);
    await s.check();
    expect(requests, isEmpty);
  });

  test('Anfrage nennt weder Version noch Kennung', () async {
    final s = service();
    await s.check();
    expect(requests.single.url, AppUpdateService.manifestUri);
    expect(requests.single.url.hasQuery, isFalse);
    expect(requests.single.followRedirects, isFalse);
    expect(requests.single.headers['User-Agent'], 'Staffeta (Android)');
    expect(s.available?.versionName, '1.4.0');
  });

  test('gleiche oder ältere Version wird nicht angeboten', () async {
    for (final installed in [16, 17]) {
      final s = service(installed: installed);
      await s.check();
      expect(s.available, isNull);
      expect(s.checked, isTrue);
      s.dispose();
    }
  });

  test('Fehler der Prüfung bleiben sichtbar', () async {
    final s = service(status: 404);
    await s.check();
    expect(s.phase, AppUpdatePhase.checkFailed);
    expect(s.checked, isFalse);
  });

  test('Start: höchstens einmal in 24 Stunden, abschaltbar', () async {
    final s = service();
    expect(await s.checkOnStart(), isNotNull);
    now = now.add(const Duration(hours: 23));
    expect(await s.checkOnStart(), isNull);
    expect(requests, hasLength(1));
    now = now.add(const Duration(hours: 1));
    expect(await s.checkOnStart(), isNotNull);
    await s.setAutoCheck(false);
    now = now.add(const Duration(days: 9));
    expect(await s.checkOnStart(), isNull);
    expect(requests, hasLength(2));
  });

  test('Start: zurückgestellte Uhr sperrt die Prüfung nicht', () async {
    final s = service();
    await s.checkOnStart();
    now = now.subtract(const Duration(days: 300));
    expect(await s.checkOnStart(), isNotNull);
  });

  test('„Später“ gilt nur für diese Version', () async {
    final s = service();
    await s.dismiss((await s.checkOnStart())!);
    now = now.add(const Duration(days: 2));
    expect(await s.checkOnStart(), isNull);
    expect(s.available, isNotNull, reason: 'unter Konto weiter sichtbar');
    final newer = service(manifest: _manifest({'versionCode': 17}));
    now = now.add(const Duration(days: 2));
    expect(await newer.checkOnStart(), isNotNull);
  });

  test('ohne Android-Erlaubnis startet kein Download', () async {
    canInstall = false;
    final s = service();
    await s.check();
    await s.install();
    expect(s.phase, AppUpdatePhase.permissionNeeded);
    expect(calls.map((c) => c.method), ['canInstall']);
    await s.openInstallSettings();
    expect(s.phase, AppUpdatePhase.idle);
  });

  test('Download, Prüfung, Fehler und Abbruch', () async {
    final s = service();
    await s.check();
    await s.install();
    expect(calls.last.method, 'install');
    expect(calls.last.arguments, {
      'apk': _manifest()['apk'],
      'sha256': 'a' * 64,
      'certSha256': 'b' * 64,
    });
    await native({'state': 'downloading', 'received': 50, 'total': 200});
    expect(s.progress, 0.25);
    await native({'state': 'downloading', 'received': 50, 'total': -1});
    expect(s.progress, isNull);
    await native({'state': 'verifying'});
    expect(s.phase, AppUpdatePhase.verifying);
    await native({'state': 'error', 'code': 'signature'});
    expect(s.error, AppUpdateError.verification);

    await s.install();
    await s.cancel();
    expect(calls.last.method, 'cancel');
    await native({'state': 'installing'});
    expect(s.phase, AppUpdatePhase.idle, reason: 'späte Meldung zählt nicht');
  });

  testWidgets('Pflicht-Hinweis des Wachen-Servers führt zum eigenen Update',
      (tester) async {
    final update = service();
    addTearDown(update.dispose);
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('de'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: AppUpdateRequiredDialog(service: update),
    ));
    bool canPop() => tester
        .widget<PopScope>(find.descendant(
          of: find.byType(AppUpdateRequiredDialog),
          matching: find.byType(PopScope),
        ))
        .canPop;

    // Ohne bekanntes Update keine Sackgasse und keine ungefragte Anfrage.
    expect(canPop(), isTrue);
    expect(find.byKey(const Key('app-update-required-close')), findsOneWidget);
    expect(requests, isEmpty);

    await tester.tap(find.byKey(const Key('app-update-required-check')));
    await tester.pumpAndSettle();
    expect(requests.single.url.host, 'app.katschko.de');
    expect(find.byKey(const Key('app-update-install')), findsOneWidget);
    expect(find.byKey(const Key('app-update-required-close')), findsNothing);
    expect(canPop(), isFalse);
  });

  testWidgets('Karte und Dialog zeigen Angebot, Fehler und „Später“',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final s = service();
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('de'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) => Scaffold(
          body: SingleChildScrollView(
            child: Column(children: [
              AppUpdateCard(service: s, installedVersion: '1.3.0'),
              TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) =>
                      AppUpdateDialog(service: s, release: s.available!),
                ),
                child: const Text('dialog'),
              ),
            ]),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Installiert: 1.3.0'), findsOneWidget);
    await tester.tap(find.byKey(const Key('app-update-check')));
    await tester.pumpAndSettle();
    expect(find.text('Version 1.4.0 ist verfügbar.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('app-update-install')));
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const Key('app-update-cancel')), findsOneWidget);
    await native({'state': 'error', 'code': 'checksum'});
    await tester.pumpAndSettle();
    expect(find.textContaining('Sicherheitsprüfung nicht bestanden'), findsOneWidget);
    expect(find.byKey(const Key('app-update-browser')), findsOneWidget);

    // Ohne Browser nennt die App die Adresse zum Abtippen.
    const launcher = MethodChannel('plugins.flutter.io/url_launcher');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(launcher, (_) async => false);
    addTearDown(() => messenger.setMockMethodCallHandler(launcher, null));
    await tester.tap(find.byKey(const Key('app-update-browser')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('https://app.katschko.de/staffeta/'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));

    await tester.tap(find.text('dialog'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('app-update-later')));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('app_update_dismissed_code'), 16);
    expect(tester.takeException(), isNull);
  });
}
