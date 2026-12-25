import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'design_tokens.dart';

/// Hochkontrast-Varianten (Systemeinstellung
/// „Kontrast erhöhen“): Schwarz/Weiß, kräftige Ränder, größere Schrift.
/// Zustandsfarben (danger/warning/success) bleiben aus den Tokens, Formen und
/// Maße ebenso.
class HighContrastTheme {
  HighContrastTheme._();

  static ThemeData light() => _build(
    WachbuchColors.highContrastLight,
    Brightness.light,
  );

  static ThemeData dark() => _build(
    WachbuchColors.highContrastDark,
    Brightness.dark,
  );

  static ThemeData _build(WachbuchColors c, Brightness brightness) {
    final base = buildWachbuchThemeFrom(c, brightness);
    final t = base.textTheme;
    final strongBorder = BorderSide(color: c.text, width: 2);
    return base.copyWith(
      textTheme: t.copyWith(
        bodySmall: t.bodySmall?.copyWith(
          fontSize: WachbuchTokens.textBody,
          color: c.text,
        ),
        bodyMedium: t.bodyMedium?.copyWith(
          fontSize: WachbuchTokens.textBody + 2,
        ),
        bodyLarge: t.bodyLarge?.copyWith(fontSize: WachbuchTokens.textTitle),
        titleSmall: t.titleSmall?.copyWith(fontSize: WachbuchTokens.textTitle),
        titleMedium: t.titleMedium?.copyWith(
          fontSize: WachbuchTokens.textHeadline,
        ),
        titleLarge: t.titleLarge?.copyWith(
          fontSize: WachbuchTokens.textHeadline + 4,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: base.outlinedButtonTheme.style?.copyWith(
          side: wachbuchPillSide(c, strongBorder),
        ),
      ),
      cardTheme: base.cardTheme.copyWith(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(WachbuchTokens.radiusMd),
          side: BorderSide(color: c.text),
        ),
      ),
      // Nicht umgekehrt: Der Rand der Symbolknöpfe wäre auf Schwarz unsichtbar.
      appBarTheme: base.appBarTheme.copyWith(
        shape: Border(bottom: strongBorder),
      ),
    );
  }
}
