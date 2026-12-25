import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/screens/chat_screen.dart';
import 'package:wachbuch_mobile/state/chat_history_store.dart';
import 'package:wachbuch_mobile/state/crypto_session.dart';

import 'chat_plus_server.dart';
import 'test_localization.dart';

void main() {
  late ChatPlusServer server;
  late WachbuchApi api;

  setUp(() {
    ChatHistoryStore.root = Directory.systemTemp.createTempSync('seite-test');
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    server = ChatPlusServer();
  });
  tearDown(ChatHistoryStore.clearAll);

  Future<void> open(WidgetTester tester) async {
    api = server.api();
    await api.me();
    await tester.pumpWidget(localizedApp(
      home: ChatScreen(
        api: api,
        session: CryptoSession()..unlockWith(ownPrivateJwk),
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('Server 0.30: Stand alle 3 Sekunden, nach Fehlern alle 15',
      (tester) async {
    await open(tester);
    server.requests.clear();
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 3));
    expect(server.requests, ['GET chat/state/', 'GET chat/state/']);

    server.receive('Neu');
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Neu'), findsOneWidget);

    server.online = false;
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    server
      ..online = true
      ..requests.clear();
    await tester.pump(const Duration(seconds: 14));
    expect(server.requests, isEmpty);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 3));
    expect(server.count('GET chat/state/'), 2);
  });

  testWidgets('im Hintergrund kein Takt', (tester) async {
    await open(tester);
    server.requests.clear();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump(const Duration(seconds: 30));
    expect(server.requests, isEmpty);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(server.requests, ['GET chat/state/']);
  });

  testWidgets('Server 0.29: weiter der ganze Verlauf alle 15 Sekunden',
      (tester) async {
    server.chatPlus = false;
    await open(tester);
    server.requests.clear();
    await tester.pump(const Duration(seconds: 14));
    expect(server.requests, isEmpty);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(server.requests, ['GET chat/keys/', 'GET chat/']);
    expect(tester.widget<TextField>(find.byType(TextField)).maxLength, 500);
  });

  testWidgets('wartende Nachricht: Stand, dann senden oder verwerfen',
      (tester) async {
    await open(tester);
    expect(tester.widget<TextField>(find.byType(TextField)).maxLength, 2000);
    server.refuseSend = 403;
    await tester.enterText(find.byType(TextField), 'Übergabe um sieben');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
    expect(find.text('Übergabe um sieben'), findsOneWidget);
    expect(find.text('Abgelehnt.'), findsOneWidget);

    await tester.tap(find.text('Erneut senden'));
    await tester.pumpAndSettle();
    expect(find.text('Übergabe um sieben'), findsOneWidget);
    expect(find.text('Erneut senden'), findsNothing);
    expect(server.sent, hasLength(1));

    server.refuseSend = 403;
    await tester.enterText(find.byType(TextField), 'Doch nicht');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Verwerfen'));
    await tester.pumpAndSettle();
    expect(find.text('Doch nicht'), findsNothing);
    expect(server.sent, hasLength(1));
  });
}
