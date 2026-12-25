# Secure-Storage-Migration – Store Build 1.0.0+12

Stand: 10. August 2026

## Ziel

Wachwerk migriert `flutter_secure_storage` kontrolliert von 9.2.4 auf **10.3.4**, bevor ein späterer Wechsel auf 11.x erfolgt. Der Schritt betrifft App-Token, Token-Ablaufzeit und den server-/tokengebundenen Offline-Lesecache.

## Warum nicht direkt 11.x?

`flutter_secure_storage` 10.x führt die neue Android-Kryptobasis und Migrationswerkzeuge ein. Die 11er-Linie entfernt alte/deprecated Pfade; deshalb muss eine vorhandene 9.x-Installation zuerst über einen getesteten 10.x-Build migriert werden.

Für Build 1.0.0+12 gilt zentral:

```dart
AndroidOptions(
  migrateOnAlgorithmChange: true,
  migrateWithBackup: true,
)
```

Damit wird die Algorithmusmigration ausdrücklich aktiviert und mit crash-resistenten Backup-Markern abgesichert.

## Android-Zielzustand

Mit `flutter_secure_storage` 10.3.4 verwendet die Standardkonfiguration:

- RSA-OAEP mit SHA-256 für Key-Wrapping,
- AES-GCM für Storage-Verschlüsselung,
- Android Keystore für Schlüsselmaterial,
- `migrateOnAlgorithmChange=true`,
- `migrateWithBackup=true` in Wachwerk.

Wachwerk hat Android-App-Backups im Produktionsmanifest deaktiviert. Diese Einstellung bleibt verpflichtend.

In 10.x gilt zusätzlich der Android-Default `resetOnError=true`: Tritt ein Entschlüsselungsfehler auf, den auch die Migration nicht auflösen kann, wird der Secure Storage zurückgesetzt, damit die App nicht mit inkonsistentem Kryptomaterial weiterläuft. Das betroffene Gerät verliert dann seine Sitzung und der Nutzer muss sich neu anmelden. `migrateWithBackup` sichert genau diesen Migrationspfad mit Backup-Markern ab; ein Reset ist daher durch das Upgrade selbst nicht zu erwarten und wird in der Testmatrix über Schritt 11 abgedeckt.

## iOS/iPadOS

Die bisherige Keychain-Konfiguration wird in diesem Migrationsschritt bewusst nicht auf Secure Enclave oder neue Accessibility-Attribute umgestellt. Dadurch werden Kryptobibliotheks-Upgrade und Keychain-Policy nicht gleichzeitig verändert. Ein späterer Secure-Enclave-Schritt benötigt eine eigene Migration und reale Geräteabnahme.

## Pflicht-Testmatrix vor Store-Rollout

### Android Upgrade

1. 1.0.0+11/9.x installieren.
2. Produktivähnlichen Testserver verbinden.
3. App-Token speichern und mehrere Offline-Reads erzeugen.
4. App beenden; **nicht** abmelden.
5. 1.0.0+12 darüber installieren.
6. Prüfen: bestehende Sitzung bleibt nutzbar.
7. Netzwerk deaktivieren; Offline-Lesecache prüfen.
8. Netzwerk aktivieren; API-Aufruf prüfen.
9. Logout prüfen: Token + Cache entfernt.
10. Serverwechsel prüfen: alter Cache nicht mehr verfügbar.
11. App/Prozess während des ersten Storage-Zugriffs gezielt beenden; danach Neustart und Recovery prüfen.

### iOS Upgrade

1. Vorversion installieren und anmelden.
2. Token/Offline-Cache erzeugen.
3. 1.0.0+12 als Upgrade installieren.
4. Sitzung und Offline-Cache prüfen.
5. Logout/Serverwechsel prüfen.
6. Gerätesperre/Neustart und erneuten Zugriff prüfen.

## Rollout

Empfohlene Reihenfolge:

1. CI/OSV vollständig grün.
2. internes Android-Gerät Upgrade-Test.
3. TestFlight Upgrade-Test auf echtem iPhone.
4. kleiner geschlossener Pilot.
5. erst danach breiter Store-Rollout.

## Rollback

Nach erfolgreicher Migration darf nicht ungeprüft auf einen 9.x-Build zurückgegangen werden. Ein Rollback muss auf Testgeräten mit bereits migriertem Storage verifiziert werden. Bei einem App-Fehler ist ein 10.3.x-basierter Hotfix einem Downgrade auf 9.x vorzuziehen.

## v11-Freigabe

Ein Wechsel auf `flutter_secure_storage` 11.x ist ein eigener Change und darf erst erfolgen, wenn:

- der 10.3.1-Migrationsbuild auf realen Geräten erfolgreich war,
- vorhandene Tokens/Caches nach Upgrade erhalten bleiben,
- Logout/Serverwechsel weiterhin vollständig bereinigen,
- OS-/SDK-Anforderungen geprüft sind,
- Dependency Security/OSV grün ist,
- Store-Builds erneut vollständig validiert sind.

### Vorprüfung 11.2.0 (26. Oktober 2026)

Der Quelltext von 11.2.0 ist gegen Wachwerk geprüft. Ergebnis:

- `AndroidOptions(migrateOnAlgorithmChange:, migrateWithBackup:)` gibt es weiter. Wachwerk nutzt keine der entfernten Optionen (`encryptedSharedPreferences`, `sharedPreferencesName`, alte Cipher).
- `minSdk 24` hat Wachwerk schon. Ab 11.1.0 folgt das Plugin wieder `flutter.compileSdkVersion`.

Die Umstellung bleibt trotzdem zurückgestellt. Der Grund ist die oben verlangte Abnahme des 10.x-Builds auf echten Geräten, nicht die Programmierschnittstelle. Bis dahin bleibt die Linie 10.x; der Lock steht auf 10.3.4.

## App 1.4 (Build 1.4.0+16)

1.4.0+16 bleibt auf `flutter_secure_storage` 10.x, ohne neue Migration. Neu sind nur zusätzliche Daten:

- **Wartende Chatnachrichten** liegen im sicheren Speicher, zusätzlich mit dem eigenen Chat-Schlüssel verschlüsselt. Abmelden löscht sie.
- **Chat-Schlüssel hinter der Biometrie** (freiwillig) liegt nicht in `flutter_secure_storage`, sondern im Android Keystore bzw. iOS-Schlüsselbund (`ChatBiometrics.kt`/`.swift`). Geänderte Fingerabdrücke oder ein geändertes Gesicht machen ihn ungültig; dann gilt die Passphrase. Abmelden löscht ihn.
- **Chatverlauf** liegt als verschlüsselte Datei im privaten Cache, das gewählte Hintergrundbild als Name in den App-Einstellungen. Beides ist kein Geheimnis im Sinne dieses Dokuments.

Auf echten Geräten prüfen: Update von 1.3 behält Anmeldung und Schlüsselwarnungen; Biometrie einschalten, sperren, entsperren; Fingerabdruck ändern, dann Passphrase; Abmelden entfernt alles.

## App 1.1 (Build 1.1.0+13)

1.1.0+13 bleibt auf `flutter_secure_storage` 10.x (10.3.4). Es gibt **keine** neue Speicher-Migration: `migrateOnAlgorithmChange: true` und `migrateWithBackup: true` bleiben unverändert. Ein Gerät mit 9.x-Speicher (Build ≤ 1.0.0+11) durchläuft beim Update auf 1.1.0+13 denselben Pfad wie beim Update auf 1.0.0+12; einen direkten Sprung auf 11.x gibt es nicht. Upgrade-Matrix und Prüfungen für 1.1: [`STORE-RELEASE-1.1.md`](STORE-RELEASE-1.1.md).
