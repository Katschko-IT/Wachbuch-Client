import 'package:flutter/material.dart';
import 'package:url_launcher/link.dart';
import 'package:wachbuch_mobile/api/api_cache.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/theme/design_tokens.dart';
import 'package:wachbuch_mobile/ui/offline_cache_card.dart';

const _privacyPolicyUri =
    'https://app.katschko.de/staffeta/datenschutz/';
const _supportUri =
    'https://github.com/Katschko-IT/Wachbuch-Client/'
    'blob/main/docs/SUPPORT.md';

/// Store-facing privacy information that remains reachable before login.
///
/// The canonical, versioned policy lives in docs/PRIVACY-POLICY.md. This
/// screen intentionally contains the operational essentials and a real public
/// privacy-policy link so the store disclosure does not depend on a WebView.
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({
    super.key,
    this.apiCache,
    this.api,
  });

  final ApiCache? apiCache;
  final WachbuchApi? api;

  @override
  Widget build(BuildContext context) {
    final german = Localizations.localeOf(context).languageCode == 'de';
    final policy = german ? _de : _en;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(policy.title)),
      body: SafeArea(
        child: SelectionArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              Text(
                policy.intro,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 20),
              for (final section in policy.sections) ...[
                Text(
                  section.title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(section.body),
                const SizedBox(height: 18),
              ],
              Text(
                german ? 'Offline-Daten' : 'Offline data',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              OfflineCacheCard(
                apiCache: apiCache ?? api?.cache,
              ),
              const SizedBox(height: 18),
              Material(
                color: scheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(WachbuchTokens.radiusMd),
                child: Padding(
                  padding: const EdgeInsets.all(WachbuchTokens.space4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        policy.canonicalTitle,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const SelectableText(_privacyPolicyUri),
                      const SizedBox(height: 8),
                      Link(
                        uri: Uri.parse(_privacyPolicyUri),
                        target: LinkTarget.blank,
                        builder: (context, followLink) => OutlinedButton.icon(
                          key: const Key('open-privacy-policy'),
                          onPressed: followLink,
                          icon: const Icon(Icons.open_in_new),
                          label: Text(policy.openPolicy),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        policy.supportTitle,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const SelectableText(_supportUri),
                      const SizedBox(height: 8),
                      Link(
                        uri: Uri.parse(_supportUri),
                        target: LinkTarget.blank,
                        builder: (context, followLink) => TextButton.icon(
                          key: const Key('open-support-page'),
                          onPressed: followLink,
                          icon: const Icon(Icons.support_agent_outlined),
                          label: Text(policy.openSupport),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PolicyCopy {
  const _PolicyCopy({
    required this.title,
    required this.intro,
    required this.sections,
    required this.canonicalTitle,
    required this.supportTitle,
    required this.openPolicy,
    required this.openSupport,
  });

  final String title;
  final String intro;
  final List<_PolicySection> sections;
  final String canonicalTitle;
  final String supportTitle;
  final String openPolicy;
  final String openSupport;
}

class _PolicySection {
  const _PolicySection(this.title, this.body);

  final String title;
  final String body;
}

const _de = _PolicyCopy(
  title: 'Datenschutz',
  intro:
      'Staffeta ist ein Open-Source-Client für selbst gehostete '
      'Staffeta-Server. Die App betreibt keine zentrale Staffeta-Cloud und ist '
      'keine offizielle Behörden-, Notruf-, Einsatzleit-, Patientenakten- oder '
      'ePCR-App.',
  sections: [
    _PolicySection(
      'Lokale Daten',
      'Die App speichert die ausgewählte Serveradresse lokal. App-Token und '
          'der Offline-Lesecache werden über den sicheren Speicher des '
          'Betriebssystems geschützt. Der Offline-Lesecache enthält nur die '
          'eigene Mitgliedschaft, Checklisten (Prüfpunkte mit Pflicht, Einheit '
          'und Grenzwerten, ohne den Zwischenstand der Wache) und die '
          'Übergabeliste ohne Freitext, höchstens 24 Stunden lang. Für Master-Admin, Kassenwart '
          'und Auditor gibt es keinen Offline-Cache. Gelesen wird er erst, '
          'nachdem die Sitzung online bestätigt wurde; ein Kaltstart ohne Netz '
          'zeigt keine Wachendaten.',
    ),
    _PolicySection(
      'Abmelden und ungültige Sitzung',
      'Beim Abmelden oder Serverwechsel entfernt die App Token und '
          'Offline-Cache und sperrt den entschlüsselten Schlüssel für '
          'Nachrichten. Erkennt der Server die Sitzung nicht mehr an (abgelaufen, '
          'widerrufen oder kein aktiver Wachenzugang), meldet die App ebenso ab.',
    ),
    _PolicySection(
      'Verbindung zum selbst gehosteten Server',
      'Anmeldung und Organisationsdaten wie Übergaben, Checklisten, Mängel, '
          'Geräte-/Fahrzeugstatus und Inventar werden nur an den Server '
          'übertragen, den du selbst eingerichtet hast. Das gilt auch für '
          'neu angelegte Übergaben und Termine, Änderungen an Mängeln, die '
          'Meldung „Ich habe bezahlt“ der Kaffeekasse (Betrag, Zahlungsweg, '
          'Notiz), Ergebnisse von Checklisten-Läufen und Zwischenständen '
          '(Status, Messwerte, Begründungen, Notiz), Lesebestätigungen für '
          'Dienstanweisungen (der Server speichert Person, Version und '
          'Zeitpunkt) und den Gelesen-Status persönlicher Hinweise. Ein Passwort '
          'für den Token-Austausch wird von der App nicht dauerhaft '
          'gespeichert.',
    ),
    _PolicySection(
      'Benachrichtigungen',
      'Mit deiner Erlaubnis plant die App lokale Benachrichtigungen, zum '
          'Beispiel wenn ein Fahrzeug nach der Desinfektion freigegeben werden '
          'kann, und zeigt bekannte persönliche Hinweise deines Servers an '
          '(etwa Fristen, Wochenübersicht und Lesefristen). Optional meldet '
          'die App bei aktiviertem Schalter „Benachrichtigungen“ Plattform '
          'und Geräte-Token an deinen Server. Er schickt Meldungen '
          'über ein Relay an Google (Android) oder Apple (iOS). Meldungen über '
          'Chatnachrichten nennen weder Absender noch Inhalt; Google und Apple '
          'erfahren aber, dass und wann dein Gerät eine Meldung bekommt. '
          'Abmelden oder Abschalten entfernt die Registrierung wieder.',
    ),
    _PolicySection(
      'Updates (nur Android-App von app.katschko.de)',
      'Diese Variante fragt bei app.katschko.de höchstens einmal in 24 Stunden '
          'nach einer neuen Version und lädt sie nach deiner Bestätigung. Dabei '
          'fallen IP-Adresse, Zeitpunkt und die Kennung „Staffeta (Android)“ an, '
          'aber weder Konto noch Wachenserver noch Gerätekennung. Die '
          'automatische Prüfung lässt sich im Konto-Bereich abschalten.',
    ),
    _PolicySection(
      'Kamera und Fotos',
      'Beim QR-Scan werden Kameraframes nur zur Erkennung der Serveradresse '
          'oder des QR-Codes an einem Fahrzeug oder Gerät verarbeitet und nicht '
          'als Foto hochgeladen. Ein Mängelfoto wird nur '
          'übertragen, wenn du es ausdrücklich aufnimmst oder aus der '
          'Fotomediathek auswählst. Patienten- oder Einsatzdaten gehören nicht '
          'in Mängelfotos.',
    ),
    _PolicySection(
      'Nachrichten und Chat-Schlüssel',
      'Betreiber und Admins können den Inhalt deiner Nachrichten aus Datenbank '
          'und Backups nicht lesen, solange deine Passphrase stark und geheim '
          'ist. Sichtbar bleibt, wer wem wann schreibt, wer in welcher Gruppe '
          'ist, wie die Gruppe heißt und wie groß Nachrichten sind. Die App '
          'merkt sich auf dem Gerät je Konto und Server die Konto-IDs und '
          'Sicherheitsnummern deiner Kollegen, um geänderte Schlüssel zu '
          'erkennen. Die neuesten Nachrichten und noch nicht gesendete liegen '
          'verschlüsselt auf dem Gerät. Schaltest du Fingerabdruck oder '
          'Gesicht ein, liegt auch dein Chat-Schlüssel dort, geschützt durch '
          'die Biometrie des Geräts. Abmelden löscht das alles. '
          'Vergisst du die Passphrase, sind alte Nachrichten '
          'verloren.',
    ),
    _PolicySection(
      'Bilder und Videos im Chat',
      'Sie gibt es nur, wenn der Betreiber sie für deine Wache einschaltet. '
          'Gesendet wird nur, was du ausdrücklich aufnimmst oder auswählst; das '
          'Mikrofon nimmt nur den Ton deines Videos auf. Die App verkleinert die '
          'Datei auf deinem Gerät, entfernt Aufnahmeort und Kameradaten und '
          'verschlüsselt sie Ende zu Ende. Der Server kann den Inhalt nicht '
          'lesen, kennt aber Absender, Unterhaltung, Zeitpunkt und Größe. Er '
          'löscht die Datei nach der Frist des Betreibers (Voreinstellung 30 '
          'Tage). Entschlüsselte Bilder bleiben im Arbeitsspeicher, ein Video '
          'liegt nur beim Ansehen im privaten Cache der App. Nichts davon '
          'gelangt in den Offline-Cache oder die Fotomediathek. Patienten- und '
          'Einsatzaufnahmen gehören nicht in den Chat.',
    ),
    _PolicySection(
      'Standort',
      'Ein optionaler ungefährer Standort wird ausschließlich lokal zur '
          'Berechnung von Sonnenaufgang und Sonnenuntergang für das '
          'Tag-/Nacht-Design verwendet und nach aktuellem App-Konzept nicht '
          'übertragen.',
    ),
    _PolicySection(
      'Werbung und Tracking',
      'Die App enthält keine Werbung, kein Werbe-SDK, kein Cross-App-Tracking '
          'und kein externes Analytics-/Crash-Tracking-SDK.',
    ),
    _PolicySection(
      'Konten und Löschung',
      'Benutzerkonten und serverseitige Daten werden vom Betreiber des '
          'verbundenen Staffeta-Servers verwaltet. Auskunfts-, Berichtigungs- '
          'oder Löschanfragen zu diesen Daten sind an diesen Betreiber zu '
          'richten.',
    ),
  ],
  canonicalTitle: 'Vollständige Datenschutzerklärung',
  supportTitle: 'Support / Kontakt zur App',
  openPolicy: 'Datenschutzerklärung öffnen',
  openSupport: 'Support-Seite öffnen',
);

const _en = _PolicyCopy(
  title: 'Privacy',
  intro:
      'Staffeta is an open-source client for self-hosted Staffeta servers. '
      'The app does not operate a central Staffeta cloud and is not an official '
      'government, emergency-calling, dispatch, patient-record or ePCR app.',
  sections: [
    _PolicySection(
      'Local data',
      'The selected server address is stored locally. App tokens and the '
          'offline read cache are protected using operating system secure '
          'storage. The offline read cache holds only your own membership, '
          'checklists (items with required flag, unit and limits, without the '
          "station's saved progress) and the handover list without free text, "
          'for at most 24 hours. There is no offline cache for master admins, treasurers '
          'and auditors. It is read only after the session has been confirmed '
          'online; a cold start without network shows no station data.',
    ),
    _PolicySection(
      'Signing out and invalid sessions',
      'Signing out or changing servers removes the token and offline cache '
          'and locks the decrypted key for messages. If the server no longer '
          'accepts the session (expired, revoked or no active station access), '
          'the app signs out as well.',
    ),
    _PolicySection(
      'Self-hosted server connection',
      'Authentication and organisational data such as handovers, checklists, '
          'defects, asset/vehicle status and inventory are sent only to the '
          'server you configured. This includes newly created handovers and '
          'calendar entries, defect edits, the coffee fund "I have paid" report '
          '(amount, payment method, note), checklist results and saved progress '
          '(status, measured values, reasons, note), read confirmations for '
          'work instructions (the server stores person, version and time) and '
          'the read status of personal notices. A password used for token exchange is not persistently '
          'stored by the app.',
    ),
    _PolicySection(
      'Notifications',
      'With your permission the app schedules local notifications, for '
          'example when a vehicle can be released after disinfection, and '
          'shows known personal notices from your server (such as deadlines, '
          'the weekly overview and reading deadlines). When the “Notifications” '
          'switch is enabled, the app registers the platform and '
          'device token with your server. It sends notifications through a '
          'relay to Google (Android) or Apple (iOS). Notifications about chat '
          'messages name neither sender nor content, but Google and Apple learn '
          'that and when your device receives one. Signing out or turning the '
          'switch off removes the registration.',
    ),
    _PolicySection(
      'Updates (only the Android app from app.katschko.de)',
      'This variant asks app.katschko.de at most once every 24 hours for a new '
          'version and downloads it after you confirm. This reveals the IP '
          'address, time and the identifier “Staffeta (Android)”, but neither '
          'account nor station server nor device identifiers. The automatic '
          'check can be switched off in the account section.',
    ),
    _PolicySection(
      'Camera and photos',
      'QR camera frames are processed only to recognise the server address or '
          'the QR code on a vehicle or device and are not uploaded as photos. A defect photo is transmitted only when '
          'you explicitly capture or select one. Patient or incident data '
          'should never be included in defect photos.',
    ),
    _PolicySection(
      'Messages and chat keys',
      'Operators and admins cannot read the content of your messages from the '
          'database or backups as long as your passphrase is strong and '
          'secret. Still visible: who writes to whom and when, who is in which '
          'group, the group name and the size of messages. For each account '
          'and server, the app remembers the account IDs and safety numbers of '
          'your colleagues on the device to detect changed keys. The newest '
          'messages and those not sent yet are stored encrypted on the device. '
          'If you turn on fingerprint or face unlock, your chat key is stored '
          "there too, protected by the device's biometrics. Signing out deletes "
          'all of this. If you forget '
          'the passphrase, old messages are lost.',
    ),
    _PolicySection(
      'Photos and videos in chat',
      'They are available only if the operator enables them for your station. '
          'Only what you explicitly capture or select is sent; the microphone '
          'records only the sound of your video. The app shrinks the file on '
          'your device, removes the location and camera data and encrypts it '
          'end to end. The server cannot read the content but knows the sender, '
          'conversation, time and size. It deletes the file after the period '
          'set by the operator (30 days by default). Decrypted images stay in '
          'memory, a video is kept in the private cache of the app only while '
          'you watch it. Nothing is written to the offline cache or the photo '
          'library. Recordings of patients or incidents do not belong in the '
          'chat.',
    ),
    _PolicySection(
      'Location',
      'Optional approximate location is used locally only to calculate sunrise '
          'and sunset for the day/night theme and is not transmitted under the '
          'current app design.',
    ),
    _PolicySection(
      'Advertising and tracking',
      'The app contains no advertising, advertising SDK, cross-app tracking '
          'or external analytics/crash-tracking SDK.',
    ),
    _PolicySection(
      'Accounts and deletion',
      'User accounts and server-side data are managed by the operator of the '
          'Staffeta server you connect to. Requests to access, correct or '
          'delete that data must be directed to that server operator.',
    ),
  ],
  canonicalTitle: 'Full privacy policy',
  supportTitle: 'App support / contact',
  openPolicy: 'Open privacy policy',
  openSupport: 'Open support page',
);
