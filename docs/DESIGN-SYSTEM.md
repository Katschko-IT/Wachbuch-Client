# Staffeta Design System

Stand: 24. Dezember 2026. Maßgeblich ist das Designdokument der Webapp
(`docs/DESIGN-SYSTEM.md` im Server-Repo). Hier steht nur, wie die App es
umsetzt.

- **Web:** Tokens in `core/static/core/tokens.css` im Server-Repo
  `rettungswache-wachbuch`.
- **App (dieses Repo, Wachbuch-Client):** `lib/theme/design_tokens.dart`
  (Tokens, `WachbuchColors` als ThemeExtension), `lib/theme/app_theme.dart`
  (ThemeData), `lib/theme/high_contrast_theme.dart`.

Die Token-Namen sind in beiden Welten gleich – im Web als CSS-Variable in
kebab-case, in der App in camelCase (`--line-strong` → `lineStrong`,
`--brand-deep` → `brandDeep`).

## Prinzipien

1. **Ruhige Flächen, Farbe nur für Zustand.** Bedienung ist Tinte (`brand`)
   und trägt nie eine Bedeutung. Lime kommt auf Knöpfen nicht vor.
2. **Rund löst etwas aus, eckig ist Inhalt oder Zustand** (siehe „Formregel“).
3. **WCAG 2.2 AA als Untergrenze.** Text ≥ 4,5:1, Begrenzungen von
   Bedienelementen (`lineStrong`) ≥ 3:1 – beides per Test abgesichert.
4. **48 dp Touch-Ziele, 56 dp für die Hauptaktion, 8 dp Abstand** – bedienbar
   mit Handschuhen und in Eile.
5. **Zustand nie nur über Farbe:** Etiketten tragen immer ausgeschriebenen Text,
   die Farbe kommt als Punkt und Rand hinzu.
6. **Nachtdienst zuerst mitgedacht:** Dunkelmodus mit gedämpften Signalen,
   zeitabhängig per Sonnenstand umgeschaltet.
7. **Ein Markenelement:** die Warnmarkierung (Schrägstreifen), sonst keine
   Dekoration.

## Formregel

| Rund (`radiusButton`, 999) | Eckig (`radiusSm`/`Md`/`Lg`, 0) |
| --- | --- |
| Hauptknopf, Nebenknopf, Textknopf, schwebender Knopf | Karten, Zeilen, Tabellen, Hinweise, Nachrichten |
| Symbolknopf (Kreis) | Stempel: `StatusChip`, `PriorityBadge`, `InfoStamp` samt Punkt |
| Antworten und Filter: `ChoicePills`, `ChoiceChip`, `FilterChip` | Eingabe-, Auswahl- und Suchfelder, Kästchen |
| Schalter | Dialoge, Blätter, Menüs, Fotos und Profilbild |

- Eckig und trotzdem antippbar sind nur Zeilen und Karten **mit Pfeil**
  (`chevron_right`), die Leisten und Felder zum Schreiben oder Wählen.
- Ein Knopf ohne Fläche hat immer einen Rand. Tinte allein sähe aus wie
  Lesetext.
- Nichts Rundes ohne Funktion. Ausnahmen sind Ladekreis und Ziehgriff.
- Eine reine Angabe ist nie ein `Chip`, sondern ein `InfoStamp`.
- Beschriftungen antippbarer Chips stehen immer in `PillLabel`, die
  schwebender Knöpfe in `FabLabel`. Beide brechen um; der Haken einer gewählten
  Antwort gehört zu `PillLabel`.

`test/button_shape_test.dart` prüft Form, Größe, Umbruch bei 320 px und 200 %
Schrift sowie den Quelltext auf eigene Rundungen.

## Farben

Alle Farben stehen in `WachbuchColors` (`WachbuchColors.light`,
`WachbuchColors.dark`, plus Hochkontrast-Varianten). Zugriff in Widgets:

```dart
final c = WachbuchColors.of(context);
Container(color: c.surfaceSoft, child: Text('…', style: TextStyle(color: c.text)));
```

| Token | Hell | Dunkel | Verwendung |
| --- | --- | --- | --- |
| `bg` | `#E9EEE8` | `#0D151B` | Seitenhintergrund |
| `surface` | `#FFFFFF` | `#14212B` | Karten, Kopfleiste, Navigation, Dialoge |
| `surfaceSoft` | `#F3F6F2` | `#1B2B37` | ruhige Hinterlegung, neutrale Chips |
| `text` | `#14212B` | `#E9EEE8` | Lesetext |
| `muted` | `#3B4F5C` | `#A9B7B4` | Nebentext (≥ 4,5:1) |
| `line` | `#C9D2CB` | `#263642` | dekorative Linien, Kartenrand |
| `lineStrong` | `#66766F` | `#7C8E95` | Rand von Eingaben/Bedienelementen (≥ 3:1) |
| `brand` | `#14212B` | `#E9EEE8` | Aktion in Tinte, Hauptknopf |
| `brandDeep` | `#0A1218` | `#FFFFFF` | gedrückt/aktiv, Text auf `accentSoft` |
| `accentSoft` | `#E1E8E3` | `#1B2B37` | Auswahl, Navigationsindikator |
| `onPrimary` | `#FFFFFF` | `#14212B` | Text auf `brand` |
| `danger` / `dangerSoft` | `#A3231B` / `#F8E4E0` | `#FF9282` / `#3A1712` | Fehler, dringend |
| `warning` / `warningSoft` | `#7A4A00` / `#F8ECCF` | `#F2B84B` / `#33260A` | Warnung (Textfarbe) |
| `warningAccent` | `#B37400` | `#F2B84B` | Warnsignal als Punkt/Rand, nie als Text |
| `success` / `successSoft` | `#2A6418` / `#E4F0DC` | `#9AD07A` / `#1B2E12` | erledigt, einsatzbereit |
| `onDanger` | `#FFFFFF` | `#2A0A06` | Text auf gefülltem `danger` |
| `info` / `infoSoft` | `#0B5563` / `#DCEBEC` | `#7CC6CE` / `#14302F` | Hinweis, offen; nie Bedienung |
| `focus` | `#1846D6` | `#A9C1FF` | Fokusring |
| `stripeRed` | `#C4281C` | `#C4281C` | Warnmarkierung |
| `stripeWhite` | `#FFFFFF` | `#D9D2C2` | Warnmarkierung |

### Abbildung auf Material 3

`app_theme.dart` erzeugt das `ColorScheme` aus diesen Tokens:
`primary = brand`, `primaryContainer = accentSoft`, `onPrimaryContainer =
brandDeep`, `error = danger` (einzige Fehlerfarbe), `errorContainer =
dangerSoft`, `surface = surface`, `onSurface = text`, `onSurfaceVariant =
muted`, `outline = lineStrong`, `outlineVariant = line`,
`surfaceContainer*` = `surface`/`surfaceSoft`. Neue Widgets nutzen bevorzugt
`WachbuchColors`, weil dort auch `warningAccent`, die `-soft`-Flächen und die
Streifenfarben passend zum Modus liegen.

## Statusbedeutung (verbindlich für Web und App)

| Bedeutung | Werte | Ton | Punkt | Text | Fläche |
| --- | --- | --- | --- | --- | --- |
| dringend | Priorität `urgent`/`high`, Status `urgent` | danger | `danger` | `danger` | `dangerSoft` |
| offen | `open`, `new` | info | `info` | `text` | `infoSoft` |
| in Arbeit | `in_progress`, `active` | warning | `warningAccent` | `warning` | `warningSoft` |
| wartend | `waiting`, `blocked` | neutral | `muted` | `text` | `surface` |
| erledigt | `done`, `closed` | success | `success` | `success` | `successSoft` |

Prioritäten: dringend = danger, wichtig (`important`/`medium`) = warning,
normal = info, erledigt (`done`/`low`) = success.

Umsetzung: `WachbuchTokens.statusTone()` / `priorityTone()` liefern den Ton,
`WachbuchColors.tone()` / `status()` / `priority()` die Farben
(`foreground`, `background`, `accent`, `border`). Eigene Farbzuordnungen in
Screens sind nicht erlaubt.

## Typografie

Hausschrift **Atkinson Hyperlegible Next** (SIL Open Font License 1.1),
Schnitte 400/600/700, als TTF unter `assets/fonts/` (Quelle:
`googlefonts/atkinson-hyperlegible-next`, `fonts/ttf`). Die Lizenz liegt
daneben und ist über `LicenseRegistry` in der Lizenzübersicht der App
eingetragen (`lib/theme/font_license.dart`).

Zahlen in Kennzahlen, Zählern, Beträgen und Uhrzeiten nutzen **tabellarische
Ziffern** (`WachbuchTokens.tabularFigures`); im TextTheme sind `display*`,
`headline*` und `label*` damit vorbelegt.

| Rolle | Größe | Gewicht |
| --- | --- | --- |
| Caption | 12 sp | 400, nur ergänzend |
| Body | 14–16 sp | 400 |
| Title | 16 sp | 600 |
| Headline | 20 sp | 700 |
| Display | 28 sp | 700 |

## Abstände, Radien, Größen

| Token | Wert |
| --- | --- |
| `space1` … `space7` (`spaceXs` … `space3Xl`) | 4 / 8 / 12 / 16 / 24 / 32 / 48 |
| `radiusButton` | 999 |
| `radiusSm` / `radiusMd` / `radiusLg` | 0 / 0 / 0 |
| `touchTarget` | 48 |
| `mainTarget` | 56 |
| `targetGap` | 8 |
| `inputHeight` | 56 |
| `stripeHeight` | 4 |

Literale außerhalb der Skala sind zu vermeiden.

## Komponenten

| Komponente | Datei | Regeln |
| --- | --- | --- |
| Hauptknopf (`FilledButton`, `ElevatedButton`) | `app_theme.dart` | Pille, `brand`/`onPrimary`, ≥ 56 dp, 16 sp 700, Seitenrand 24 |
| Nebenknopf (`OutlinedButton`) | `app_theme.dart` | Pille auf `surface`, Rand `brand` 1,5 px, ≥ 48 dp |
| Textknopf, Symbolknopf | `app_theme.dart` | Pille bzw. Kreis, Rand `lineStrong` 1 px, ≥ 48 dp |
| Antworten, Filter | `lib/ui/pills.dart`, `app_theme.dart` | Pille ≥ 48 dp; gewählt = `brand`-Fläche mit Haken. `ChoicePills` statt `SegmentedButton` |
| InfoStamp | `lib/ui/info_stamp.dart` | eckige Angabe, nie antippbar |
| Fokus | `app_theme.dart` | Ring `focus` 3 px außen um Knöpfe und Chips |
| Eingaben | `app_theme.dart` | Rand `lineStrong`, Fokus `brand` 2 px, Fehler `danger`, Höhe ≥ 56 |
| Karten | `app_theme.dart` | `surface`, ohne Schatten, Rand `line`, eckig |
| NavigationBar/-Rail | `app_theme.dart` | `surface`, Indikator `accentSoft`, aktiv `brandDeep` |
| Dialoge, Sheets, SnackBars | `app_theme.dart` | ohne Schatten; SnackBar invers (`text` auf `surface`) |
| StatusChip | `lib/ui/status_chip.dart` | Statusbedeutung s. o.; Text in Lesefarbe, Punkt + Rand |
| PriorityBadge | `lib/ui/priority_badge.dart` | wie StatusChip, Prioritätstöne |
| EmptyState | `lib/ui/empty_state.dart` | Icon, Titel, erklärender Text, optionale Aktion (z. B. Aktualisieren) |
| SectionTitle | `lib/ui/section_title.dart` | Icon in `brand`, Titel `titleMedium`, als Überschrift markiert |
| ErrorBanner | `lib/ui/error_banner.dart` | `dangerSoft` mit `danger`-Rand, Live-Region |
| DemoBanner | `lib/ui/demo_banner.dart` | `warningSoft`, Unterkante `warningAccent` |
| WarnStripe | `lib/ui/warn_stripe.dart` | Markenelement, s. u. |
| CopyIconButton | `lib/ui/copy_button.dart` | Clipboard + SnackBar, 48 dp |

Icons ausschließlich als Material Icons – keine Emojis in der Oberfläche.

### Warnmarkierung

Schrägstreifen in `stripeRed`/`stripeWhite` (wie am Heck eines
Rettungswagens), gezeichnet per `CustomPainter`. Einzige Verwendung: 4 px hohes
Band oben in der Kopfleiste der Hauptansicht (`home_shell.dart`) – entspricht
`.app-header::before` im Web. Für Screenreader ausgeblendet. Nicht an weiteren
Stellen einsetzen.

## Themes

- **Hell/Dunkel (Solar):** `buildWachbuchTheme(Brightness)`; beide Themes
  tragen `WachbuchColors` als Extension. `SolarThemeController`
  (`lib/theme/solar_theme.dart`) schaltet nach Sonnenauf-/-untergang zwischen
  `ThemeMode.light` und `ThemeMode.dark`, sonst folgt die App dem System.
- **Hochkontrast:** `HighContrastTheme.light()/dark()` bauen über
  `buildWachbuchThemeFrom()` auf denselben Tokens auf (Schwarz/Weiß, Ränder in
  Textfarbe, größere Schrift; Zustandsfarben bleiben). `MaterialApp` nutzt sie,
  sobald das System erhöhten Kontrast meldet. Formen und Maße sind dieselben;
  die Kopfleiste ist nicht umgekehrt, sondern hat eine 2 px starke Unterkante,
  damit der Rand der Symbolknöpfe sichtbar bleibt.

## Barrierefreiheit

- **Kontrast:** `test/design_tokens_test.dart` berechnet den WCAG-Kontrast für
  hell, dunkel und beide Hochkontrast-Themes (`text`/`surface` ≥ 4,5:1, `lineStrong`/`surface` ≥ 3:1,
  Etikettentexte auf ihrer Fläche ≥ 4,5:1).
- **Touch-Ziele:** sichtbar 48 dp, Hauptaktion 56 dp, 8 dp Abstand.
- **Text-Skalierung:** scrollbare Detailansichten, adaptive Kachelspalten.
- **Screenreader:** Labels auf Icons, Überschriften markiert, Zustand nie nur
  über Farbe.
- **Reduced Motion:** keine Information hängt von Animation ab.

Manuelle Abnahme mit VoiceOver/TalkBack, 200–400 % Text-/Zoom-Szenarien und
kleinen Displays bleibt Teil der Pilotfreigabe.

## Rettungsdienst-spezifische Muster

1. **Dringend-Badge in Navigation:** Anzahl dringender Übergaben
2. **Große Saldo-Anzeige:** Kaffeekasse-Saldo mit tabellarischen Ziffern
3. **Schnellzugriff-Kacheln:** Dashboard-Module groß und gut tippbar
4. **Offline-Indikator:** sichtbares Banner; Lese-Snapshots verschlüsselt und tokengebunden
5. **Demo-Modus-Banner:** deutliches Band für Musterdaten
6. **Mängel-Fotos:** explizite Kamera/Galerie-Aktion mit Datenschutz-Hinweis
