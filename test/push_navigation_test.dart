import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/api/server_trust.dart';
import 'package:wachbuch_mobile/auth/session_store.dart';
import 'package:wachbuch_mobile/main.dart';
import 'package:wachbuch_mobile/screens/chat_screen.dart';
import 'package:wachbuch_mobile/screens/groups_screen.dart';
import 'package:wachbuch_mobile/screens/home_shell.dart';
import 'package:wachbuch_mobile/screens/login_screen.dart';
import 'package:wachbuch_mobile/screens/notices_screen.dart';
import 'package:wachbuch_mobile/screens/pinnwand_screen.dart';
import 'package:wachbuch_mobile/screens/private_chats_screen.dart';
import 'package:wachbuch_mobile/services/crew_reminder_service.dart';
import 'package:wachbuch_mobile/services/mobile_push_service.dart';
import 'package:wachbuch_mobile/state/crypto_session.dart';
import 'package:wachbuch_mobile/state/open_conversation.dart';
import 'package:wachbuch_mobile/ui/chat_widgets.dart';

const _server = 'https://wache.example.org';

/// Antippen, Token und offene Unterhaltung wie die native Seite.
class _Push implements PushTokenProvider {
  _Push([this.initialUrl]);

  String? initialUrl;
  final taps = StreamController<String>.broadcast();
  final calls = <String>[];
  String? open;

  @override
  String? get platform => 'android';

  @override
  Future<String?> getToken() async {
    calls.add('getToken');
    return 'geraet-1';
  }

  @override
  Future<void> deleteToken() async => calls.add('deleteToken');

  @override
  Future<void> setOpenConversation(String? path) async => open = path;

  @override
  Future<String?> getInitialNotificationUrl() async => initialUrl;

  @override
  Stream<String> get onTokenRefresh => const Stream.empty();

  @override
  Stream<String> get onNotificationUrl => taps.stream;
}

class _Scheduler implements ReminderScheduler {
  bool allowed = true;
  bool grantOnRequest = false;
  int requests = 0;

  @override
  Future<void> requestPermission() async {
    requests++;
    if (grantOnRequest) allowed = true;
  }

  @override
  Future<bool> notificationsAllowed() async => allowed;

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

final _log = <String>[];

Future<http.Response> _handle(http.Request request) async {
  final path = request.url.path;
  _log.add('${request.method} $path');
  final body = switch (path) {
    '/api/v1/me/' => {
        'user': {'id': 1, 'username': 'kim'},
        'membership': {
          'role': 'member',
          'station': {'id': 1, 'name': 'Wache-A'},
        },
      },
    '/api/v1/chat/identity/' => {
        'configured': true,
        'wrapped_private_jwk': 'x',
        'kdf_salt': 'x',
        'kdf_iterations': 1,
      },
    '/api/v1/chat/private/' => {
        'results': [
          {'id': 7, 'other_id': 2, 'other_name': 'Alex'},
        ],
      },
    '/api/v1/chat/groups/' => {
        'results': [
          {'id': 3, 'name': 'Frühdienst', 'member_count': 4},
        ],
      },
    _ => {'results': <Object>[]},
  };
  return http.Response(
    jsonEncode({'ok': true, ...body}),
    200,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

Future<void> _pump(
  WidgetTester tester,
  _Push push, {
  String? token = 'tok',
  _Scheduler? scheduler,
}) async {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final store = SessionStore();
  await store.writeServerUrl(_server);
  if (token != null) await store.writeToken(token);
  await tester.pumpWidget(WachbuchApp(
    store: store,
    reminderSchedulerFactory: () => scheduler ?? _Scheduler(),
    pushTokenProviderFactory: () => push,
    apiFactory: (baseUrl, {token, onUnauthorized}) => WachbuchApi(
      baseUrl: baseUrl,
      token: token,
      client: MockClient(_handle),
      onUnauthorized: onUnauthorized,
    ),
  ));
  await tester.binding.setLocale('de', '');
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, _Push push, String url) async {
  push.taps.add(url);
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({
      'last_update_check': DateTime.now().toIso8601String(),
    });
    ServerTrust.resetForTest();
    CryptoSession.instance.lock();
    _log.clear();
  });

  group('Angetippte Meldung', () {
    testWidgets('öffnet den Einzelchat und fragt nach der Passphrase',
        (tester) async {
      final push = _Push();
      await _pump(tester, push);
      await _tap(tester, push, '/chat/privat/7/');

      final thread =
          tester.widget<PrivateThreadScreen>(find.byType(PrivateThreadScreen));
      expect((thread.conversationId, thread.otherId, thread.title), (7, 2, 'Alex'));
      expect(find.byType(ChatPassphrasePane), findsOneWidget);
    });

    testWidgets('öffnet die Gruppe auch beim Kaltstart', (tester) async {
      await _pump(tester, _Push('/chat/gruppe/3/'));
      final thread =
          tester.widget<GroupThreadScreen>(find.byType(GroupThreadScreen));
      expect((thread.groupId, thread.title), (3, 'Frühdienst'));
      expect(find.byType(ChatPassphrasePane), findsOneWidget);
    });

    testWidgets('öffnet Wachenchat und andere Seiten', (tester) async {
      final push = _Push();
      await _pump(tester, push);
      await _tap(tester, push, '/chat/');
      expect(find.byType(ChatScreen), findsOneWidget);
      await _tap(tester, push, '/pinnwand/');
      expect(find.byType(PinnwandScreen), findsOneWidget);
    });

    testWidgets('unbekannte Unterhaltung endet in der Übersicht der Chats',
        (tester) async {
      final push = _Push();
      await _pump(tester, push);
      await _tap(tester, push, '/chat/privat/99/');
      expect(find.byType(PrivateChatsScreen), findsOneWidget);
      expect(find.byType(PrivateThreadScreen), findsNothing);
    });

    testWidgets('fremde Adressen öffnen nur „Hinweise“', (tester) async {
      for (final url in [
        'https://evil.example/chat/privat/7/',
        '//evil.example/chat/',
        'wachbuch://connect?url=https://evil.example',
        '/chat/privat/7/../../api/v1/token/',
        '/admin/',
      ]) {
        final push = _Push();
        await _pump(tester, push);
        _log.clear();
        await _tap(tester, push, url);
        expect(find.byType(NoticesScreen), findsOneWidget, reason: url);
        expect(find.byType(PrivateThreadScreen), findsNothing, reason: url);
        expect(_log.where((e) => !e.endsWith('/benachrichtigungen/')), isEmpty,
            reason: url);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('verfällt ohne Anmeldung', (tester) async {
      final push = _Push('/chat/privat/7/');
      await _pump(tester, push, token: null);
      await _tap(tester, push, '/chat/privat/7/');
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(PrivateChatsScreen), findsNothing);
      expect(push.calls, isEmpty);
      expect(_log.where((e) => e.contains('/chat/')), isEmpty);
    });

    testWidgets('öffnet die schon offene Unterhaltung nicht noch einmal',
        (tester) async {
      final push = _Push();
      await _pump(tester, push);
      await _tap(tester, push, '/chat/privat/7/');
      await _tap(tester, push, '/chat/privat/7/');
      expect(
        find.byType(PrivateThreadScreen, skipOffstage: false),
        findsOneWidget,
      );
    });

    testWidgets('schließt keine offene Seite für die Übergaben', (tester) async {
      final push = _Push();
      await _pump(tester, push);
      await _tap(tester, push, '/chat/privat/7/');
      await _tap(tester, push, '/uebergaben/12/');
      expect(
        find.byType(PrivateThreadScreen, skipOffstage: false),
        findsOneWidget,
      );
      expect(find.byType(NoticesScreen), findsOneWidget);
    });
  });

  testWidgets('meldet die offene Unterhaltung nur, solange sie oben liegt',
      (tester) async {
    final push = _Push();
    await _pump(tester, push);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);

    await _tap(tester, push, '/chat/privat/7/');
    expect(push.open, '/chat/privat/7/');
    await _tap(tester, push, '/chat/gruppe/3/');
    expect(push.open, '/chat/gruppe/3/');
    navigator.pop();
    await tester.pumpAndSettle();
    expect(push.open, isNull, reason: 'Gruppenübersicht');
    navigator.pop();
    await tester.pumpAndSettle();
    expect(push.open, '/chat/privat/7/');
    navigator.popUntil((route) => route.isFirst);
    await tester.pumpAndSettle();
    expect(push.open, isNull);
    expect(OpenConversation.path.value, isNull);
  });

  testWidgets('nach einem Passwortwechsel meldet sich das Gerät neu an',
      (tester) async {
    await _pump(tester, _Push());
    int posts() =>
        _log.where((e) => e == 'POST /api/v1/push/geraete/').length;
    expect(posts(), 1);
    tester.widget<HomeShell>(find.byType(HomeShell)).onPasswordSent!();
    await tester.pumpAndSettle();
    expect(posts(), 2);
  });

  group('Erlaubnis und Schalter', () {
    testWidgets('ohne Erlaubnis entsteht kein Token', (tester) async {
      final push = _Push();
      await _pump(tester, push, scheduler: _Scheduler()..allowed = false);
      expect(push.calls, isEmpty);
      expect(_log.where((e) => e.contains('push/geraete')), isEmpty);
    });

    testWidgets('fragt nach der Anmeldung und registriert erst danach',
        (tester) async {
      final push = _Push();
      final scheduler = _Scheduler()
        ..allowed = false
        ..grantOnRequest = true;
      await _pump(tester, push, scheduler: scheduler);
      expect(scheduler.requests, 1);
      expect(push.calls, ['getToken']);
      expect(_log, contains('POST /api/v1/push/geraete/'));
    });

    testWidgets('Einschalten erklärt gesperrte Benachrichtigungen',
        (tester) async {
      SharedPreferences.setMockInitialValues({
        'last_update_check': DateTime.now().toIso8601String(),
        'staffeta_push_enabled': false,
      });
      final push = _Push();
      final scheduler = _Scheduler()..allowed = false;
      await _pump(tester, push, scheduler: scheduler);
      await tester.tap(find.text('Konto'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('account-push-toggle')));
      await tester.pumpAndSettle();

      expect(find.text('Benachrichtigungen sind gesperrt'), findsOneWidget);
      expect(scheduler.requests, 2);
      expect(push.calls, isEmpty);
    });

    testWidgets('Ausschalten und Abmelden löschen das Token', (tester) async {
      final push = _Push();
      await _pump(tester, push);
      await tester.tap(find.text('Konto'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('account-push-toggle')));
      await tester.pumpAndSettle();
      expect(push.calls, ['getToken', 'deleteToken']);
      expect(_log, contains('DELETE /api/v1/push/geraete/'));

      await tester.tap(find.byKey(const Key('account-push-toggle')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Abmelden'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Abmelden'));
      await tester.pumpAndSettle();
      expect(push.calls, ['getToken', 'deleteToken', 'getToken', 'deleteToken']);
      expect(find.byType(HomeShell), findsNothing);
    });
  });
}
