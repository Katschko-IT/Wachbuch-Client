# Staffeta Client (AGPL)

Open-Source-Begleit-App für das selbst gehostete **[Staffeta](https://github.com/Katschko-IT/Rettungswache-Wachbuch)** (vorher „Wachwerk“) auf iOS und Android.

| | |
| --- | --- |
| **Client** | https://github.com/Katschko-IT/Wachbuch-Client |
| **Server** | https://github.com/Katschko-IT/Rettungswache-Wachbuch |
| **Lizenz** | AGPL-3.0-or-later |
| **API** | `/api/v1/` · Token-Auth |
| **App-Version** | `1.4.0+16` |
| **Produktiv-Paarung** | Server `0.30.0` für Chat und Aufgaben von 1.4, `0.29.0` für Push, Bilder und Konto (1.3); `0.28.0` für alle Funktionen von 1.2 (Checklisten je Prüfpunkt, Lesepflicht, Hinweise, „bereits gemeldet“); mindestens `0.25.0`, dann wie 1.1 |
| **E2E-Abnahme** | [docs/E2E-WACHALLTAG.md](docs/E2E-WACHALLTAG.md) |
| **Store-Release** | [docs/STORE-RELEASE-1.2.md](docs/STORE-RELEASE-1.2.md) (1.1: [docs/STORE-RELEASE-1.1.md](docs/STORE-RELEASE-1.1.md), 1.0: [docs/STORE-RELEASE-1.0.md](docs/STORE-RELEASE-1.0.md)) |
| **API-Vertrag** | [docs/API-VERTRAG-FIXTURES.md](docs/API-VERTRAG-FIXTURES.md) |
| **Secure-Storage-Migration** | [docs/SECURE-STORAGE-MIGRATION-1.0.md](docs/SECURE-STORAGE-MIGRATION-1.0.md) |
| **Roadmap** | [ROADMAP.md](ROADMAP.md) |

## Quelle der Wahrheit

Dieses Repository ist die **kanonische Quelle** für den Flutter-/iOS-/Android-Client. Der historische Ordner `clients/wachbuch-mobile/` im Server-Repository darf diesen Stand nicht überschreiben.

## „Mein Konto“ in der App

- Vorname, Nachname, E-Mail, Profilbild und Passwort selbst ändern; der zweite Faktor wird angezeigt und im Browser verwaltet
- braucht einen Server mit `/api/v1/me/profil/`; sonst verweist die App auf die Kontoseite im Browser. Vorher verbundene Apps einmal ab- und wieder anmelden
- nichts davon im Offline-Cache; in der Demo gesperrt

## Aufgaben in 1.4 (Server 0.30)

- Tages-, Wochen- und Monatsaufgaben der Wache ansehen und abhaken, mit „Rückgängig“ und Nachtragen für den Vortag; nur online, nie im Offline-Cache
- Eintrag nur, wenn der Server `task_board` meldet und die Rolle Inhalte sieht; vorhandene App-Zugänge brauchen eine neue Anmeldung (`read:tasks`, `write:tasks`)

## Was 1.2 neu kann (Server 0.28)

- Checklisten mit Ergebnis je Prüfpunkt: In Ordnung, Nicht in Ordnung oder Entfällt mit Begründung, Messwerte mit Einheit und Grenzwerten, Pflichtpunkte markiert; nur echte Kennungen aus `item_details`
- Zwischenstand der Wache speichern und fortsetzen (nur online, nie im Offline-Cache); Prüffehler des Servers erscheinen am Prüfpunkt, die Eingaben bleiben erhalten; angelegte oder verknüpfte Mängel nach dem Abschluss
- „Mangel in drei Tipps“: Kamera zuerst, Bezug aus „Geräte & Fahrzeuge“ oder per QR-Code, Kategorie und Priorität als Chips, Titel optional, Hinweis „bereits gemeldet“ über `?asset=`; Fotos über 5 MiB werden vorab verkleinert
- Lesepflicht für Dienstanweisungen mit Version, Lesefrist und Überfällig-Markierung, Bestätigen mit Versionsprüfung; Eintrag auf der Startseite, sobald etwas offen ist
- Hinweise von 0.28 (Fristen, Wochenübersicht, Lesefristen, MPG-Einweisung, Technik) als Benachrichtigung und im Posteingang „Hinweise“
- Übergaben vom Papierbogen gekennzeichnet („Nachtrag vom Papierbogen · Ereignis … · erfasst …“)

Auf älteren Servern blendet die App aus, was fehlt (keine Felder, kein Endpunkt), und verhält sich wie 1.1.

## Was 1.1 kann

- Serveradresse oder QR verbinden; App-Token sicher in Keychain/Keystore speichern
- Android Secure Storage 10.x mit RSA-OAEP/SHA-256 + AES-GCM und crash-resistenter Migration aus 9.x
- strukturierter API-Fehlervertrag mit `code`, `message` und `correlation_id`
- MFA-Fehler `mfa_required` und `mfa_setup_required` sauber behandeln
- Übergaben anlegen (Inhaltsrollen), suchen/filtern, Details öffnen und pro Benutzer quittieren; Status setzen für Schichtleitung/Admin
- Übergabe direkt als echten Mangel übernehmen
- Mängel anlegen, bearbeiten, priorisieren, zuordnen, terminieren und Status ändern; Liste seitenweise mit „Mehr laden“ und „Erledigte anzeigen“
- Kalender; Termine anlegen für Schichtleitung/Admin
- Kaffeekasse mit eigenem Stand, Monaten, Zahlungswegen und „Ich habe bezahlt“
- lokale Erinnerung, wenn ein Fahrzeug nach der Desinfektion freigegeben werden kann
- Aktionen nach Rolle wie auf dem Server (`lib/state/station_roles.dart`); 401 und 403 ohne Wachenzugang melden app-weit ab
- authentifizierte Mängelfotos aus Kamera/Mediathek hoch- und herunterladen
- Foto-Schutz: JPEG/PNG/WebP, 5 MiB je Datei; aktueller Server normalisiert gespeicherte Mängelfotos zusätzlich metadata-frei
- Fahrzeug-/Gerätestatus anzeigen und bei berechtigter Rolle ändern
- Schlüssel-/Poolgeräte ausgeben und zurückgeben
- wiederkehrende Checklisten mit täglicher/wöchentlicher/monatlicher Fälligkeit
- Auswertung für offene/überfällige Mängel, Checks, Einsatzklarquote, Pools und Quittierungen
- token- und servergebundener verschlüsselter Offline-Lesecache nach dem Server-Vertrag
  `docs/CLIENT-OFFLINE-CONTRACT.md`: nur eigene Mitgliedschaft, Checklisten (ab 1.2
  mit `item_details`, nie mit dem Zwischenstand `draft`) und Übergabeliste (ohne
  Freitext), höchstens 24 h alt, nicht für `admin`, `cashier`, `auditor`, lesbar
  erst nach online bestätigter Sitzung
- Offline-Fallback nur bei echten Netzwerkfehlern; 401/403 werden nie durch Cache verdeckt
- Demo-Profile für Rettungsdienst, Feuerwehr, Freiwillige Feuerwehr und Polizei
- Phone: Bottom-Navigation · Tablet: NavigationRail + Grid
- Designsystem „Wachbuch Klar 2“ (Material 3, hell/dunkel/Hochkontrast, Atkinson Hyperlegible Next) und große Textskalierung
- Deutsch/Englisch für produktive Wachalltag-Oberflächen
- direkt vor der Anmeldung erreichbare Datenschutzinformationen für Store-Compliance

## Produktgrenze

Staffeta ist ein Werkzeug für den **Stations-/Wachalltag**. Nicht Teil des Modells sind insbesondere Patienten-, ePCR-, Einsatz-, Alarmierungs-, ELS-, Personalakten- oder vergleichbare sensible Fachdaten. Staffeta ist keine offizielle Behörden-App und kein Notrufsystem.

## App-Seite und Klickmuster

`landing/` enthält eine kleine Seite zur App ohne JavaScript und ohne fremde
Server. Unter `landing/app/` liegt ein früher Entwurf mit Musterdaten; er zeigt
nicht die heutige Oberfläche. Details: [`landing/README.md`](landing/README.md).

- Webseite: https://staffeta.de
- Ausprobieren: https://demo.staffeta.de
- App laden: https://app.katschko.de/staffeta/

## Lokaler Start

```bash
git clone https://github.com/Katschko-IT/Wachbuch-Client.git
cd Wachbuch-Client
flutter pub get
flutter test
flutter run --flavor internal
```

Auf iOS:

```bash
flutter pub get
flutter build ios --simulator --debug
```

## Android Internal

Die interne Variante besitzt die separate Paket-ID `de.wachbuch.mobile.internal` und kann parallel zur Produktions-App installiert werden:

```bash
./scripts/build-apk.sh
```

## Android Direct (Download und Updates über app.katschko.de)

Die Variante `direct` prüft auf app.katschko.de selbst auf neue Versionen. Aufbau,
Schlüssel, Release und Serverseite: [docs/UPDATES.md](docs/UPDATES.md).

## Android Production

Ein Produktionsbuild benötigt einen eigenen Upload-Key und fällt niemals auf einen Debug-Key zurück:

```bash
cp android/key.properties.example android/key.properties
BUILD_NAME=1.4.0 BUILD_NUMBER=16 bash scripts/build-aab.sh
```

Der Release-Workflow erzeugt zusätzlich Hashes, Zertifikatsberichte, Obfuskationssymbole und eine CycloneDX-SBOM. Store-Builds werden ausschließlich aus `main` erzeugt und müssen exakt zur Version in `pubspec.yaml` passen.

## Server-Kopplung

Die Modelle und Tests orientieren sich an den Antwortformen von `core/api` im
Server-Repository. Seit 1.2 liegen echte Antworten des Server-Codes (API-Stand
0.28) als Fixtures unter `test/fixtures/server-0.28/`; der Vertragstest
`test/api_contract_fixtures_test.dart` liest sie mit den Modellen der App, sodass
eine Umbenennung auf dem Server einen Test bricht. Erzeugt werden sie mit
`tool/server_contract/generate_fixtures.py` (siehe
[docs/API-VERTRAG-FIXTURES.md](docs/API-VERTRAG-FIXTURES.md)). Neue Felder werden
zuerst serverseitig dokumentiert und dann im Client mit einem Test der echten
Antwortform übernommen.

Der Vertrag liegt im Server-Repository unter `docs/API.md`, `docs/CLIENT.md` und `docs/openapi.yaml`. Die Kopplung erfolgt ausschließlich über den versionierten API-Vertrag – nicht durch Kopieren eines Client-Quellbaums in das Server-Repository.

### Wache ohne Internet (Raspberry Pi mit eigenem WLAN)

Der Verbindungs-QR eines Pi-Servers lautet
`wachbuch://connect?url=https://10.42.0.1&pin=sha256/<Fingerabdruck>`. Die App
vertraut dann genau diesem Zertifikat für genau diesen Server
(`lib/api/server_trust.dart`); ein anderes Zertifikat wird abgelehnt, auf dem
Handy muss keine Zertifizierungsstelle installiert werden. Ein QR vom
Wachenterminal mit `pair=<Code>` meldet die App zusätzlich ohne Passwort an
(`POST /api/v1/token/kopplung/`, Code 120 s gültig und einmalig). Einrichtung
des Servers: `docs/PI-WACHENTERMINAL.md` im Server-Repository.

## Ende-zu-Ende-Test

`integration_test/app_e2e_test.dart` startet die echte `WachbuchApp` (echter
Secure Storage, echte HTTP-Aufrufe, keine Mocks; nur der lokale
Benachrichtigungsplaner ist still geschaltet) und bedient sie per
`WidgetTester` gegen einen laufenden Server:

- a–f: Serveradresse eingeben, als Mitglied anmelden, Übersicht, Übergabe
  anlegen (ohne Statusaktion), Mängel inkl. „Erledigte anzeigen“ (ohne
  „Erledigt“ für Mitglieder), Kalender/Kaffeekasse/Checklisten sofern als
  Modul aktiv, Abmelden; danach als Schichtleitung dieselbe Übergabe auf
  „erledigt“ setzen (gegen den Server geprüft).
- g: Token per `DELETE /api/v1/token/` widerrufen, beim Neuladen wechselt
  die App zur Anmeldung.
- HTTPS: Verbindungslink `wachbuch://connect?url=…&pin=sha256/…`; falscher
  Fingerabdruck wird abgelehnt, richtiger führt zur Anmeldung.

Server, Konten und Passwort kommen nur per `--dart-define` (nichts davon im
Repository); ohne `E2E_SERVER`/`E2E_PASSWORD` werden die Tests übersprungen.
HTTP ist nur im Debug-Build erlaubt, daher läuft der Test im Simulator:

```bash
xcrun simctl boot "iPhone 16"
flutter test integration_test -d <simulator-id> \
  --dart-define=E2E_SERVER=http://localhost:18090 \
  --dart-define=E2E_USER=app.mitglied \
  --dart-define=E2E_LEAD_USER=app.schicht \
  --dart-define=E2E_PASSWORD='<Passwort der Testkonten>' \
  --dart-define=E2E_HTTPS_SERVER=https://localhost:18443 \
  --dart-define=E2E_HTTPS_PIN=<SHA-256 des Leaf-Zertifikats, hex> \
  --dart-define=E2E_SCREENSHOT_DIR=/tmp/wachbuch-e2e
```

Der Pin ist der SHA-256 des DER-kodierten **Leaf**-Zertifikats (das prüft
`ServerTrust.certificateMatches`):

```bash
openssl s_client -connect localhost:18443 -servername localhost </dev/null \
  | openssl x509 -outform der | shasum -a 256
```

Caddys interne CA stellt Leaf-Zertifikate nur für 12 Stunden aus; der Pin
muss dann neu ermittelt werden. Optional: `E2E_STATION` (Wachenname in der
Übersicht, Standard „Rettungswache Musterstadt“) und `E2E_DEFECT_TITLE`
(erwarteter Mangel, Standard „E2E: Trage klemmt“). Mit `E2E_SCREENSHOT_DIR`
legt der Test PNGs von Anmeldung, Übersicht, Übergaben und Mängeln ab
(Suffix `-hell`/`-dunkel` nach Systemdarstellung, umschaltbar mit
`xcrun simctl ui <id> appearance dark`). Der Test legt bei jedem Lauf eine
Übergabe „E2E-App <Zeitstempel>“ an und setzt sie auf „erledigt“.

## Qualitätsgates

Vor Freigabe müssen mindestens bestehen:

- `flutter analyze`
- vollständige Flutter-Tests
- Android Internal APKs
- Production-AAB ohne Publishing-Credentials
- Android Lint
- Berechtigungs-/Signatur-/SDK-/Größen-Gates
- SBOM-Erzeugung
- iOS Simulator/Release-Build ohne Signierung
- Xcode 26+ und iOS-26-SDK+
- Dependency-Security
- reales Upgrade 9.x → 10.3.1 für Secure Storage vor breitem Rollout
- für 1.1 zusätzlich die Upgrade-Matrix 1.0.0+12 → 1.1.0+13 aus [docs/STORE-RELEASE-1.1.md](docs/STORE-RELEASE-1.1.md)
- für 1.2 die Upgrade-Matrix 1.1.0+13 → 1.2.0+14 und die Prüfungen gegen Server 0.27 und 0.28 aus [docs/STORE-RELEASE-1.2.md](docs/STORE-RELEASE-1.2.md)
- API-Vertragstest mit echten Serverantworten (`test/api_contract_fixtures_test.dart`, Auffrischen siehe [docs/API-VERTRAG-FIXTURES.md](docs/API-VERTRAG-FIXTURES.md))

Store-spezifisch siehe [docs/STORE-RELEASE-1.2.md](docs/STORE-RELEASE-1.2.md), [docs/STORE-RELEASE-1.1.md](docs/STORE-RELEASE-1.1.md), [docs/STORE-RELEASE-1.0.md](docs/STORE-RELEASE-1.0.md), [docs/STORE-METADATA.md](docs/STORE-METADATA.md), [docs/PRIVACY-POLICY.md](docs/PRIVACY-POLICY.md), [docs/PLAY-STORE.md](docs/PLAY-STORE.md), [docs/IOS-TESTFLIGHT.md](docs/IOS-TESTFLIGHT.md) und [docs/SECURE-STORAGE-MIGRATION-1.0.md](docs/SECURE-STORAGE-MIGRATION-1.0.md).

## Rechtliches

AGPL-3.0-or-later – siehe `LICENSE`.
