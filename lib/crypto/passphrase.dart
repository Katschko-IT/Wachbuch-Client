/// Regeln und Vorschlag für die Chat-Passphrase.
///
/// Der umschlossene private Schlüssel liegt auf dem Server. Wer ihn dort liest,
/// kann Passphrasen ohne Begrenzung durchprobieren; deshalb die strengen
/// Regeln. Das Web prüft gleich (core/static/core/passphrase.js).
library;

import 'dart:math';

import 'package:wachbuch_mobile/crypto/passphrase_words.dart';

const int passphraseMinLength = 14;

/// 6 von 2048 Wörtern: 66 Bit.
const int passphraseWordCount = 6;
const int _minRest = 10;
const int _minDistinct = 6;

const List<String> _common = [
  'passwort', 'password', 'passphrase', 'kennwort', 'geheim', 'secret',
  'hallo', 'willkommen', 'welcome', 'admin', 'test', 'login', 'master',
  'rettungswache', 'rettungsdienst', 'rettung', 'feuerwehr', 'notarzt',
  'sanitäter', 'sani', 'wache', 'staffeta', 'wachbuch', 'wachwerk', 'schicht',
  'chat', 'schlüssel', 'qwertzuiopü', 'qwertzuiop', 'qwertz', 'qwerty',
  'asdfghjklöä', 'asdfghjkl', 'asdfgh', 'asdf', 'yxcvbnm', 'yxcv', 'sommer',
  'winter', 'frühling', 'herbst', 'sonne', 'schatz', 'liebe', 'ichliebedich',
  'iloveyou', 'fussball', 'fußball', 'ficken', 'dragon', 'monkey', 'letmein',
  'berlin', 'hamburg', 'münchen', 'correcthorsebatterystaple',
  'korrektpferdbatterieheftklammer',
];

enum PassphraseProblem { tooShort, containsName, common }

/// `null`, wenn die Passphrase taugt. [names] sind Vor-, Nach- und Benutzername.
PassphraseProblem? passphraseProblem(
  String passphrase, [
  List<String> names = const [],
]) {
  if (passphrase.runes.length < passphraseMinLength) {
    return PassphraseProblem.tooShort;
  }
  final plain = passphrase.toLowerCase().replaceAll(RegExp(r'\s+'), '');
  final own = _nameParts(names).where(plain.contains).toList();
  final left = _rest(plain, [..._common, ...own]);
  final repeated = (plain + plain).indexOf(plain, 1) < plain.length;
  if (!repeated &&
      left.length >= _minRest &&
      left.toSet().length >= _minDistinct) {
    return null;
  }
  return own.isEmpty ? PassphraseProblem.common : PassphraseProblem.containsName;
}

Iterable<String> _nameParts(List<String> names) => names.expand((name) {
      final lower = name.toLowerCase();
      return [
        lower.replaceAll(RegExp(r'\s+'), ''),
        ...lower.split(RegExp(r'[\s@._+-]+')),
      ];
    }).where((part) => part.runes.length >= 3);

/// Was übrig bleibt, wenn alles leicht Erratbare weg ist.
List<int> _rest(String text, List<String> tokens) {
  var left = text;
  final longestFirst = [...tokens]
    ..sort((a, b) => b.length.compareTo(a.length));
  for (final token in longestFirst) {
    left = left.replaceAll(token, '');
  }
  final chars = left.replaceAll(RegExp(r'(19|20)[0-9][0-9]'), '').runes.toList();
  return [
    for (var i = 0; i < chars.length; i++)
      // Wiederholung (aaa) oder Folge (abc, 321) zählt nicht.
      if (i == 0 || (chars[i] - chars[i - 1]).abs() > 1) chars[i],
  ];
}

/// Zufällige Wörter aus der festen Liste, passend zu [passphraseProblem].
String suggestPassphrase([List<String> names = const []]) {
  final random = Random.secure();
  while (true) {
    final text = [
      for (var i = 0; i < passphraseWordCount; i++)
        passphraseWords[random.nextInt(passphraseWords.length)],
    ].join(' ');
    if (passphraseProblem(text, names) == null) return text;
  }
}
