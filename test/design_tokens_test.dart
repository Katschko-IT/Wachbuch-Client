import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wachbuch_mobile/theme/design_tokens.dart';

/// WCAG-2.x-Kontrast, hier im Test berechnet (relative Leuchtdichte).
double contrast(Color a, Color b) {
  double channel(double c) =>
      c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  double lum(Color c) =>
      0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
  final la = lum(a);
  final lb = lum(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  test('Kontrastformel stimmt an Referenzwerten', () {
    expect(contrast(Colors.black, Colors.white), closeTo(21, 0.01));
    expect(contrast(Colors.white, Colors.white), closeTo(1, 0.001));
  });

  group('Tokens', () {
    test('Hell- und Dunkelwerte entsprechen dem Web', () {
      const l = WachbuchColors.light;
      const d = WachbuchColors.dark;
      expect(l.bg, const Color(0xFFE9EEE8));
      expect(d.bg, const Color(0xFF0D151B));
      expect(l.brand, const Color(0xFF14212B));
      expect(d.brand, const Color(0xFFE9EEE8));
      expect(l.brandDeep, const Color(0xFF0A1218));
      expect(d.brandDeep, const Color(0xFFFFFFFF));
      expect(l.lineStrong, const Color(0xFF66766F));
      expect(d.lineStrong, const Color(0xFF7C8E95));
      expect(l.info, const Color(0xFF0B5563));
      expect(d.info, const Color(0xFF7CC6CE));
      expect(l.stripeWhite, const Color(0xFFFFFFFF));
      expect(d.stripeWhite, const Color(0xFFD9D2C2));
      expect(l.focus, const Color(0xFF1846D6));
    });

    for (final entry in {
      'hell': WachbuchColors.light,
      'dunkel': WachbuchColors.dark,
      'Hochkontrast hell': WachbuchColors.highContrastLight,
      'Hochkontrast dunkel': WachbuchColors.highContrastDark,
    }.entries) {
      final c = entry.value;
      test('${entry.key}: text/surface ≥ 4,5:1', () {
        expect(contrast(c.text, c.surface), greaterThanOrEqualTo(4.5));
        expect(contrast(c.text, c.bg), greaterThanOrEqualTo(4.5));
        expect(contrast(c.muted, c.surface), greaterThanOrEqualTo(4.5));
      });

      test('${entry.key}: line-strong/surface ≥ 3:1', () {
        for (final ground in [c.surface, c.bg, c.surfaceSoft, c.dangerSoft]) {
          expect(contrast(c.lineStrong, ground), greaterThanOrEqualTo(3));
          expect(contrast(c.focus, ground), greaterThanOrEqualTo(3));
        }
      });

      test('${entry.key}: Aktion und Zustandstexte lesbar', () {
        expect(contrast(c.onPrimary, c.brand), greaterThanOrEqualTo(4.5));
        expect(contrast(c.onDanger, c.danger), greaterThanOrEqualTo(4.5));
        for (final ground in [
          c.surface,
          c.bg,
          c.surfaceSoft,
          c.accentSoft,
          c.dangerSoft,
          c.warningSoft,
        ]) {
          expect(contrast(c.brand, ground), greaterThanOrEqualTo(4.5));
          expect(contrast(c.brandDeep, ground), greaterThanOrEqualTo(4.5));
          expect(contrast(c.text, ground), greaterThanOrEqualTo(4.5));
        }
        expect(contrast(c.muted, c.bg), greaterThanOrEqualTo(4.5));
        expect(contrast(c.danger, c.surface), greaterThanOrEqualTo(4.5));
        expect(contrast(c.warningAccent, c.surface), greaterThanOrEqualTo(3));
        for (final tone in WachbuchTone.values) {
          final t = c.tone(tone);
          expect(
            contrast(t.foreground, t.background),
            greaterThanOrEqualTo(4.5),
            reason: tone.name,
          );
        }
      });
    }

    test('Radien, Abstände und Touch-Ziel', () {
      expect(WachbuchTokens.radiusButton, 999);
      expect(WachbuchTokens.radiusSm, 0);
      expect(WachbuchTokens.radiusMd, 0);
      expect(WachbuchTokens.radiusLg, 0);
      expect(
        [
          WachbuchTokens.space1,
          WachbuchTokens.space2,
          WachbuchTokens.space3,
          WachbuchTokens.space4,
          WachbuchTokens.space5,
          WachbuchTokens.space6,
          WachbuchTokens.space7,
        ],
        [4, 8, 12, 16, 24, 32, 48],
      );
      expect(WachbuchTokens.touchTarget, greaterThanOrEqualTo(48));
      expect(WachbuchTokens.mainTarget, greaterThanOrEqualTo(56));
      expect(WachbuchTokens.targetGap, greaterThanOrEqualTo(8));
      expect(WachbuchTokens.textBody, greaterThanOrEqualTo(14));
    });
  });

  group('Statusbedeutung', () {
    test('Status: offen = info, in Arbeit = warning, wartend = neutral, '
        'erledigt = success, dringend = danger', () {
      expect(WachbuchTokens.statusTone('open'), WachbuchTone.info);
      expect(WachbuchTokens.statusTone('new'), WachbuchTone.info);
      expect(WachbuchTokens.statusTone('in_progress'), WachbuchTone.warning);
      expect(WachbuchTokens.statusTone('active'), WachbuchTone.warning);
      expect(WachbuchTokens.statusTone('waiting'), WachbuchTone.neutral);
      expect(WachbuchTokens.statusTone('blocked'), WachbuchTone.neutral);
      expect(WachbuchTokens.statusTone('done'), WachbuchTone.success);
      expect(WachbuchTokens.statusTone('closed'), WachbuchTone.success);
      expect(WachbuchTokens.statusTone('urgent'), WachbuchTone.danger);
      expect(WachbuchTokens.statusTone('???'), WachbuchTone.neutral);
    });

    test('Priorität: dringend = danger, wichtig = warning', () {
      expect(WachbuchTokens.priorityTone('urgent'), WachbuchTone.danger);
      expect(WachbuchTokens.priorityTone('high'), WachbuchTone.danger);
      expect(WachbuchTokens.priorityTone('important'), WachbuchTone.warning);
      expect(WachbuchTokens.priorityTone('normal'), WachbuchTone.info);
      expect(WachbuchTokens.priorityTone('done'), WachbuchTone.success);
    });

    test('Tonfarben kommen aus dem jeweiligen Modus', () {
      expect(WachbuchColors.dark.status('open').accent, const Color(0xFF7CC6CE));
      expect(WachbuchColors.light.status('open').accent, const Color(0xFF0B5563));
      expect(WachbuchColors.light.status('in_progress').accent,
          const Color(0xFFB37400));
      expect(WachbuchColors.light.status('in_progress').foreground,
          const Color(0xFF7A4A00));
      expect(WachbuchColors.dark.priority('urgent').background,
          const Color(0xFF3A1712));
      expect(WachbuchColors.light.status('waiting').accent,
          WachbuchColors.light.muted);
    });
  });
}
