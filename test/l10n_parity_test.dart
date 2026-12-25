import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Texte, die auf Deutsch und Englisch bewusst gleich lauten.
const _sameInBothLanguages = {
  'appName',
  'stationFallback',
  'filterStatus',
  'detailsVersion',
  'accountServer',
  'qrCameraOk',
  'handoverPriorityNormal',
  'handoverCategoryMaterial',
  'chatPassphrase',
  'pinboardFieldBody',
  'pinboardCategoryInfo',
  'updateVersionEntry',
  'handoverStatusTitle',
  'handoverStatusChanged',
  'kaffeekasseIban',
  'attachmentFileInfo',
  'defectAutoTitle',
  'defectCategoryMaterial',
  'sopRevision',
};

Map<String, String> _texts(String path) {
  final decoded = jsonDecode(File(path).readAsStringSync()) as Map;
  return {
    for (final entry in decoded.entries)
      if (!entry.key.toString().startsWith('@'))
        entry.key.toString(): entry.value.toString(),
  };
}

void main() {
  final de = _texts('lib/l10n/app_de.arb');
  final en = _texts('lib/l10n/app_en.arb');

  test('beide Sprachen enthalten dieselben Schlüssel', () {
    expect(en.keys.toSet(), de.keys.toSet());
  });

  test('keine unübersetzten Texte (gleich in de und en)', () {
    final same = [
      for (final key in de.keys)
        if (de[key] == en[key] && !_sameInBothLanguages.contains(key)) key,
    ];
    expect(same, isEmpty);
  });
}
