import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wachbuch_mobile/crypto/passphrase.dart';
import 'package:wachbuch_mobile/crypto/passphrase_words.dart';

void main() {
  // Dieselben Beispiele prüft das Web in core/test_chat_trust_web.py.
  const names = ['Mara', 'Muster', 'mara.muster@example.org'];
  const vectors = {
    'zu kurz 13 !!': PassphraseProblem.tooShort,
    '12345678901234': PassphraseProblem.common,
    'Passwort123456!': PassphraseProblem.common,
    'RettungswacheBerlin2024': PassphraseProblem.common,
    'abcabcabcabcabcabc': PassphraseProblem.common,
    'hundkatzehundkatze': PassphraseProblem.common,
    'correct horse battery staple': PassphraseProblem.common,
    'mara.muster@example.org': PassphraseProblem.containsName,
    'MaraMuster2024!!': PassphraseProblem.containsName,
    'k9#Fw2!qLz7\$Rt': null,
    'gelber Bagger fährt nachts': null,
  };

  test('lehnt kurze, bekannte und namensgleiche Passphrasen ab', () {
    for (final entry in vectors.entries) {
      expect(passphraseProblem(entry.key, names), entry.value, reason: entry.key);
    }
  });

  test('Vorschlag: sechs Wörter aus 2048, also 66 Bit', () {
    expect(passphraseWords.toSet().length, 2048);
    // Dieselbe Liste wie im Web.
    expect(
      sha256.convert(utf8.encode(passphraseWords.join(' '))).toString(),
      '2a8ff88ba44a6c2f3a93b7133357c09b4baf115dbdec37295662dfef846ae760',
    );
    final seen = <String>{};
    for (var i = 0; i < 50; i++) {
      final text = suggestPassphrase(names);
      expect(text.split(' '), hasLength(6));
      expect(text.split(' ').every(passphraseWords.contains), isTrue);
      expect(passphraseProblem(text, names), isNull);
      seen.add(text);
    }
    expect(seen, hasLength(50));
  });
}
