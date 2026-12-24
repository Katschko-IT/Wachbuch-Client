import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wachbuch_mobile/theme/app_theme.dart';
import 'package:wachbuch_mobile/theme/design_tokens.dart';
import 'package:wachbuch_mobile/theme/high_contrast_theme.dart';
import 'package:wachbuch_mobile/ui/info_stamp.dart';
import 'package:wachbuch_mobile/ui/pills.dart';
import 'package:wachbuch_mobile/ui/priority_badge.dart';
import 'package:wachbuch_mobile/ui/status_chip.dart';

const _long = 'Übergabe an die Nachtschicht lesen und als gelesen quittieren';

final _themes = <String, ThemeData Function()>{
  'hell': () => buildWachbuchTheme(Brightness.light),
  'dunkel': () => buildWachbuchTheme(Brightness.dark),
  'Kontrast hell': HighContrastTheme.light,
  'Kontrast dunkel': HighContrastTheme.dark,
};

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  ThemeData? theme,
  double textScale = 1,
  Widget? fab,
}) async {
  tester.view.physicalSize = const Size(320, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: theme ?? buildWachbuchTheme(Brightness.light),
      builder: (context, app) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: app!,
      ),
      home: Scaffold(
        floatingActionButton: fab,
        body: ListView(padding: const EdgeInsets.all(16), children: [child]),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Form der eigenen Fläche eines Knopfs.
ShapeBorder? _shapeOf(WidgetTester tester, Finder button) => tester
    .widget<Material>(
      find.descendant(of: button, matching: find.byType(Material)).first,
    )
    .shape;

Matcher get _isRound => isA<RoundedRectangleBorder>().having(
  (s) => s.borderRadius,
  'borderRadius',
  BorderRadius.circular(WachbuchTokens.radiusButton),
);

Widget _buttons(String label) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    FilledButton(key: const Key('main'), onPressed: () {}, child: Text(label)),
    FilledButton.icon(
      key: const Key('main-icon'),
      onPressed: () {},
      icon: const Icon(Icons.add),
      label: Text(label),
    ),
    ElevatedButton(key: const Key('up'), onPressed: () {}, child: Text(label)),
    OutlinedButton(key: const Key('out'), onPressed: () {}, child: Text(label)),
    TextButton(key: const Key('text'), onPressed: () {}, child: Text(label)),
    IconButton(
      key: const Key('icon'),
      onPressed: () {},
      icon: const Icon(Icons.add),
    ),
    ChoicePills<String>(
      values: [label, 'OK'],
      selected: label,
      label: (value) => value,
      itemKey: (value) => Key('pill-$value'),
      onSelected: (_) {},
    ),
    FilterChip(
      key: const Key('filter'),
      label: PillLabel(label, selected: true),
      selected: true,
      onSelected: (_) {},
    ),
  ],
);

const _keys = [
  'main', 'main-icon', 'up', 'out', 'text', 'icon', 'pill-OK', 'filter', //
];

void main() {
  for (final entry in _themes.entries) {
    group(entry.key, () {
      testWidgets('alles Auslösende ist rund und groß genug', (tester) async {
        await _pump(tester, _buttons('Ja'), theme: entry.value());
        for (final key in _keys) {
          final finder = find.byKey(Key(key));
          expect(_shapeOf(tester, finder), _isRound, reason: key);
          // Sichtbare Fläche, nicht nur der unsichtbare Tippbereich.
          final size = tester.getSize(
            find.descendant(of: finder, matching: find.byType(Material)).first,
          );
          final main = {'main', 'main-icon', 'up'}.contains(key);
          expect(size.height, greaterThanOrEqualTo(main ? 56 : 48), reason: key);
          expect(size.width, greaterThanOrEqualTo(48), reason: key);
        }
        expect(
          tester.getSize(find.byKey(const Key('icon'))),
          const Size.square(48),
        );
      });

      test('Inhalt und Zustand sind eckig', () {
        final theme = entry.value();
        for (final shape in <ShapeBorder?>[
          theme.cardTheme.shape,
          theme.dialogTheme.shape,
          theme.bottomSheetTheme.shape,
          theme.snackBarTheme.shape,
          theme.listTileTheme.shape,
          theme.checkboxTheme.shape,
          theme.navigationBarTheme.indicatorShape,
          theme.navigationRailTheme.indicatorShape,
          theme.popupMenuTheme.shape,
          theme.datePickerTheme.shape,
          theme.timePickerTheme.shape,
          theme.searchBarTheme.shape?.resolve({}),
        ]) {
          expect(
            (shape! as RoundedRectangleBorder).borderRadius,
            BorderRadius.zero,
          );
        }
        final input =
            theme.inputDecorationTheme.enabledBorder! as OutlineInputBorder;
        expect(input.borderRadius, BorderRadius.zero);
      });

      test('Knöpfe sind auch ohne Fläche am Rand erkennbar', () {
        final theme = entry.value();
        final c = theme.extension<WachbuchColors>()!;
        for (final style in [
          theme.outlinedButtonTheme.style,
          theme.textButtonTheme.style,
          theme.iconButtonTheme.style,
        ]) {
          expect(style!.side!.resolve({})!.width, greaterThanOrEqualTo(1));
          final focus = style.side!.resolve({WidgetState.focused})!;
          expect(focus.color, c.focus);
          expect(focus.width, 3);
        }
        expect(
          theme.filledButtonTheme.style!.backgroundColor!.resolve({}),
          c.brand,
        );
      });
    });
  }

  for (final scale in [1.0, 2.0]) {
    testWidgets('320 px, Schrift ${scale * 100} %: lange Texte brechen um', (
      tester,
    ) async {
      await _pump(
        tester,
        _buttons(_long),
        textScale: scale,
        fab: FloatingActionButton.extended(
          onPressed: () {},
          icon: const Icon(Icons.add),
          label: const FabLabel(_long),
        ),
      );
      expect(tester.takeException(), isNull);
      final texts = find.text(_long);
      expect(texts, findsNWidgets(8));
      for (var i = 0; i < 8; i++) {
        final text = tester.renderObject<RenderBox>(texts.at(i));
        final button = find
            .ancestor(of: texts.at(i), matching: find.byType(Material))
            .first;
        final inner = tester.getRect(texts.at(i));
        final outer = tester.getRect(button);
        // Mehrzeilig, ganz im Knopf und mit Abstand zur Rundung.
        expect(text.size.height, greaterThan(16 * scale * 2), reason: '$i');
        expect(outer.left, greaterThanOrEqualTo(0));
        expect(outer.right, lessThanOrEqualTo(320));
        expect(inner.left - outer.left, greaterThanOrEqualTo(12));
        expect(outer.right - inner.right, greaterThanOrEqualTo(12));
        expect(inner.top - outer.top, greaterThanOrEqualTo(8));
        expect(outer.bottom - inner.bottom, greaterThanOrEqualTo(8));
      }
    });
  }

  testWidgets('gewählte Antwort zeigt auch zwei Zeilen ganz', (tester) async {
    for (final text in ['Bar in die Kasse', 'Eingeschränkt bereit', _long]) {
      await _pump(
        tester,
        ChoicePills<String>(
          values: [text],
          selected: text,
          label: (value) => value,
          onSelected: (_) {},
        ),
        textScale: 2,
      );
      final chip = tester.getRect(
        find.descendant(
          of: find.byType(ChoiceChip),
          matching: find.byType(Material),
        ).first,
      );
      final label = tester.getRect(find.text(text));
      expect(label.top - chip.top, greaterThanOrEqualTo(8), reason: text);
      expect(chip.bottom - label.bottom, greaterThanOrEqualTo(8), reason: text);
    }
  });

  testWidgets('Antworten stehen mindestens 8 dp auseinander', (tester) async {
    await _pump(
      tester,
      ChoicePills<String>(
        values: const ['Ja', 'Nein', 'Entfällt', 'Nicht geprüft'],
        selected: null,
        label: (value) => value,
        onSelected: (_) {},
      ),
    );
    final rects = [
      for (final e in find.byType(ChoiceChip).evaluate())
        tester.getRect(find.byWidget(e.widget)),
    ];
    for (var i = 0; i < rects.length; i++) {
      for (var j = i + 1; j < rects.length; j++) {
        expect(rects[i].inflate(3.9).overlaps(rects[j].inflate(3.9)), isFalse);
      }
    }
  });

  testWidgets('Stempel sind eckig und nicht antippbar', (tester) async {
    await _pump(
      tester,
      const Column(
        children: [
          StatusChip(status: 'open', label: 'Offen'),
          PriorityBadge(priority: 'urgent', label: 'Dringend'),
          InfoStamp(label: _long, icon: Icons.schedule),
        ],
      ),
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    for (final type in [StatusChip, PriorityBadge, InfoStamp]) {
      final stamp = find.byType(type);
      expect(
        find.descendant(of: stamp, matching: find.byType(InkResponse)),
        findsNothing,
      );
      expect(
        find.descendant(of: stamp, matching: find.byType(GestureDetector)),
        findsNothing,
      );
      final boxes = tester.widgetList<Container>(
        find.descendant(of: stamp, matching: find.byType(Container)),
      );
      for (final box in boxes) {
        final decoration = box.decoration;
        if (decoration is! BoxDecoration) continue;
        expect(decoration.shape, BoxShape.rectangle);
        expect(
          decoration.borderRadius ?? BorderRadius.zero,
          BorderRadius.zero,
        );
      }
    }
  });

  test('keine eigenen Rundungen und keine bloßen Chips im Code', () {
    final own = RegExp(
      r'(?<![\w.])Chip\(|SegmentedButton|CircleAvatar|StadiumBorder|'
      r'CircleBorder|BoxShape\.circle|ClipOval|ClipRRect|'
      r'Radius\.circular\((?!\s*WachbuchTokens\.radius)',
    );
    for (final file
        in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart') ||
          file.path.startsWith('lib/theme/')) {
        continue;
      }
      final code = file
          .readAsLinesSync()
          .where((line) => !line.trimLeft().startsWith('//'))
          .join('\n');
      expect(own.stringMatch(code), isNull, reason: file.path);
      // Jeder antippbare Chip trägt ein PillLabel (Seitenrand, Umbruch).
      final chips = RegExp(r'(?:Choice|Filter)Chip\(').allMatches(code).length;
      final labels = RegExp(r'label: PillLabel\(').allMatches(code).length;
      expect(labels, chips, reason: file.path);
    }
  });
}
