import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/models/chat.dart';
import 'package:wachbuch_mobile/models/checkliste.dart';
import 'package:wachbuch_mobile/models/defect.dart';
import 'package:wachbuch_mobile/models/kaffeekasse.dart';
import 'package:wachbuch_mobile/models/kalender_entry.dart';
import 'package:wachbuch_mobile/models/inventory_item.dart';
import 'package:wachbuch_mobile/models/station_asset.dart';
import 'package:wachbuch_mobile/screens/home_shell.dart';

import 'test_localization.dart';

class _ModulesApi extends WachbuchApi {
  _ModulesApi({this.chat = false}) : super(baseUrl: 'https://wache.example.org', token: 'wb_test');

  final bool chat;

  @override
  Future<PrivateHome> privateConversations() async =>
      const PrivateHome(conversations: [], colleagues: []);

  @override
  Future<Map<String, dynamic>> me() async => {
        'user': {'username': 'michael'},
        'membership': {
          'role_label': 'Schichtleitung',
          'station': {
            'name': 'Rettungswache Test',
            'modules': {
              'calendar': true,
              'coffee': true,
              'checklists': true,
              'defects': true,
              'assets': true,
              'chat': chat,
            },
          },
        },
      };

  @override
  Future<List<Map<String, dynamic>>> handovers() async => [];

  @override
  Future<List<KalenderEntry>> kalender() async => [
        KalenderEntry(id: 1, title: 'RTW-Dienst'),
      ];

  @override
  Future<Kaffeekasse> kaffeekasse() async =>
      Kaffeekasse(balance: '10,00 €', currency: 'EUR');

  @override
  Future<List<Checklist>> checklisten() async => [
        Checklist(id: 1, title: 'Tagescheckliste'),
      ];

  @override
  Future<DefectPage> defectsPage({bool includeDone = false, int limit = 100}) async =>
      const DefectPage(
        items: [
          Defect(id: 1, title: 'Defi-Akku', status: 'open', priority: 'urgent'),
        ],
        count: 1,
      );

  @override
  Future<List<StationAsset>> assets() async => const [
        StationAsset(id: 'rtw-1', label: 'RTW 1', kind: 'vehicle'),
      ];

  @override
  Future<List<InventoryItem>> inventory() async => const [
        InventoryItem(id: 'funk-a', label: 'Funkgerät A'),
      ];
}

void _usePhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Pops the topmost route via the navigator state, since phone-scaled AppBar
/// back buttons might not be hittable through `pageBack()` in widget tests.
Future<void> _popTopRoute(WidgetTester tester) async {
  final NavigatorState navigator = tester.state<NavigatorState>(
    find.byType(Navigator).last,
  );
  navigator.pop();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('module tiles navigate to their screens', (tester) async {
    _usePhone(tester);
    await tester.pumpWidget(
      localizedApp(
        home: HomeShell(
          api: _ModulesApi(),
          onLogout: () async {},
          onChangeServer: () async {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Fahrzeug- & Gerätestatus'), findsOneWidget);
    expect(find.text('RTW 1'), findsOneWidget);

    Future<void> openTile(Key key) async {
      await tester.scrollUntilVisible(
        find.byKey(key),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(key), findsOneWidget);
      await tester.tap(find.byKey(key));
      await tester.pumpAndSettle();
    }

    await openTile(const Key('module-tile-calendar'));
    expect(find.text('Kalender'), findsWidgets);
    expect(find.text('RTW-Dienst'), findsOneWidget);
    await _popTopRoute(tester);

    await openTile(const Key('module-tile-coffee'));
    expect(find.text('Kaffeekasse'), findsWidgets);
    await _popTopRoute(tester);

    await openTile(const Key('module-tile-checklists'));
    expect(find.text('Tagescheckliste'), findsOneWidget);
    await _popTopRoute(tester);

    await openTile(const Key('module-tile-defects'));
    expect(find.text('Defi-Akku'), findsOneWidget);
    await _popTopRoute(tester);

    await openTile(const Key('module-tile-assets'));
    expect(find.text('Schlüssel & Pools'), findsOneWidget);
    expect(find.text('Funkgerät A'), findsOneWidget);
  });

  for (final chat in [true, false]) {
    testWidgets('Einzelchats folgen dem Chat-Modul ($chat)', (tester) async {
      _usePhone(tester);
      await tester.pumpWidget(
        localizedApp(
          home: HomeShell(
            api: _ModulesApi(chat: chat),
            onLogout: () async {},
            onChangeServer: () async {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      const tiles = ['chat', 'private', 'groups'];
      for (final tile in tiles) {
        expect(
          find.byKey(Key('module-tile-$tile'), skipOffstage: false),
          chat ? findsOneWidget : findsNothing,
        );
      }
      if (!chat) return;
      final tile = find.byKey(const Key('module-tile-private'), skipOffstage: false);
      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
      await tester.tap(tile);
      await tester.pumpAndSettle();
      expect(find.text('Noch keine Einzelchats.'), findsOneWidget);
    });
  }
}
