# Push einrichten

Staffeta meldet neue Nachrichten und Hinweise per Push, unter Android über Firebase
Cloud Messaging (FCM), unter iOS direkt über Apple (APNs). Ohne die Werte aus dieser
Anleitung baut und läuft die App wie bisher, nur ohne Push.

```
Wachenserver (push-worker) → Relay → Google (Android) oder Apple (iOS) → App
```

- Das Relay hält als Einziges die Schlüssel für Google und Apple. Die Wachen kennen
  nur ihr eigenes Relay-Token.
- Bei Chatnachrichten stehen weder Absender noch Inhalt in der Meldung.
- Es gibt kein Google Analytics, keine `google-services.json` und unter iOS kein
  Firebase.

## Wo welcher Wert steht

| Wert | Ort | Geheim? |
| --- | --- | --- |
| `FIREBASE_PROJECT_ID`, `FIREBASE_APPLICATION_ID`, `FIREBASE_API_KEY`, `FIREBASE_SENDER_ID` | GitHub-Variablen beim Bauen der App | nein, stehen in jeder APK |
| Dienstkonto-Datei von Google (JSON) | nur auf dem Relay | **ja** |
| APNs-Schlüssel (`.p8`) | nur auf dem Relay | **ja** |
| `RELAY_TOKENS` | `.env` des Relays | **ja** |
| `PUSH_RELAY_TOKEN` | `.env` des Wachenservers | **ja** |

Geheime Werte nie committen, nie in die App und nie in GitHub-Variablen eintragen.

## 1. Firebase-Projekt (Android)

1. In der [Firebase-Konsole](https://console.firebase.google.com/) ein Projekt anlegen
   und **Google Analytics dabei abschalten**.
2. Eine Android-App mit dem Paketnamen `de.wachbuch.mobile` hinzufügen. Er gilt für
   Google Play und für die APK von app.katschko.de. Die angebotene
   `google-services.json` und die Gradle-Schritte überspringen.
3. In den Projekteinstellungen die vier Werte ablesen:

   | Firebase-Konsole | Variable |
   | --- | --- |
   | Allgemein → Projekt-ID | `FIREBASE_PROJECT_ID` |
   | Allgemein → Deine Apps → App-ID (`1:…:android:…`) | `FIREBASE_APPLICATION_ID` |
   | Allgemein → Web-API-Schlüssel, sonst `current_key` in der `google-services.json` | `FIREBASE_API_KEY` |
   | Cloud Messaging → Absender-ID | `FIREBASE_SENDER_ID` |

4. Unter „Cloud Messaging“ prüfen, dass die **Firebase Cloud Messaging API (V1)**
   aktiv ist.
5. In GitHub unter Settings → Environments die vier Werte als **Variables** (nicht
   Secrets) eintragen, in `android-direct` und in `google-play`.

Fehlt ein Wert, warnt der Build und Push bleibt aus. Für einen lokalen Build gehen
dieselben Namen als Umgebungsvariablen oder als Gradle-Eigenschaften in
`~/.gradle/gradle.properties`. Die interne Variante (`internal`) hat nie Push.

## 2. Dienstkonto für das Relay (Android)

1. In der Google-Cloud-Konsole desselben Projekts unter IAM → Dienstkonten ein Konto
   anlegen, zum Beispiel `staffeta-relay`.
2. Nur die Rolle **Firebase Cloud Messaging API Admin**
   (`roles/firebasecloudmessaging.admin`) geben, nicht „Editor“ oder „Owner“.
3. Einen JSON-Schlüssel erzeugen und direkt auf den Relay-Server legen (Schritt 4).

## 3. APNs-Schlüssel (iOS)

1. Im [Apple-Developer-Konto](https://developer.apple.com/account/resources) bei der
   App-ID `de.wachbuch.wachbuchMobile` die Fähigkeit **Push Notifications** einschalten.
2. **Das App-Store-Profil danach neu erzeugen** und das Secret
   `IOS_PROVISIONING_PROFILE_BASE64` ersetzen ([IOS-TESTFLIGHT.md](IOS-TESTFLIGHT.md)).
   Mit dem alten Profil scheitert der signierte Build, weil `Runner.entitlements` jetzt
   `aps-environment` verlangt.
3. Unter Keys einen Schlüssel für **Apple Push Notifications service** anlegen. Die
   `.p8`-Datei lässt sich nur einmal laden. Key-ID und Team-ID notieren.

## 4. Relay starten

Das Relay braucht eine öffentliche Adresse mit gültigem HTTPS. Der Wachenserver lehnt
Adressen ab, die auf ein privates Netz zeigen.

1. [`staffeta-push-relay`](https://github.com/Katschko-IT/staffeta-push-relay) auf den
   Server holen, die beiden Schlüsseldateien nach `secrets/` legen. Der Container läuft
   als Nutzer 10001:

   ```bash
   mkdir -p secrets
   # fcm.json und apns.p8 hineinlegen, dann:
   sudo chown -R 10001:10001 secrets && sudo chmod 500 secrets && sudo chmod 400 secrets/*
   ```

2. Die `docker-compose.yml` bindet noch keine Schlüsseldateien ein. Deshalb daneben
   `docker-compose.override.yml` anlegen, Compose liest sie von selbst:

   ```yaml
   services:
     relay:
       volumes:
         - ./secrets:/run/secrets:ro
   ```

3. Je Wache ein Token erzeugen (`openssl rand -hex 32`) und `.env` nach `.env.example`
   füllen. Mehrere Wachen mit Komma trennen:

   ```dotenv
   RELAY_TOKENS=wache-1:<Token>
   RELAY_DRY_RUN=false
   FCM_PROJECT_ID=<Projekt-ID>
   FCM_SERVICE_ACCOUNT_FILE=/run/secrets/fcm.json
   APNS_KEY_ID=<Key-ID>
   APNS_TEAM_ID=<Team-ID>
   APNS_BUNDLE_ID=de.wachbuch.wachbuchMobile
   APNS_PRIVATE_KEY_FILE=/run/secrets/apns.p8
   APNS_USE_SANDBOX=false
   ```

   `false` gilt für TestFlight und App Store. Nur für Builds, die Xcode direkt auf ein
   iPhone spielt, braucht es ein Relay mit `true`.

4. Starten und prüfen:

   ```bash
   docker compose up -d
   curl http://127.0.0.1:8095/healthz
   ```

5. Den Reverse-Proxy mit HTTPS auf `127.0.0.1:8095` zeigen lassen, zum Beispiel für
   `push.example.org`.

## 5. Wachenserver

In der `.env` des Wachenservers eintragen und `docker compose up -d` ausführen:

```dotenv
PUSH_RELAY_URL=https://push.example.org/v1/push
PUSH_RELAY_TOKEN=<Token dieser Wache, ohne „wache-1:“>
```

## 6. Testen

1. Eine App mit den Werten aus Schritt 1 installieren, anmelden und Benachrichtigungen
   erlauben. Unter Konto muss „Benachrichtigungen“ an sein.
2. Von einem zweiten Konto eine Nachricht schicken und diese Fälle durchgehen:

   | App auf dem Testgerät | Erwartet |
   | --- | --- |
   | geschlossen oder im Hintergrund | Meldung ohne Absender und Inhalt; Antippen öffnet die Unterhaltung, danach wie gewohnt entsperren |
   | offen, andere Seite | Meldung erscheint |
   | offen, genau diese Unterhaltung | keine Meldung |
   | abgemeldet oder Schalter aus | keine Meldung |

3. Kommt nichts an, der Reihe nach prüfen:
   - `docker compose logs push-worker` auf dem Wachenserver
   - `docker compose logs relay` auf dem Relay-Server
   - ist die App mit allen vier Werten gebaut? Der Build warnt sonst „Push bleibt aus“.
   - iPhone: passt `APNS_USE_SANDBOX` zum Build? Sonst gilt das Token als ungültig und
     der Wachenserver löscht das Gerät.
   - Android ohne Google-Dienste bekommt kein Push.

## Grenzen

- Google und Apple erfahren, dass und wann ein Gerät eine Meldung bekommt.
- Zustellung ist nicht garantiert. Push ersetzt keine Alarmierung.
