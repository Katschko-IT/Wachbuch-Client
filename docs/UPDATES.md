# Android-App von app.katschko.de und Updates

Gilt für die Android-Variante **`direct`**. Die Variante für Google Play
(`production`) enthält diese Funktion nicht, weil Google Play Apps verbietet,
sich selbst zu aktualisieren. iPhones bekommen Updates über TestFlight bzw. den
App Store.

## So kommt eine neue Version aufs Handy

1. Version und Buildnummer in `pubspec.yaml` erhöhen, in `CHANGELOG.md` einen
   Abschnitt `## X.Y.Z – Datum` anlegen. Der erste Absatz darunter erscheint in
   der App als Update-Notiz. Nach `main` mergen.
2. GitHub → **Actions → Android Direct Release → Run workflow** (Branch `main`).
   Der Workflow testet, baut und signiert die APK, prüft Schlüssel und
   Berechtigungen und legt das Release `vX.Y.Z` an mit
   `Staffeta_X.Y.Z-release.apk`, `version.json` und `SHA256SUMS`.
3. Der Server von app.katschko.de übernimmt das Release (siehe unten).
4. Die App prüft beim Start höchstens einmal in 24 Stunden sowie auf Knopfdruck
   im Konto-Bereich und bietet das Update an.

Die App lädt dabei nur von `app.katschko.de`, nicht von GitHub. Zusätzlich fragt
sie ihren eigenen Wachenserver (`/api/v1/check-update/`, mit App-Version und
Plattform), ob ein Update Pflicht ist.

## Was app.katschko.de ausliefern muss

| Adresse | Inhalt |
| --- | --- |
| `https://app.katschko.de/staffeta/` | Seite der App mit Download-Knopf |
| `https://app.katschko.de/staffeta/version.json` | `version.json` aus dem Release, unverändert |
| `https://app.katschko.de/download/staffeta/Staffeta_X.Y.Z-release.apk` | APK aus dem Release, unverändert |

- Quelle: neuestes Release von `Katschko-IT/Wachbuch-Client` (öffentlich, kein
  Token nötig). Die Releases `v0.4.0` und `v0.5.0` haben kein `version.json` und
  sind zu überspringen.
- Zuerst die APK ablegen und ihre SHA-256 gegen `version.json` prüfen, erst
  danach `version.json` austauschen. Sonst bietet die App eine Datei an, die es
  noch nicht gibt.
- Keine Weiterleitungen: Die App bricht bei einer Umleitung ab.
- `version.json` höchstens wenige Minuten zwischenspeichern
  (`Cache-Control: max-age=300`), APK mit
  `Content-Type: application/vnd.android.package-archive` ausliefern.

Prüfen nach dem Einrichten:

```bash
curl -sS https://app.katschko.de/staffeta/version.json
curl -sSI "$(curl -sS https://app.katschko.de/staffeta/version.json | python3 -c 'import json,sys; print(json.load(sys.stdin)["apk"])')"
```

## Signierschlüssel (einmalig)

Android nimmt ein Update nur an, wenn es mit demselben Schlüssel signiert ist
wie die installierte App. **Geht der Schlüssel verloren, muss jede Person die App
deinstallieren und neu einrichten.**

1. Auf dem eigenen Rechner: `bash scripts/create-release-key.sh ~/staffeta-schluessel`
2. GitHub → Settings → Environments → **New environment** `android-direct`,
   unter „Deployment branches“ nur `main` zulassen und am besten eine Freigabe
   verlangen („Required reviewers“).
3. Die vier Secrets und die Variable eintragen, die das Skript nennt.
4. Den Ordner offline sichern, zweimal an getrennten Orten, und die
   `.txt`-Dateien löschen.

Soll die App später auch über Google Play kommen, beim Einrichten von „Play App
Signing“ **diesen Schlüssel hochladen** und nicht einen neuen von Google erzeugen
lassen. Sonst lassen sich Play-App und Web-App nicht gegenseitig aktualisieren.

## Was die App vor der Installation prüft

- Adresse der APK: nur HTTPS, nur `app.katschko.de`, nur `/download/staffeta/`,
  höchstens 150 MB, keine Weiterleitung
- SHA-256 der Datei wie in `version.json`
- Paket-ID `de.wachbuch.mobile` und höhere Buildnummer als die installierte App
- Signaturzertifikat gleich dem der installierten App

Danach fragt Android selbst nach. Ohne Zustimmung wird nichts installiert. Beim
ersten Mal muss „Apps aus dieser Quelle zulassen“ für Staffeta aktiviert werden;
die App öffnet die passende Einstellung.

Ein Wachenserver kann der Variante `direct` keine andere APK unterschieben: Der
Update-Hinweis des Servers (`/api/v1/check-update/`) öffnet dort keinen Link.

## Wechsel von alten Versionen

Die GitHub-Releases bis `v0.5.0` waren mit einem Debug-Schlüssel signiert. Diese
App einmal deinstallieren, dann die neue von app.katschko.de installieren und neu
anmelden. Die interne CI-App (`Staffeta Internal`) bleibt davon unberührt.

## Rücknahme einer fehlerhaften Version

Android installiert keine niedrigere Buildnummer. Deshalb eine korrigierte
Version mit **höherer** Buildnummer veröffentlichen. Bis dahin auf dem Server die
alte `version.json` wieder einspielen, damit niemand mehr auf die fehlerhafte
Version aktualisiert.
