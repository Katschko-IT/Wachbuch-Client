# Datenschutzerklärung / Privacy Policy – Staffeta

**Stand / Last updated:** 24. Dezember 2026 (App 1.4)  
**App:** Staffeta für iOS und Android  
**Quellcode:** https://github.com/Katschko-IT/Wachbuch-Client

Staffeta ist ein Open-Source-Client für selbst gehostete Staffeta-Server. Die App ist weder eine offizielle Behörden-App noch ein Patienten-, Einsatzleit-, Alarmierungs- oder ePCR-System.

## 1. Verantwortungsmodell

Die mobile App stellt **keinen zentralen Staffeta-Cloud-Dienst** bereit. Nutzer verbinden die App mit einem von ihnen beziehungsweise ihrer Organisation betriebenen Staffeta-Server. Der Betreiber dieses Servers ist für die dort gespeicherten Organisations- und Benutzerdaten, Aufbewahrungsfristen, Zugriffsrechte sowie Betroffenenrechte verantwortlich.

Der App-Entwickler erhält durch die normale Nutzung der App keinen automatischen Zugriff auf die Inhalte eines fremden selbst gehosteten Servers.

## 2. Welche Daten die App lokal verarbeitet

Die App kann lokal verarbeiten oder speichern:

- die Adresse des ausgewählten Staffeta-Servers,
- einen vom Server ausgestellten App-Token,
- einen server- und tokengebundenen verschlüsselten Offline-Lesecache (Einzelheiten unten),
- lokal geplante Erinnerungen und die Liste bereits angezeigter Hinweise,
- lokale App-Einstellungen,
- entschlüsselte Bilder aus dem Chat nur im Arbeitsspeicher und ein geöffnetes Video als kurzlebige Datei im privaten Cache der App (seit 1.3),
- optional einen ungefähren Gerätestandort ausschließlich zur lokalen Berechnung von Sonnenaufgang und Sonnenuntergang für das Tag-/Nacht-Design.

App-Tokens und der Offline-Cache werden über die sicheren Speichermechanismen des Betriebssystems geschützt. Android-Backups und Geräteübertragungen der App-Daten sind im Produktionsmanifest deaktiviert.

**Umfang des Offline-Lesecaches** (nach dem Offline-Vertrag des Servers, `docs/CLIENT-OFFLINE-CONTRACT.md`):

- nur die eigene Mitgliedschaft, Checklisten (Prüfpunkte mit Kennung, Pflicht, Einheit und Grenzwerten; **ohne** den gemeinsamen Zwischenstand der Wache mit Begründungen, Notiz und Namen) und die Übergabeliste ohne Freitext (keine Kaffeekasse, keine Übergabe-Details, keine Mängel, keine Termine, keine Anhänge, keine Dienstanweisungen, keine Hinweise, keine Aufgaben),
- höchstens **24 Stunden** alt; ältere Einträge werden verworfen,
- **kein** Offline-Cache für die Rollen Master-Admin, Kassenwart und Auditor; ein Wechsel von Rolle, Benutzer oder Wache löscht den Cache,
- gelesen wird er erst, nachdem die Sitzung online bestätigt wurde; ein Kaltstart ohne Netz zeigt keine Wachendaten.

## 3. Datenübertragung an den selbst gehosteten Server

Für die App-Funktion werden Daten über HTTPS an den vom Nutzer eingerichteten Staffeta-Server übertragen. Dazu können insbesondere gehören:

- Benutzername und Passwort beim Token-Austausch; das Passwort wird von der App nicht dauerhaft gespeichert,
- App-Token bei authentifizierten API-Anfragen,
- Übergaben, Checklisten, Mängel, Geräte-/Fahrzeugstatus, Inventar-/Poolvorgänge und zugehörige Organisationsdaten,
- neu angelegte Übergaben und Kalendertermine sowie Änderungen an Mängeln,
- die Selbstmeldung „Ich habe bezahlt“ der Kaffeekasse (Betrag, Zahlungsweg, optionale Notiz),
- Ergebnisse von Checklisten-Läufen je Prüfpunkt (Status, Messwerte, Begründungen, Notiz) und der gemeinsame Zwischenstand einer Checkliste (seit 1.2),
- Lesebestätigungen für Dienstanweisungen; der Server speichert dazu Person, Version und Zeitpunkt, keine IP-Adresse und keinen Browser (seit 1.2),
- Häkchen an Tages-, Wochen- und Monatsaufgaben; der Server speichert dazu Person und Zeitpunkt und zeigt der Wache, wer abgehakt hat (seit 1.4),
- der Gelesen-Status persönlicher Hinweise, sobald die App einen Hinweis angezeigt hat,
- ausdrücklich vom Nutzer ausgewählte oder aufgenommene Mängelfotos,
- eigene Kontodaten, wenn der Nutzer sie unter „Mein Konto“ ändert: Vorname, Nachname, E-Mail-Adresse, Profilbild und Passwort; die App speichert davon weder Passwort noch E-Mail-Adresse oder Bild dauerhaft (seit 1.3),
- Bilder und Videos im Chat, sofern der Betreiber sie freigegeben hat und der Nutzer sie ausdrücklich sendet; sie sind Ende-zu-Ende verschlüsselt (seit 1.3, Einzelheiten in Abschnitt 4).

Welche Daten der Server anschließend speichert, wie lange sie gespeichert werden und wer darauf zugreifen darf, legt der jeweilige Serverbetreiber fest.

### Update-Prüfung der Android-App von app.katschko.de (seit 1.3)

Nur die Android-App, die von `app.katschko.de` geladen wurde, fragt dort beim Start höchstens einmal in 24 Stunden sowie auf Knopfdruck nach einer neuen Version und lädt ein Update, wenn Sie es bestätigen. Der Server erhält dabei technisch bedingt die IP-Adresse, den Zeitpunkt, die abgerufene Adresse und die Kennung „Staffeta (Android)“. Installierte Version, Konto, Wachenserver und Gerätekennung werden nicht übertragen. Die automatische Prüfung lässt sich im Konto-Bereich der App abschalten. Die Apps aus Google Play und dem App Store enthalten diese Funktion nicht.

## 4. Kamera und Fotos

Die Kamera wird für fünf getrennte Funktionen verwendet:

1. **QR-Servereinrichtung:** Kamerabilder werden zur QR-Erkennung verarbeitet und von der App nicht als Foto gespeichert oder an den Entwickler übertragen.
2. **Mängeldokumentation:** Nur wenn der Nutzer ausdrücklich ein Foto aufnimmt oder aus der Fotomediathek auswählt, wird dieses Bild an den eingerichteten Staffeta-Server übertragen. „Mangel mit Foto“ öffnet dafür direkt die Kamera; Bilder über 5 MiB verkleinert die App vor dem Versand auf dem Gerät.
3. **QR-Code an Fahrzeug oder Gerät (seit 1.2):** Kamerabilder werden nur zur Erkennung des QR-Codes verarbeitet, um den Bezug eines Mangels vorzuwählen; es wird kein Foto gespeichert oder übertragen.
4. **Bilder und Videos im Chat (seit 1.3):** Wachenchat, private Unterhaltungen und Gruppen können Bilder und Videos bis 30 Sekunden enthalten, wenn der Betreiber das für die Wache einschaltet. Die App verwendet nur, was der Nutzer ausdrücklich aufnimmt oder auswählt; das Mikrofon nimmt nur den Ton eines selbst aufgenommenen Videos auf.
5. **Profilbild (seit 1.3):** Nur wenn der Nutzer unter „Mein Konto“ ein Foto aufnimmt oder auswählt, wird es an den eingerichteten Staffeta-Server übertragen und ist dort für das Team der Wache sichtbar. Die App verkleinert es vorher und entfernt Aufnahmeort und Kameradaten (EXIF). Der Nutzer kann es jederzeit entfernen.

### Nachrichten und Chat-Schlüssel

- **Nicht lesbar für Betreiber und Admins:** Der Server speichert Nachrichten nur verschlüsselt. Aus Datenbank und Backups ist der Inhalt nicht lesbar, solange die Passphrase stark und geheim ist.
- **Sichtbar für den Betreiber:** wer wem wann schreibt, Gruppennamen und Mitglieder sowie die Größe von Nachrichten und Dateien. Seit 1.4 außerdem, auf welche Nachricht jemand antwortet, bis zu welcher Nachricht jemand eine Unterhaltung geöffnet hat und wen jemand blockiert. Andere Mitglieder sehen weder den Lesestand noch eine Sperre.
- **Melden (seit 1.4):** Wer eine Nachricht meldet, übermittelt ihren Text unverschlüsselt an den Server, dazu wer sie wann geschrieben hat, den Grund und den eigenen Namen. Andere Nachrichten und Dateien gehen nicht mit. Die App zeigt den Text vorher an. Lesen können ihn die Admins der eigenen Wache und, wer den Server betreibt. Der Server löscht erledigte Meldungen nach 30 Tagen, alle nach 180 Tagen.
- **Löschen (seit 1.4):** Von einer gelöschten eigenen Nachricht entfernt der Server Inhalt und Datei für alle. In Backups des Betreibers bleibt beides verschlüsselt erhalten, bis diese ablaufen.
- **Auf dem Gerät (seit 1.3):** Die App merkt sich je Konto und Server die Konto-IDs und Sicherheitsnummern der Kollegen und wer in einer Unterhaltung mitliest, um geänderte Schlüssel zu erkennen. Namen, Texte und Schlüssel stehen dort nicht. Diese Angaben bleiben beim Abmelden erhalten.
- **Gespeicherter Verlauf (seit 1.4):** Damit Unterhaltungen sofort erscheinen, liegen je Unterhaltung höchstens die neuesten 80 Nachrichten so verschlüsselt im privaten Cache der App, wie der Server sie liefert, dazu Name, Zeitpunkt und Größe. Lesbar werden sie erst nach dem Entsperren des Chats. Kontoseite („Offline-Daten löschen“), Abmelden und Wachenwechsel löschen sie.
- **Wartende Nachrichten (seit 1.4):** Ohne Verbindung geschriebene Nachrichten liegen mit dem eigenen Chat-Schlüssel verschlüsselt im sicheren Speicher des Betriebssystems, bis sie gesendet oder verworfen sind. Abmelden löscht sie.
- **Fingerabdruck oder Gesicht (seit 1.4, freiwillig):** Eingeschaltet liegt der private Chat-Schlüssel im Schlüsselspeicher des Geräts. Er wird nur nach erfolgreicher Biometrie freigegeben und ist verloren, wenn sich die hinterlegten Fingerabdrücke oder das Gesicht ändern. Die App erhält keine biometrischen Daten. Abmelden löscht ihn.
- **Hintergrundbild (seit 1.4):** Die Auswahl bleibt auf dem Gerät. Eigene Bilder lassen sich nicht verwenden.
- **Verlust:** Ohne die Passphrase sind alte Nachrichten verloren. Niemand kann sie wiederherstellen.
- **Schutz der Passphrase (seit 1.4):** Der private Chat-Schlüssel liegt auf dem Server, verschlüsselt mit einem Schlüssel, den die App mit Argon2id aus der Passphrase berechnet. Ältere Umschläge mit PBKDF2 ersetzt die App beim nächsten Entsperren mit der Passphrase, wenn der Server es unterstützt; in Backups des Betreibers bleiben sie, bis diese ablaufen. Die Passphrase verlässt das Gerät nicht.

### Bilder und Videos im Chat (seit 1.3)

- **Auf dem Gerät:** Die App schreibt jede Datei vor dem Senden kleiner neu. Aufnahmeort und Kameradaten (EXIF) werden dabei entfernt.
- **Verschlüsselung:** Jede Datei wird mit einem eigenen Schlüssel auf dem Gerät verschlüsselt (AES-256-GCM). Den Schlüssel enthält nur die Ende-zu-Ende verschlüsselte Nachricht. Der Server kann den Inhalt nicht lesen; er kennt aber absendende Person, Unterhaltung, Zeitpunkt und Dateigröße.
- **Aufbewahrung:** Der Server löscht die Dateien nach der vom Betreiber eingestellten Frist (Voreinstellung 30 Tage). In Datensicherungen des Betreibers bleiben die verschlüsselten Dateien, bis die Sicherung abläuft.
- **Beim Empfang:** Bilder lädt die App beim Öffnen des Chats, Videos erst nach dem Antippen. Entschlüsselte Bilder bleiben im Arbeitsspeicher. Ein Video liegt nur beim Ansehen als Datei im privaten Cache der App und wird beim Schließen, beim Abmelden und beim nächsten App-Start gelöscht. Nichts davon gelangt in den Offline-Cache oder in die Fotomediathek.
- **Grenze:** Wer eine Datei empfängt, kann den Bildschirm abfotografieren oder einen Screenshot machen.

Die App weist darauf hin, keine Patienten-, Einsatz- oder vergleichbaren sensiblen Fachdaten zu fotografieren, zu filmen oder zu senden.

## 5. Standort

Wenn die Standortberechtigung erteilt wird, verwendet Staffeta nur einen ungefähren Standort, um Sonnenaufgang und Sonnenuntergang für das lokale Erscheinungsbild zu berechnen. Dieser Standort wird nach aktuellem App-Konzept **nicht an den Staffeta-Server, den App-Entwickler oder Werbedienste übertragen**. Wird die Berechtigung verweigert, verwendet die App das Systemdesign als Fallback.

### Benachrichtigungen

Mit erteilter Benachrichtigungsberechtigung erinnert die App die Besatzung, wenn ein Fahrzeug nach der Desinfektion freigegeben werden kann. Die Erinnerung wird **lokal auf dem Gerät** geplant; Grundlage sind nur Funkrufname, Sperrzeit und ein kurzer Hinweistext vom eigenen Staffeta-Server. Seit 1.2 zeigt die App außerdem persönliche Hinweise des Servers zu Fristen (auch die Wochenübersicht), Lesefristen von Dienstanweisungen, fehlenden MPG-Einweisungen und – nur für Master-Admins – technische Hinweise als lokale Benachrichtigung und im Posteingang „Hinweise“. Hinweise, deren Text eine Person nennen kann (fehlende MPG-Einweisung), erscheinen als Benachrichtigung – also womöglich auf dem Sperrbildschirm – nur mit Titel und einem neutralen Text; den vollständigen Text zeigt erst der Posteingang in der App. Ohne Berechtigung erscheint der Hinweis nur in der App bzw. im Web.

**Push (seit 1.3):** Ist der Schalter „Benachrichtigungen“ im Konto an, die Berechtigung erteilt und Push vom Betreiber eingerichtet, holt die App ein Geräte-Token von Google (Android, Firebase Cloud Messaging) oder Apple (iOS, APNs) und hinterlegt es mit der Plattform beim eigenen Staffeta-Server. Der Server schickt Meldungen über ein Relay des App-Herausgebers an Google bzw. Apple. Relay, Google und Apple verarbeiten dabei das Token, Titel und Text der Meldung, die Adresse der Seite in der App und den Zeitpunkt. Meldungen über Chatnachrichten nennen weder Absender noch Inhalt. Das Relay speichert keine Meldungen. Unter Android verarbeitet Google für das Token außerdem eine Installationskennung und technische Angaben zu App und Gerät. Beim Abmelden oder Abschalten löscht die App das Token und meldet es beim Server ab. Ohne Erlaubnis entsteht kein Token. An Werbedienste geht nichts.

## 6. Werbung, Tracking und Analyse

Staffeta enthält nach aktuellem Stand:

- keine Werbung,
- kein Werbe-SDK,
- kein Nutzer-Tracking,
- kein Profiling für Werbung,
- kein externes Analytics-/Crash-Tracking-SDK.

Die App kann technische Fehler des verbundenen Servers anzeigen, sendet aber nicht automatisch Telemetrie an den App-Entwickler.

## 7. Konten und Löschung

Die mobile App erstellt selbst keine zentralen Entwicklerkonten. Benutzerkonten werden auf dem jeweils eingerichteten Staffeta-Server verwaltet. Anfragen auf Auskunft, Berichtigung oder Löschung serverseitiger Daten sind daher an den Betreiber des betreffenden Servers zu richten.

Beim Abmelden oder Wechsel des Servers entfernt die App das lokale App-Token sowie den zugehörigen Offline-Cache, den gespeicherten Chat-Verlauf, wartende Nachrichten, den Chat-Schlüssel hinter der Biometrie und die entschlüsselten Dateien aus dem Chat und sperrt die entschlüsselte Schlüsselidentität für Nachrichten. Erkennt der Server die Sitzung nicht mehr an (HTTP 401 oder 403 „Kein aktiver Wachenzugang“), meldet die App ebenso zentral ab. Eine Deinstallation entfernt die App-Daten entsprechend den Mechanismen des Betriebssystems.

## 8. Transport- und Zugriffsschutz

Produktive Serververbindungen müssen HTTPS verwenden. Die App trennt Offline-Caches nach Server und Token und verwendet die sicheren Schlüssel-/Credential-Speicher von iOS und Android. Betreiber eines Staffeta-Servers sind zusätzlich für TLS, Benutzerverwaltung, Backups, Updates und ihre eigene Datenschutzkonfiguration verantwortlich.

## 9. Drittanbieter-Komponenten

Die App basiert auf Flutter und nutzt Open-Source-Pakete für unter anderem HTTPS-Kommunikation, Secure Storage, QR-Erkennung, Kamera-/Fotoauswahl, Konnektivitätsstatus, lokale Benachrichtigungen und optionalen Standortzugriff. Unter Android kommt Firebase Cloud Messaging für Push hinzu, ohne Google Analytics; unter iOS ist kein Firebase enthalten. Die App integriert keine Werbe- oder Marketing-SDKs. Änderungen an Abhängigkeiten werden im Repository und in der automatisierten Dependency-Security-Prüfung nachvollzogen.

## 10. Kinder und öffentliche soziale Funktionen

Staffeta richtet sich an Organisationen und deren autorisierte Nutzer und nicht speziell an Kinder. Es gibt keine öffentliche Social-Networking-, Chat-, Dating- oder frei zugängliche User-Generated-Content-Plattform; der Chat ist nur für Mitglieder der eigenen Wache. Inhalte eines Staffeta-Servers sind organisationsbezogen und zugriffsgeschützt.

## 11. Änderungen

Wenn sich Datenverarbeitung, Berechtigungen oder integrierte Dienste wesentlich ändern, muss diese Erklärung zusammen mit den App-Store-/Play-Store-Datenschutzangaben aktualisiert werden.

## 12. Verantwortlicher und Kontakt

Verantwortlich für die App und das Push-Relay:

Michael Katschko, Große Str. 49, 49201 Dissen am Teutoburger Wald, Deutschland, E-Mail: michael@katschko.de

Zuständige Aufsichtsbehörde: Der Landesbeauftragte für den Datenschutz Niedersachsen. Es bestehen die Rechte aus Art. 15 bis 21 und Art. 77 DSGVO.

Rechtsgrundlagen: Push beruht auf Einwilligung (Art. 6 Abs. 1 lit. a DSGVO), die Update-Prüfung auf berechtigtem Interesse (Art. 6 Abs. 1 lit. f DSGVO).

Die veröffentlichte Fassung steht unter https://app.katschko.de/staffeta/datenschutz/. Fragen zu Daten auf einem konkreten Staffeta-Server sind an den Betreiber dieses Servers zu richten.

---

# English summary

Staffeta is an open-source client for self-hosted Staffeta servers. It does not provide a central developer-operated cloud service and is not an official government, patient-record, dispatch, alarm or ePCR application.

The app stores the selected server address locally and protects app tokens and the token/server-scoped offline read cache using operating-system secure storage. The offline read cache holds only the user's own membership, checklists (items with id, required flag, unit and limits, but never the station's shared saved progress) and the handover list without free text, for at most 24 hours; there is no offline cache for the master admin, treasurer and auditor roles, and it is read only after the session has been confirmed online. Signing out or changing servers removes the token, cache and decrypted chat files and locks the decrypted messaging identity; HTTP 401 or 403 "no active station access" signs the app out centrally.

It sends authentication and operational station data only to the server explicitly configured by the user. Since 1.1 this includes newly created handovers and calendar entries, defect edits, the coffee fund "I have paid" self-report (amount, payment method, optional note) and the read status of personal notices. Since 1.2 it also includes checklist results per item and saved progress (status, measured values, reasons, note) and read confirmations for work instructions (the server stores person, version and time). Since 1.4 it also includes ticks on station tasks (the server stores person and time and shows the name to the station). A password used for token exchange is not persistently stored by the app. Local notifications (for example when a vehicle can be released after disinfection) are scheduled on the device.

Push messages (since 1.3) are used only if the switch in the account section is on, permission is granted and the operator has set up push. The app then obtains a device token from Google (Firebase Cloud Messaging, Android) or Apple (APNs, iOS) and registers it with the user's Staffeta server. Messages travel through a relay run by the app publisher to Google or Apple, which process the token, the title and text, the in-app address and the time. Notifications about chat messages name neither sender nor content. Signing out or turning the switch off deletes the token. Firebase Analytics is not included.

Only the Android app downloaded from app.katschko.de asks that site for a new version, at most once every 24 hours at start and when requested, and downloads an update after confirmation. For technical reasons the server receives the IP address, time, requested address and the identifier "Staffeta (Android)"; the installed version, account, station server and device identifiers are not sent. The automatic check can be switched off in the account section. The Google Play and App Store versions do not contain this function (since 1.3).

Camera frames used for QR setup or for the QR code on a vehicle or device are processed for scanning and are not uploaded as photos. A defect photo is transmitted only when the user explicitly captures or selects one. The same applies to the profile picture (since 1.3), which the app shrinks and strips of location and camera data first; colleagues at the station can see it and the user can remove it. Name, e-mail address and password changed under "My account" (since 1.3) are sent only to the user's server; the app does not store the password, e-mail address or picture permanently.

The server stores chat messages only in encrypted form. Operators and admins cannot read their content from the database or backups as long as the passphrase is strong and secret; they can still see who writes to whom and when, group names and members, and sizes. Since 1.3 the app remembers, per account and server, the account IDs and safety numbers of colleagues on the device to detect changed keys. Without the passphrase, old messages are lost. The private chat key is stored on the server, encrypted with a key the app derives from the passphrase using Argon2id (since 1.4; PBKDF2 before that and with older servers). The passphrase never leaves the device.

Since 1.4 the server also knows which message someone replies to, how far someone has opened a conversation and whom someone has blocked; other members see neither. Reporting a message sends its text unencrypted to the server, together with its author and time, the reason and the reporter's name, but no other message and no file. The app shows the text beforehand. The admins of the user's own station, and whoever runs the server, can read it. The server deletes closed reports after 30 days and all reports after 180 days. Deleting an own message removes its content and file for everyone; encrypted copies stay in the operator's backups until those expire. The choice of a chat background stays on the device.

Photos and videos in chat (since 1.3) are available only if the operator enables them for the station, and are sent only when the user explicitly captures or selects them. The microphone is used only for the sound of a video the user records. The app shrinks each file on the device, removes the location and camera data, and encrypts it with its own key (AES-256-GCM), which only the end-to-end encrypted message contains. The server cannot read the content but knows the sender, conversation, time and file size. It deletes the files after the period set by the operator (30 days by default); encrypted copies stay in the operator's backups until those expire. Decrypted images are kept in memory only. A video exists as a file in the app's private cache only while it is being watched and is deleted on closing, on signing out and at the next app start. Nothing is written to the offline cache or the photo library.

Approximate location, when permitted, is used locally for sunrise/sunset theme calculation and is not transmitted under the current app design.

The app contains no advertising, advertising SDK, cross-app tracking or external analytics/crash-tracking SDK. Account and server-side data deletion are controlled by the operator of the selected self-hosted server. Signing out or changing servers removes the associated local token and offline cache.

Controller for the app and the push relay: Michael Katschko, Große Str. 49, 49201 Dissen am Teutoburger Wald, Germany, michael@katschko.de. Published version: https://app.katschko.de/en/staffeta/privacy/
