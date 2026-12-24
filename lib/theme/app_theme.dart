import 'package:flutter/material.dart';

import 'design_tokens.dart';

/// Staffeta: ruhige Flächen, Farbe nur für Zustand und Bedienung.
///
/// Formregel: Rund löst etwas aus ([wachbuchButtonShape]), alles andere ist
/// eckig. Reine Angaben sind deshalb nie ein `Chip`, sondern ein `InfoStamp`.
///
/// Alle Farben stammen aus [WachbuchColors] (hell/dunkel), Radien und
/// Abstände aus [WachbuchTokens]. Das Theme trägt [WachbuchColors] als
/// ThemeExtension, damit Widgets soft-/strong-/accent-Farben passend zum
/// Modus lesen können.
ThemeData buildWachbuchTheme(Brightness brightness) {
  final c = brightness == Brightness.dark
      ? WachbuchColors.dark
      : WachbuchColors.light;
  return buildWachbuchThemeFrom(c, brightness);
}

/// Form jedes Knopfs: volle Pille, bei quadratischen Symbolknöpfen ein Kreis.
const wachbuchButtonShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.all(Radius.circular(WachbuchTokens.radiusButton)),
);

/// Rand eines Knopfs; der Fokusring liegt außen, damit er sich auch vom
/// gefüllten Knopf abhebt.
BorderSide _pillBorder(WachbuchColors c, BorderSide side, Set<WidgetState> s) {
  if (s.contains(WidgetState.focused)) {
    return BorderSide(
      color: c.focus,
      width: 3,
      strokeAlign: BorderSide.strokeAlignOutside,
    );
  }
  if (side != BorderSide.none && s.contains(WidgetState.disabled)) {
    return side.copyWith(color: c.line);
  }
  return side;
}

WidgetStateProperty<BorderSide?> wachbuchPillSide(
  WachbuchColors c,
  BorderSide side,
) => WidgetStateProperty.resolveWith((states) => _pillBorder(c, side, states));

ButtonStyle _pill(
  WachbuchColors c, {
  required Size minimumSize,
  required TextStyle? textStyle,
  required Color foreground,
  Color? background,
  BorderSide side = BorderSide.none,
}) {
  return FilledButton.styleFrom(
    minimumSize: minimumSize,
    // Reichlich Luft, damit umbrochene Zeilen nicht in die Rundung laufen.
    padding: const EdgeInsets.symmetric(
      horizontal: WachbuchTokens.space5,
      vertical: WachbuchTokens.space3,
    ),
    shape: wachbuchButtonShape,
    backgroundColor: background,
    foregroundColor: foreground,
    textStyle: textStyle,
    foregroundBuilder: (context, states, child) => DefaultTextStyle.merge(
      textAlign: TextAlign.center,
      child: child ?? const SizedBox.shrink(),
    ),
  ).copyWith(side: wachbuchPillSide(c, side));
}

/// Baut ein vollständiges Theme aus einem Farbsatz (auch für Hochkontrast).
ThemeData buildWachbuchThemeFrom(WachbuchColors c, Brightness brightness) {
  final scheme = wachbuchColorScheme(c, brightness);
  final base = ThemeData(
    brightness: brightness,
    colorScheme: scheme,
    useMaterial3: true,
    // Auch auf Tablets und am Schreibtisch keine verdichteten Ziele.
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    fontFamily: WachbuchTokens.fontFamily,
  );
  final text = _readableText(base.textTheme, c);

  final radiusMd = BorderRadius.circular(WachbuchTokens.radiusMd);
  final square = RoundedRectangleBorder(borderRadius: radiusMd);
  final inputBorder = OutlineInputBorder(
    borderRadius: radiusMd,
    borderSide: BorderSide(color: c.lineStrong),
  );
  final pillLabel = text.labelLarge?.copyWith(
    fontSize: WachbuchTokens.textTitle,
    height: 1.25,
  );
  final mainLabel = pillLabel?.copyWith(fontWeight: FontWeight.w700);

  return base.copyWith(
    scaffoldBackgroundColor: c.bg,
    canvasColor: c.bg,
    textTheme: text,
    extensions: [c],
    dividerColor: c.line,
    dividerTheme: DividerThemeData(color: c.line, thickness: 1, space: 1),
    appBarTheme: AppBarTheme(
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: c.surface,
      foregroundColor: c.text,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      shape: Border(bottom: BorderSide(color: c.line)),
      titleTextStyle: text.titleLarge?.copyWith(color: c.text),
      actionsPadding: const EdgeInsets.only(right: WachbuchTokens.space2),
    ),
    cardTheme: CardThemeData(
      color: c.surface,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: radiusMd,
        side: BorderSide(color: c.line),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.surface,
      constraints: const BoxConstraints(
        minHeight: WachbuchTokens.inputHeight,
      ),
      border: inputBorder,
      enabledBorder: inputBorder,
      focusedBorder: inputBorder.copyWith(
        borderSide: BorderSide(color: c.brand, width: 2),
      ),
      errorBorder: inputBorder.copyWith(
        borderSide: BorderSide(color: c.danger),
      ),
      focusedErrorBorder: inputBorder.copyWith(
        borderSide: BorderSide(color: c.danger, width: 2),
      ),
      disabledBorder: inputBorder.copyWith(
        borderSide: BorderSide(color: c.line),
      ),
      labelStyle: text.bodyMedium?.copyWith(color: c.muted),
      floatingLabelStyle: text.bodyMedium?.copyWith(color: c.brand),
      hintStyle: text.bodyMedium?.copyWith(color: c.muted),
      helperStyle: text.bodySmall?.copyWith(color: c.muted),
      errorStyle: text.bodySmall?.copyWith(color: c.danger),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: WachbuchTokens.space4,
        vertical: WachbuchTokens.space4,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: _pill(
        c,
        minimumSize: const Size.fromHeight(WachbuchTokens.mainTarget),
        textStyle: mainLabel,
        background: c.brand,
        foreground: c.onPrimary,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: _pill(
        c,
        minimumSize: const Size(64, WachbuchTokens.mainTarget),
        textStyle: mainLabel,
        background: c.brand,
        foreground: c.onPrimary,
      ).copyWith(elevation: const WidgetStatePropertyAll(0)),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: _pill(
        c,
        minimumSize: const Size.fromHeight(WachbuchTokens.touchTarget),
        textStyle: pillLabel,
        foreground: c.brand,
        side: BorderSide(color: c.brand, width: 1.5),
      ).copyWith(backgroundColor: WidgetStatePropertyAll(c.surface)),
    ),
    // Ohne Fläche, aber mit Rand: Tinte allein sähe aus wie Lesetext.
    textButtonTheme: TextButtonThemeData(
      style: _pill(
        c,
        minimumSize: const Size.square(WachbuchTokens.touchTarget),
        textStyle: pillLabel,
        foreground: c.brand,
        side: BorderSide(color: c.lineStrong),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(
          Size.square(WachbuchTokens.touchTarget),
        ),
        shape: const WidgetStatePropertyAll(wachbuchButtonShape),
        side: wachbuchPillSide(c, BorderSide(color: c.lineStrong)),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: c.brand,
      foregroundColor: c.onPrimary,
      elevation: 0,
      focusElevation: 0,
      hoverElevation: 0,
      highlightElevation: 0,
      shape: wachbuchButtonShape,
      // Höhe wächst mit: lange Beschriftungen brechen im Knopf um.
      extendedSizeConstraints: const BoxConstraints(
        minHeight: WachbuchTokens.mainTarget,
      ),
      extendedPadding: const EdgeInsets.symmetric(
        horizontal: WachbuchTokens.space5,
        vertical: WachbuchTokens.space3,
      ),
      extendedTextStyle: mainLabel,
    ),
    searchBarTheme: SearchBarThemeData(
      backgroundColor: WidgetStatePropertyAll(c.surface),
      surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      elevation: const WidgetStatePropertyAll(0),
      side: WidgetStatePropertyAll(BorderSide(color: c.lineStrong)),
      shape: WidgetStatePropertyAll(square),
      // Einzeilige Eingabe: Fließtext-Zeilenhöhe 1,5 schiebt den Text nach oben.
      textStyle: WidgetStatePropertyAll(text.bodyLarge?.copyWith(height: 1.2)),
      hintStyle: WidgetStatePropertyAll(
        text.bodyLarge?.copyWith(color: c.muted, height: 1.2),
      ),
      constraints: const BoxConstraints(
        minHeight: WachbuchTokens.inputHeight,
      ),
    ),
    // Nur antippbare Chips (Antworten, Filter). Gewählt = gefüllt in Tinte.
    chipTheme: base.chipTheme.copyWith(
      color: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ? c.brand : c.surface,
      ),
      // Der Haken steht in der Beschriftung (`PillLabel`).
      showCheckmark: false,
      labelStyle: pillLabel?.copyWith(
        color: WidgetStateColor.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? c.onPrimary : c.text,
        ),
      ),
      side: WidgetStateBorderSide.resolveWith(
        (states) =>
            _pillBorder(c, BorderSide(color: c.brand, width: 1.5), states),
      ),
      shape: wachbuchButtonShape,
      // Seitenrand kommt aus `PillLabel`: Ein Chip misst die Texthöhe ohne
      // Rücksicht auf eigene Seitenränder und schnitte die letzte Zeile ab.
      labelPadding: EdgeInsets.zero,
      padding: const EdgeInsets.symmetric(vertical: 14),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        minimumSize: const Size(0, WachbuchTokens.touchTarget),
        side: BorderSide(color: c.brand, width: 1.5),
        selectedBackgroundColor: c.brand,
        selectedForegroundColor: c.onPrimary,
        foregroundColor: c.brand,
        shape: wachbuchButtonShape,
        textStyle: pillLabel,
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: c.muted,
      textColor: c.text,
      minTileHeight: WachbuchTokens.touchTarget,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: WachbuchTokens.space4,
      ),
      shape: square,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      elevation: 0,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      height: 76,
      indicatorColor: c.accentSoft,
      indicatorShape: square,
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          size: 26,
          color: selected ? c.brandDeep : c.muted,
        );
      }),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return text.labelMedium?.copyWith(
          color: selected ? c.brandDeep : c.muted,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
        );
      }),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: c.surface,
      indicatorColor: c.accentSoft,
      indicatorShape: square,
      selectedIconTheme: IconThemeData(color: c.brandDeep, size: 28),
      unselectedIconTheme: IconThemeData(color: c.muted, size: 26),
      selectedLabelTextStyle: text.labelLarge?.copyWith(color: c.brandDeep),
      unselectedLabelTextStyle: text.labelLarge?.copyWith(color: c.muted),
    ),
    dialogTheme: DialogThemeData(
      insetPadding: const EdgeInsets.symmetric(
        horizontal: WachbuchTokens.space4,
        vertical: WachbuchTokens.space5,
      ),
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: radiusMd,
        side: BorderSide(color: c.line),
      ),
      titleTextStyle: text.titleLarge?.copyWith(color: c.text),
      contentTextStyle: text.bodyMedium?.copyWith(color: c.text),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      modalBackgroundColor: c.surface,
      elevation: 0,
      showDragHandle: true,
      dragHandleColor: c.lineStrong,
      shape: square,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.text,
      contentTextStyle: text.bodyMedium?.copyWith(color: c.surface),
      actionTextColor: c.surface,
      elevation: 0,
      shape: square,
    ),
    popupMenuTheme: PopupMenuThemeData(shape: square),
    menuTheme: MenuThemeData(
      style: MenuStyle(shape: WidgetStatePropertyAll(square)),
    ),
    datePickerTheme: DatePickerThemeData(shape: square),
    timePickerTheme: TimePickerThemeData(
      shape: square,
      hourMinuteShape: square,
      dayPeriodShape: wachbuchButtonShape,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: c.text),
      textStyle: text.bodySmall?.copyWith(color: c.surface),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: c.brand,
      linearTrackColor: c.surfaceSoft,
      circularTrackColor: Colors.transparent,
    ),
    switchTheme: SwitchThemeData(
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? Colors.transparent
            : c.lineStrong,
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      side: BorderSide(color: c.lineStrong, width: 2),
      shape: square,
    ),
  );
}

/// ColorScheme aus den Tokens. `error` ist `danger` (eine Quelle).
ColorScheme wachbuchColorScheme(WachbuchColors c, Brightness brightness) {
  final dark = brightness == Brightness.dark;
  return ColorScheme(
    brightness: brightness,
    primary: c.brand,
    onPrimary: c.onPrimary,
    primaryContainer: c.accentSoft,
    onPrimaryContainer: c.brandDeep,
    secondary: c.brandDeep,
    onSecondary: c.onPrimary,
    secondaryContainer: c.surfaceSoft,
    onSecondaryContainer: c.text,
    tertiary: c.warning,
    onTertiary: c.surface,
    tertiaryContainer: c.warningSoft,
    onTertiaryContainer: c.warning,
    error: c.danger,
    onError: c.onDanger,
    errorContainer: c.dangerSoft,
    onErrorContainer: c.danger,
    surface: c.surface,
    onSurface: c.text,
    onSurfaceVariant: c.muted,
    surfaceContainerLowest: c.surface,
    surfaceContainerLow: c.surface,
    surfaceContainer: c.surfaceSoft,
    surfaceContainerHigh: c.surfaceSoft,
    surfaceContainerHighest: c.surfaceSoft,
    surfaceDim: c.bg,
    surfaceBright: c.surface,
    outline: c.lineStrong,
    outlineVariant: c.line,
    shadow: const Color(0xFF000000),
    scrim: const Color(0xFF000000),
    inverseSurface: c.text,
    onInverseSurface: c.surface,
    inversePrimary: dark
        ? WachbuchColors.light.brand
        : WachbuchColors.dark.brand,
    surfaceTint: Colors.transparent,
  );
}

TextTheme _readableText(TextTheme base, WachbuchColors c) {
  // Zahlen in Kennzahlen, Zählern und Etiketten stehen spaltengenau.
  const tabular = WachbuchTokens.tabularFigures;
  final t = base.apply(bodyColor: c.text, displayColor: c.text);
  return t.copyWith(
    displayLarge: t.displayLarge?.copyWith(fontFeatures: tabular),
    displayMedium: t.displayMedium?.copyWith(fontFeatures: tabular),
    displaySmall: t.displaySmall?.copyWith(fontFeatures: tabular),
    headlineLarge: t.headlineLarge?.copyWith(
      fontWeight: FontWeight.w700,
      height: 1.2,
      fontFeatures: tabular,
    ),
    headlineMedium: t.headlineMedium?.copyWith(
      fontWeight: FontWeight.w700,
      height: 1.2,
      fontFeatures: tabular,
    ),
    headlineSmall: t.headlineSmall?.copyWith(
      fontWeight: FontWeight.w700,
      height: 1.25,
      fontFeatures: tabular,
    ),
    titleLarge: t.titleLarge?.copyWith(fontWeight: FontWeight.w700, height: 1.25),
    titleMedium: t.titleMedium?.copyWith(
      fontWeight: FontWeight.w600,
      height: 1.3,
    ),
    titleSmall: t.titleSmall?.copyWith(fontWeight: FontWeight.w600),
    bodyLarge: t.bodyLarge?.copyWith(fontSize: 16, height: 1.5),
    bodyMedium: t.bodyMedium?.copyWith(fontSize: 15, height: 1.45),
    bodySmall: t.bodySmall?.copyWith(
      fontSize: WachbuchTokens.textBody,
      height: 1.4,
      color: c.muted,
    ),
    labelLarge: t.labelLarge?.copyWith(
      fontSize: WachbuchTokens.textBody,
      fontWeight: FontWeight.w600,
      fontFeatures: tabular,
    ),
    labelMedium: t.labelMedium?.copyWith(
      fontSize: WachbuchTokens.textBody,
      fontWeight: FontWeight.w600,
      fontFeatures: tabular,
    ),
    labelSmall: t.labelSmall?.copyWith(
      fontWeight: FontWeight.w600,
      fontFeatures: tabular,
    ),
  );
}
