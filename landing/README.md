# Staffeta: App-Seite und Klickmuster

- `index.html`, `styles.css`, `fonts.css`: Seite zur App. HTML und CSS, kein
  JavaScript, Schrift und Bilder lokal, keine Anfrage an fremde Server.
- `assets/*.webp`: Bilder aus dem Server-Repository
  (`core/static/core/screens/`). Dort entstehen sie mit
  `scripts/capture_screens.py`; danach hierher kopieren.
- `app/`: früher Entwurf der Oberfläche mit Musterdaten, ohne Server. Er dient
  als Klickmuster und zeigt nicht den heutigen Stand der App.

## Feste Adressen

| Was | Adresse |
| --- | --- |
| Webseite, Kontakt, Impressum, Datenschutz | https://staffeta.de |
| Ausprobieren | https://demo.staffeta.de |
| App laden | https://app.katschko.de/staffeta/ |

Die Seite enthält keine Betreiberangaben. Kontakt, Impressum und Datenschutz
stehen auf der Webseite; dort kommen sie aus `betreiber.json`
(`docs/HERMES-BETREIBERANGABEN.md` im Server-Repository). Vor dem
Veröffentlichen prüfen, ob die drei Links antworten und ob die
Datenschutz-Seite auch für den Server gilt, auf dem diese Seite liegt.

## Lokal ansehen

```bash
python3 -m http.server 4173 --bind 127.0.0.1 --directory landing
# Seite:        http://127.0.0.1:4173/
# Klickmuster:  http://127.0.0.1:4173/app/   (?service=rettungsdienst, feuerwehr, ffw, polizei)
```
