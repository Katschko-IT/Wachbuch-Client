// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appName => 'Staffeta';

  @override
  String errorSemanticsLabel(String message) {
    return 'Fehler: $message';
  }

  @override
  String get commonCancel => 'Abbrechen';

  @override
  String get commonSwitch => 'Wechseln';

  @override
  String get commonSave => 'Speichern';

  @override
  String get commonClose => 'Schließen';

  @override
  String get commonRetry => 'Erneut versuchen';

  @override
  String get noticeSessionExpired =>
      'Deine Anmeldung ist abgelaufen. Bitte erneut anmelden.';

  @override
  String get noticeSessionEnded => 'Sitzung beendet. Bitte erneut anmelden.';

  @override
  String get serverSwitchTitle => 'Server wechseln?';

  @override
  String serverSwitchMessage(String url) {
    return 'Ein Link möchte die App auf\n$url\numstellen. Die aktuelle Anmeldung wird dabei beendet.';
  }

  @override
  String get linkConfirmTitle => 'Mit diesem Server verbinden?';

  @override
  String get linkConfirmMessage =>
      'Ein Link möchte Staffeta mit diesem Server verbinden:';

  @override
  String get linkConfirmLogout => 'Du wirst dabei auf diesem Gerät abgemeldet.';

  @override
  String get linkConfirmPairing =>
      'Danach bist du mit dem Konto aus dem Kopplungscode angemeldet.';

  @override
  String get linkConfirmHint =>
      'Bestätige nur, wenn der Link oder QR-Code von deiner Wache stammt.';

  @override
  String get linkConfirmAction => 'Verbinden';

  @override
  String get linkPinRejectedTitle => 'Link nicht übernommen';

  @override
  String linkPinRejectedMessage(String server) {
    return 'Der Link enthält einen anderen Zertifikats-Fingerabdruck für $server als bisher. Aus Sicherheitsgründen ändert Staffeta ihn nicht über einen Link. Wurde das Zertifikat erneuert, richte den Server in der App neu ein und scanne dort den QR-Code deiner Wache.';
  }

  @override
  String get pairingFailedTitle => 'Kopplung fehlgeschlagen';

  @override
  String pairingFailedMessage(String error) {
    return '$error Bitte am Wachenterminal einen neuen QR-Code erzeugen.';
  }

  @override
  String get navOverview => 'Übersicht';

  @override
  String get navHandovers => 'Übergaben';

  @override
  String get navAccount => 'Konto';

  @override
  String get refreshTooltip => 'Aktualisieren';

  @override
  String get stationFallback => 'Staffeta';

  @override
  String get sessionExpiredError => 'Anmeldung abgelaufen oder widerrufen.';

  @override
  String get overviewActiveHandovers => 'Aktive Übergaben';

  @override
  String get metricOpen => 'offen';

  @override
  String get metricInProgress => 'in Bearbeitung';

  @override
  String get metricUrgent => 'dringend';

  @override
  String get overviewModulesTitle => 'Module dieser Wache';

  @override
  String get overviewModulesHint =>
      'Deine Wache und die verfügbaren Module werden automatisch aus deinem Benutzerkonto geladen.';

  @override
  String get moduleCalendarTitle => 'Kalender';

  @override
  String get moduleCalendarSubtitle => 'Wachentermine und Dienste';

  @override
  String get moduleCoffeeTitle => 'Kaffeekasse';

  @override
  String get moduleCoffeeSubtitle => 'Kassenstand und Buchungen';

  @override
  String get moduleChecklistsTitle => 'Checklisten';

  @override
  String get moduleChecklistsSubtitle => 'Punkte abhaken und abschließen';

  @override
  String get moduleDefectsTitle => 'Mängel';

  @override
  String get moduleDefectsSubtitle => 'Offene Punkte mit Owner und Frist';

  @override
  String get moduleAssetsTitle => 'Geräte';

  @override
  String get moduleAssetsSubtitle => 'Fahrzeug- und Gerätestatus der Wache';

  @override
  String get moduleReportsTitle => 'Auswertung';

  @override
  String get moduleReportsSubtitle =>
      'Mängel, Fälligkeiten und Einsatzklar-Quote';

  @override
  String get quickAccessTitle => 'Schnellzugriff';

  @override
  String get defectsTitle => 'Mängel';

  @override
  String get defectsHint =>
      'Offene Punkte aus dem Wachalltag — Status und Zuständigkeit nachvollziehbar halten.';

  @override
  String get defectsEmpty => 'Keine Mängel für diesen Filter.';

  @override
  String get defectAdd => 'Mangel anlegen';

  @override
  String get defectCreateTitle => 'Neuen Mangel anlegen';

  @override
  String get defectTitleLabel => 'Titel';

  @override
  String get defectDescriptionLabel => 'Beschreibung';

  @override
  String get defectCategoryLabel => 'Kategorie';

  @override
  String get defectPriorityLabel => 'Priorität';

  @override
  String get defectAssetLabel => 'Bezug';

  @override
  String get defectOwnerLabel => 'Zuständig';

  @override
  String get defectOwnerSelf => 'Mir zuordnen';

  @override
  String get defectDueLabel => 'Frist';

  @override
  String get defectSetStatus => 'Status setzen';

  @override
  String get defectStatusWaiting => 'Wartend';

  @override
  String get defectCreateFailed => 'Mangel konnte nicht angelegt werden.';

  @override
  String get defectPhotosTitle => 'Fotos';

  @override
  String get defectPhotosHint =>
      'Nur Zustandsbilder des Mangels. Keine Patienten- oder Einsatzdaten fotografieren.';

  @override
  String get defectPhotosEmpty => 'Noch keine Fotos.';

  @override
  String get defectAddPhoto => 'Foto hinzufügen';

  @override
  String get defectTakePhoto => 'Kamera';

  @override
  String get defectChoosePhoto => 'Fotomediathek';

  @override
  String get defectPhotoUploadFailed => 'Foto konnte nicht hochgeladen werden.';

  @override
  String get defectPhotoTooLarge => 'Das Bild darf maximal 5 MiB groß sein.';

  @override
  String get defectPhotoUploaded => 'Foto wurde hochgeladen.';

  @override
  String get assetsBoardTitle => 'Fahrzeug- & Gerätestatus';

  @override
  String get assetsScreenTitle => 'Geräte & Status';

  @override
  String get assetsEmpty => 'Keine Geräte oder Pools verfügbar.';

  @override
  String get assetStatusReady => 'Einsatzklar';

  @override
  String get assetStatusLimited => 'Eingeschränkt';

  @override
  String get assetStatusDisinfection => 'Desinfektion';

  @override
  String get assetStatusWorkshop => 'Werkstatt';

  @override
  String get assetStatusOutOfService => 'Außer Dienst';

  @override
  String get assetStatusOob => 'Außer Betrieb';

  @override
  String get assetStatusUnknown => 'Status unbekannt';

  @override
  String get inventoryTitle => 'Schlüssel & Pools';

  @override
  String get inventoryHint =>
      'Checkout / Checkin für Pool-Geräte und Schlüssel.';

  @override
  String get inventoryAvailable => 'Verfügbar';

  @override
  String get inventoryHolderLabel => 'Bei';

  @override
  String get inventoryCheckout => 'Ausgeben';

  @override
  String get inventoryCheckin => 'Zurückgeben';

  @override
  String get checklistIntervalDaily => 'Täglich';

  @override
  String get checklistIntervalWeekly => 'Wöchentlich';

  @override
  String get checklistIntervalMonthly => 'Monatlich';

  @override
  String get checklistDueToday => 'Fällig heute';

  @override
  String get checklistOverdue => 'Überfällig';

  @override
  String get checklistDueSection => 'Fällig heute / überfällig';

  @override
  String get reportsTitle => 'Auswertung';

  @override
  String get reportsHint =>
      'Leichte Stationsübersicht ohne individuelle Leistungsbewertung.';

  @override
  String get reportsOpenDefects => 'Offene Mängel';

  @override
  String get reportsOverdueDefects => 'Mängel überfällig';

  @override
  String get reportsOverdueChecks => 'Checks überfällig';

  @override
  String get reportsAssetReady => 'Assets einsatzklar';

  @override
  String get reportsInventoryOut => 'Pools ausgegeben';

  @override
  String get reportsUnacked => 'Unquittierte Übergaben';

  @override
  String get reportsOldestOpen => 'Ältester offener Mangel';

  @override
  String get reportsDays => 'Tage';

  @override
  String get reportsPrivacyHint =>
      'Diese Auswertung dient der Stationsorganisation, nicht zur Leistungsbewertung einzelner Beschäftigter.';

  @override
  String get handoverAckButton => 'Übernommen';

  @override
  String get handoverAckDone => 'Von dir quittiert';

  @override
  String get handoverAckListTitle => 'Quittierungen';

  @override
  String get handoverAckEmpty => 'Noch nicht quittiert.';

  @override
  String get handoverAckFailed => 'Quittierung fehlgeschlagen.';

  @override
  String get handoverSearchHint => 'Übergaben durchsuchen';

  @override
  String get handoverSearchClear => 'Suche löschen';

  @override
  String get filterStatus => 'Status';

  @override
  String get filterPriority => 'Priorität';

  @override
  String handoversCount(int count, int total) {
    return '$count von $total Übergaben';
  }

  @override
  String filterSectionLabel(String title) {
    return '$title filtern';
  }

  @override
  String get handoversNoneActive => 'Keine aktiven Übergaben.';

  @override
  String get handoversNoneForFilter => 'Keine Übergaben für diese Filter.';

  @override
  String get handoverUntitled => 'ohne Titel';

  @override
  String get handoverFallback => 'Übergabe';

  @override
  String handoverOpenSemantics(String title) {
    return 'Übergabe $title öffnen';
  }

  @override
  String get detailsLoadFailed => 'Details konnten nicht geladen werden.';

  @override
  String get detailsNoFurtherInfo => 'Keine weiteren Angaben.';

  @override
  String detailsUpdatedAt(String timestamp) {
    return 'Aktualisiert $timestamp';
  }

  @override
  String detailsVersion(String version) {
    return 'Version $version';
  }

  @override
  String get accountLoggedInAs => 'Angemeldet als';

  @override
  String get accountServer => 'Server';

  @override
  String get accountLicense => 'Lizenz';

  @override
  String get accountLicenseValue => 'AGPL-3.0-or-later · Quellcode offen';

  @override
  String get accountRefreshProfile => 'Profil aktualisieren';

  @override
  String get accountLogout => 'Abmelden';

  @override
  String get accountChangeServer => 'Anderen Server einrichten';

  @override
  String get accountPrivacy => 'Datenschutz';

  @override
  String get accountMine => 'Mein Konto';

  @override
  String get accountMineDemo => 'In der Demo nicht verfügbar.';

  @override
  String get accountMineOffline => 'Nur mit Verbindung zum Server.';

  @override
  String get accountMineOfflineBody =>
      'Ohne Verbindung zum Server lässt sich dein Konto nicht ändern.';

  @override
  String get accountMineUnsupported =>
      'Dein Server unterstützt das Ändern des Kontos in der App noch nicht. Im Browser geht es schon jetzt.';

  @override
  String get accountMineReadOnly =>
      'Diese Anmeldung darf dein Konto nur anzeigen. Melde dich in der App einmal ab und wieder an, dann kannst du es hier ändern. Gemeinsam genutzte Konten lassen sich nicht ändern.';

  @override
  String get accountMineLoadFailed => 'Dein Konto konnte nicht geladen werden.';

  @override
  String get accountMineOpenWeb => 'Konto im Browser öffnen';

  @override
  String accountMineUsername(String username) {
    return 'Benutzername: $username';
  }

  @override
  String get accountPicture => 'Profilbild';

  @override
  String get accountPictureHint =>
      'Dein Bild ist für dein Team sichtbar. Die App verkleinert es vor dem Senden und entfernt Aufnahmeort und Kameradaten.';

  @override
  String get accountPictureNone => 'Kein Profilbild';

  @override
  String get accountPictureTake => 'Foto aufnehmen';

  @override
  String get accountPictureChoose => 'Aus der Mediathek wählen';

  @override
  String get accountPictureRemove => 'Bild entfernen';

  @override
  String get accountPictureRemoveConfirm => 'Profilbild wirklich entfernen?';

  @override
  String get accountPictureSaved => 'Profilbild gespeichert.';

  @override
  String get accountPictureRemoved => 'Profilbild entfernt.';

  @override
  String get accountPictureUnsupported =>
      'Dieses Bildformat lässt sich nicht verwenden.';

  @override
  String get accountDetails => 'Persönliche Angaben';

  @override
  String get accountFirstName => 'Vorname';

  @override
  String get accountLastName => 'Nachname';

  @override
  String get accountEmail => 'E-Mail';

  @override
  String get accountEmailHint =>
      'An diese Adresse geht das Einmalpasswort bei „Passwort vergessen?“.';

  @override
  String get accountEmailNeedsPassword =>
      'Eine andere E-Mail-Adresse verlangt dein aktuelles Passwort.';

  @override
  String get accountSave => 'Speichern';

  @override
  String get accountSaved => 'Angaben gespeichert.';

  @override
  String get accountNoConnection =>
      'Keine Verbindung zum Server. Bitte erneut versuchen.';

  @override
  String get accountPassword => 'Passwort';

  @override
  String get accountPasswordHint =>
      'Nach der Änderung sind alle anderen Geräte und Browser abgemeldet. Diese App bleibt angemeldet.';

  @override
  String get accountPasswordUnavailable =>
      'Für dieses Konto ist kein Passwort eingerichtet.';

  @override
  String get accountPasswordChange => 'Passwort ändern';

  @override
  String get accountPasswordCurrent => 'Aktuelles Passwort';

  @override
  String get accountPasswordNew => 'Neues Passwort';

  @override
  String get accountPasswordRepeat => 'Neues Passwort wiederholen';

  @override
  String get accountPasswordRules =>
      'Mindestens 8 Zeichen, nicht nur Ziffern, kein häufig benutztes Passwort und nicht dein Name oder deine E-Mail-Adresse.';

  @override
  String get accountPasswordNewRequired => 'Bitte ein neues Passwort eingeben.';

  @override
  String get accountPasswordCurrentRequired =>
      'Bitte das aktuelle Passwort eingeben.';

  @override
  String get accountPasswordMismatch =>
      'Die beiden neuen Passwörter stimmen nicht überein.';

  @override
  String get accountPasswordChanged =>
      'Passwort geändert. Alle anderen Geräte sind abgemeldet.';

  @override
  String get accountPasswordUnclear =>
      'Keine Antwort vom Server. Es ist unklar, ob das Passwort geändert wurde. Prüfe die Verbindung und versuche es erneut. Wird das aktuelle Passwort dann abgelehnt, gilt schon das neue.';

  @override
  String get accountPasswordSignInTitle => 'Bitte neu anmelden';

  @override
  String get accountPasswordSignInBody =>
      'Dein Passwort ist geändert. Der Server hat dabei auch diese App abgemeldet. Melde dich mit dem neuen Passwort wieder an.';

  @override
  String get accountPasswordSignIn => 'Zur Anmeldung';

  @override
  String get accountTwoFactor => 'Zwei-Faktor-Anmeldung';

  @override
  String get accountTwoFactorOn => 'Eingeschaltet';

  @override
  String get accountTwoFactorOff => 'Ausgeschaltet';

  @override
  String get accountTwoFactorUnavailable =>
      'Auf diesem Server nicht eingeschaltet.';

  @override
  String get accountTwoFactorApp => 'Authenticator-App';

  @override
  String accountTwoFactorPasskeys(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Passkeys',
      one: '$count Passkey',
    );
    return '$_temp0';
  }

  @override
  String get accountTwoFactorRequired =>
      'Deine Wache verlangt einen zweiten Faktor.';

  @override
  String get accountTwoFactorWhy =>
      'Ändern geht nur im Browser, und du meldest dich dort selbst an. So kann niemand mit einem verlorenen Handy deinen zweiten Faktor abschalten.';

  @override
  String get accountTwoFactorManage => 'Im Browser verwalten';

  @override
  String get offlineCacheTitle => 'Offline-Daten';

  @override
  String get offlineCacheEmpty => 'Keine Offline-Daten gespeichert';

  @override
  String offlineCacheStatus(String age) {
    return 'Zwischengespeicherte Offline-Daten (Stand: $age)';
  }

  @override
  String get offlineCacheClear => 'Offline-Daten löschen';

  @override
  String get offlineCacheCleared => 'Offline-Daten wurden gelöscht.';

  @override
  String get offlineBannerTitle => 'Keine Verbindung';

  @override
  String get offlineBannerRetry => 'Erneut';

  @override
  String get kalenderTitle => 'Kalender';

  @override
  String get kalenderEmpty => 'Keine anstehenden Termine.';

  @override
  String get kalenderEmptyTitle => 'Keine Termine';

  @override
  String get kalenderEntryFallback => 'Termin';

  @override
  String get kalenderTimeTbd => 'Zeit folgt';

  @override
  String get kalenderAllDay => 'Ganztägig';

  @override
  String get kaffeekasseTitle => 'Kaffeekasse';

  @override
  String get kaffeekasseBalanceLabel => 'Aktueller Kassenstand';

  @override
  String get kaffeekasseNegative =>
      'Die Kasse ist im Minus – bitte nachzahlen.';

  @override
  String get kaffeekasseLastTransactions => 'Letzte Buchungen';

  @override
  String get kaffeekasseEmptyLedger => 'Noch keine Buchungen.';

  @override
  String get kaffeekasseEmptyLedgerTitle => 'Keine Buchungen';

  @override
  String get kaffeekasseEntryFallback => 'Buchung';

  @override
  String get checklistenTitle => 'Checklisten';

  @override
  String get checklistenEmpty => 'Keine Checklisten verfügbar.';

  @override
  String get checklistenEmptyTitle => 'Keine Checklisten';

  @override
  String get checklistFallback => 'Checkliste';

  @override
  String get checklistNoItems => 'Keine Punkte.';

  @override
  String get checklistCompleteButton => 'Checkliste abschließen';

  @override
  String get checklistItemFallback => 'Punkt';

  @override
  String checklistCompletedAt(String timestamp) {
    return 'Abgeschlossen $timestamp';
  }

  @override
  String get loginAppBarTitle => 'Anmelden';

  @override
  String get loginChangeServer => 'Server ändern';

  @override
  String get loginHeading => 'Anmeldung';

  @override
  String get loginTokenLabel => 'App-Token (wb_…)';

  @override
  String get loginTokenHelper =>
      'Aus dem Web unter /konto/api/ – nötig bei MFA';

  @override
  String get loginTokenRequired => 'Token erforderlich';

  @override
  String get loginUsername => 'Benutzername';

  @override
  String get loginUsernameRequired => 'Benutzername erforderlich';

  @override
  String get loginPassword => 'Passwort';

  @override
  String get loginPasswordRequired => 'Passwort erforderlich';

  @override
  String get loginForgotPassword => 'Passwort vergessen?';

  @override
  String get loginShow => 'Anzeigen';

  @override
  String get loginHide => 'Verbergen';

  @override
  String get loginSubmit => 'Anmelden';

  @override
  String get loginUseCredentials => 'Mit Benutzername und Passwort';

  @override
  String get loginUseToken => 'Stattdessen App-Token nutzen';

  @override
  String get loginTokenPasteHint =>
      'Bitte App-Token einfügen (aus /konto/api/).';

  @override
  String get loginMfaHint =>
      'Bei Zwei-Faktor: App-Token im Web unter Mein Konto → App-Tokens erzeugen.';

  @override
  String get loginInvalidInput => 'Ungültige Eingabe.';

  @override
  String get setupServerAddressTitle => 'Server-Adresse deiner Wache';

  @override
  String get setupHint =>
      'Gib die Adresse ein oder scanne den QR-Code aus dem Web.';

  @override
  String get setupAddressLabel => 'Adresse';

  @override
  String get setupAddressHint => 'https://wache.example.org';

  @override
  String get setupScanQr => 'QR-Code scannen';

  @override
  String get setupAddressRequired => 'Adresse eingeben';

  @override
  String get setupAddressInvalid => 'Ungültige Adresse';

  @override
  String get setupConfirm => 'Bestätigen';

  @override
  String get setupFooter =>
      'Play-Store-Client: Verbindung nur zu deinem selbst gehosteten Server. Produktion: HTTPS erforderlich.';

  @override
  String get setupDemoButton => 'Demo-Modus ausprobieren';

  @override
  String get setupDemoTitle => 'Demo-Modus wählen';

  @override
  String get setupDemoSubtitle =>
      'Lokale Musterdaten ohne Server — für Rettungsdienst, Feuerwehr, FFW oder Polizei.';

  @override
  String get setupDemoRettungsdienst => 'Rettungsdienst';

  @override
  String get setupDemoRettungsdienstHint =>
      'Schichtübergabe & Material auf der Rettungswache';

  @override
  String get setupDemoFeuerwehr => 'Feuerwehr';

  @override
  String get setupDemoFeuerwehrHint =>
      'Gerätehaus, Fahrzeuge und Dienstübergabe';

  @override
  String get setupDemoFfw => 'Freiwillige Feuerwehr';

  @override
  String get setupDemoFfwHint =>
      'Gerätehaus, Fahrzeuge und ehrenamtlicher Wachalltag';

  @override
  String get setupDemoPolizei => 'Polizei';

  @override
  String get setupDemoPolizeiHint => 'Wachalltag, Material und Dienstgruppe';

  @override
  String get demoBannerLabel => 'Demo-Modus';

  @override
  String get demoBannerRettungsdienst => 'Rettungsdienst';

  @override
  String get demoBannerFeuerwehr => 'Feuerwehr';

  @override
  String get demoBannerFfw => 'Freiwillige Feuerwehr';

  @override
  String get demoBannerPolizei => 'Polizei';

  @override
  String get qrScanTitle => 'Server-QR scannen';

  @override
  String get qrScanCameraHint =>
      'Die Kamera wird hier nur zum Lesen der Server-Adresse genutzt. Es werden dabei keine Fotos gespeichert oder hochgeladen.';

  @override
  String get qrScanInvalid => 'Kein gültiger Staffeta-Server-QR.';

  @override
  String get qrScanWebHint =>
      'QR aus dem Staffeta-Web unter Mein Konto → App-Tokens';

  @override
  String get qrCameraDialogTitle => 'Kamera für QR-Code';

  @override
  String get qrCameraDialogMessage =>
      'Staffeta benötigt die Kamera hier ausschließlich, um den QR-Code mit der Server-Adresse deiner Wache zu scannen. Ohne Kamera kannst du die Adresse auch manuell eingeben.';

  @override
  String get qrCameraContinue => 'Weiter';

  @override
  String get qrCameraDeniedTitle => 'Kamera nicht freigegeben';

  @override
  String get qrCameraDeniedMessage =>
      'Ohne Kamerazugriff kannst du den QR nicht scannen. Gib die Server-Adresse manuell ein oder aktiviere die Kamera in den Systemeinstellungen.';

  @override
  String get qrCameraOk => 'OK';

  @override
  String get qrCameraSettings => 'Einstellungen';

  @override
  String get handoverStatusOpen => 'Offen';

  @override
  String get handoverStatusInProgress => 'In Bearbeitung';

  @override
  String get handoverStatusDone => 'Erledigt';

  @override
  String get handoverPriorityNormal => 'Normal';

  @override
  String get handoverPriorityImportant => 'Wichtig';

  @override
  String get handoverPriorityUrgent => 'Dringend';

  @override
  String get handoverCategoryStation => 'Wache';

  @override
  String get handoverCategoryVehicle => 'Fahrzeugstatus';

  @override
  String get handoverCategoryMaterial => 'Material';

  @override
  String get handoverCategoryTask => 'Offene Aufgabe';

  @override
  String get handoverCategorySafety => 'Sicherheit/Mangel';

  @override
  String get handoverEnumUnknown => 'Nicht angegeben';

  @override
  String get chatTitle => 'Wachenchat';

  @override
  String get chatSubtitle => 'Ende-zu-Ende verschlüsselt';

  @override
  String get chatSetupTitle => 'Chat-Schlüssel einrichten';

  @override
  String get chatSetupHint =>
      'Lege eine Passphrase fest. Sie schützt deinen privaten Schlüssel und wird nie an den Server übertragen. Ohne sie sind deine Nachrichten verloren, niemand kann sie zurücksetzen.';

  @override
  String get chatSetupAction => 'Schlüssel erstellen';

  @override
  String get chatUnlockTitle => 'Chat entsperren';

  @override
  String get chatUnlockHint =>
      'Gib deine Passphrase ein, um verschlüsselte Nachrichten zu lesen und zu schreiben.';

  @override
  String get chatUnlockAction => 'Entsperren';

  @override
  String get chatPassphrase => 'Passphrase';

  @override
  String get chatWrongPassphrase =>
      'Falsche Passphrase oder beschädigter Schlüssel.';

  @override
  String get chatUpdateApp =>
      'Bitte die App aktualisieren. Diese Version kann deinen Chat-Schlüssel nicht öffnen.';

  @override
  String get chatComposeHint => 'Kurze Nachricht an die Wache …';

  @override
  String get chatSend => 'Senden';

  @override
  String get chatEmpty => 'Noch keine Nachrichten.';

  @override
  String get chatUnreadable =>
      'Nachricht nicht lesbar (kein Schlüssel für dich).';

  @override
  String get chatLoadError => 'Chat konnte nicht geladen werden.';

  @override
  String get chatMe => 'Ich';

  @override
  String get chatSendFailed =>
      'Die Nachricht konnte nicht verschlüsselt werden und wurde nicht gesendet.';

  @override
  String chatKeyChanged(String names) {
    return 'Der bestätigte Schlüssel von $names hat sich geändert. Es wird nichts gesendet, bis du die neue Nummer persönlich oder am Telefon verglichen hast.';
  }

  @override
  String chatKeySkipped(String names) {
    return 'Ungültiger Schlüssel, erhält keine Nachrichten: $names';
  }

  @override
  String get chatAttach => 'Bild oder Video senden';

  @override
  String get chatMediaHintTitle => 'Keine Patienten- oder Einsatzfotos';

  @override
  String get chatMediaHintBody =>
      'Sende nur Bilder und Videos aus dem Wachalltag. Patienten, Einsatzstellen, Einsatzunterlagen und fremde Kennzeichen gehören nicht in den Chat.\n\nDie App verkleinert und verschlüsselt die Datei auf deinem Gerät und entfernt den Aufnahmeort. Nach der Frist deiner Wache löscht der Server sie.';

  @override
  String get chatMediaHintAccept => 'Verstanden';

  @override
  String get chatMediaTakePhoto => 'Foto aufnehmen';

  @override
  String get chatMediaRecordVideo => 'Video aufnehmen (höchstens 30 Sekunden)';

  @override
  String get chatMediaLibrary => 'Aus der Mediathek wählen';

  @override
  String get chatMediaPreviewTitle => 'Vorschau';

  @override
  String get chatMediaPreparing => 'Datei wird verkleinert …';

  @override
  String get chatMediaCaption => 'Beschreibung (optional)';

  @override
  String chatMediaSize(String size) {
    return 'Größe: $size';
  }

  @override
  String get chatMediaShortened =>
      'Gesendet werden nur die ersten 30 Sekunden.';

  @override
  String get chatMediaSending => 'Datei wird verschlüsselt und gesendet …';

  @override
  String get chatMediaImage => 'Bild';

  @override
  String get chatMediaVideo => 'Video';

  @override
  String chatMediaPlay(String duration) {
    return 'Video abspielen ($duration)';
  }

  @override
  String get chatMediaPause => 'Video anhalten';

  @override
  String get chatMediaExpired => 'Datei abgelaufen';

  @override
  String get chatMediaUnavailable => 'Datei nicht verfügbar';

  @override
  String get chatMediaInvalid =>
      'Die Datei hat die Prüfung nicht bestanden und wird nicht angezeigt.';

  @override
  String get chatMediaLoadFailed =>
      'Datei konnte nicht geladen werden. Zum Wiederholen tippen.';

  @override
  String get chatMediaPlayFailed => 'Das Video lässt sich nicht abspielen.';

  @override
  String get chatMediaErrorUnavailable =>
      'Kamera oder Mediathek ist nicht verfügbar. Prüfe die Berechtigung in den Einstellungen.';

  @override
  String get chatMediaErrorUnsupported =>
      'Dieses Format lässt sich nicht senden.';

  @override
  String get chatMediaErrorTooLarge =>
      'Die Datei ist auch verkleinert noch zu groß.';

  @override
  String get chatMediaErrorFailed =>
      'Die Datei konnte nicht verkleinert werden.';

  @override
  String get groupsTitle => 'Gruppen';

  @override
  String get groupsSubtitle => 'Gruppen-Chats (Ende-zu-Ende)';

  @override
  String get groupsEmpty => 'Noch keine Gruppen.';

  @override
  String get groupsCreate => 'Gruppe erstellen';

  @override
  String get groupName => 'Gruppenname';

  @override
  String get groupMembers => 'Mitglieder';

  @override
  String get groupCreateAction => 'Erstellen';

  @override
  String get groupSelectMembers => 'Mitglieder auswählen';

  @override
  String get groupNoColleagues =>
      'Keine Kolleginnen und Kollegen mit Schlüsseln verfügbar.';

  @override
  String get privateChatsTitle => 'Einzelchats';

  @override
  String get privateChatsSubtitle =>
      'Unter vier Augen, Ende-zu-Ende verschlüsselt';

  @override
  String get privateChatsEmpty => 'Noch keine Einzelchats.';

  @override
  String get privateChatsEmptyHint =>
      'Starte einen neuen Chat mit einer Kollegin oder einem Kollegen.';

  @override
  String get privateChatNew => 'Neuer Chat';

  @override
  String privateChatLastActivity(String time) {
    return 'Zuletzt aktiv: $time';
  }

  @override
  String get privateChatPick => 'Mit wem möchtest du schreiben?';

  @override
  String get privateChatNoColleagues =>
      'Auf deiner Wache ist sonst niemand für Nachrichten freigeschaltet.';

  @override
  String get privateChatPickNoKey =>
      'Hat noch keinen Chat-Schlüssel eingerichtet';

  @override
  String get privateChatPickInvalidKey => 'Chat-Schlüssel ist ungültig';

  @override
  String get privateChatComposeHint => 'Nachricht schreiben …';

  @override
  String privateChatNoKey(String name) {
    return '$name hat keinen Chat-Schlüssel. Es wird nichts gesendet, bis der Schlüssel eingerichtet ist.';
  }

  @override
  String get privateChatOwnKeyMismatch =>
      'Dein Schlüssel auf dem Server passt nicht zu deinem entsperrten Schlüssel. Es wird nichts gesendet. Hast du ihn selbst ersetzt, melde dich ab und wieder an und entsperre den Chat neu. Sonst ändere dein Passwort und sage deinen Kollegen Bescheid.';

  @override
  String get privateChatParticipantsInvalid =>
      'Der Server nennt andere Beteiligte als erwartet. Es wird nichts gesendet.';

  @override
  String get pinboardTitle => 'Pinnwand';

  @override
  String get pinboardSubtitle => 'Aushänge und Hinweise für die Wache';

  @override
  String get pinboardEmpty => 'Noch keine Aushänge an der Pinnwand.';

  @override
  String get pinboardCreate => 'Aushang anlegen';

  @override
  String get pinboardFieldTitle => 'Titel';

  @override
  String get pinboardFieldBody => 'Text';

  @override
  String get pinboardCategory => 'Art';

  @override
  String get pinboardPinned => 'Angepinnt';

  @override
  String get pinboardSave => 'Speichern';

  @override
  String get pinboardCancel => 'Abbrechen';

  @override
  String get pinboardCategoryInfo => 'Info';

  @override
  String get pinboardCategoryImportant => 'Wichtig';

  @override
  String get pinboardCategoryEvent => 'Termin/Hinweis';

  @override
  String get pinboardLoadError => 'Pinnwand konnte nicht geladen werden.';

  @override
  String get pinboardCreated => 'Aushang wurde angelegt.';

  @override
  String get updateTitleAvailable => 'Neue Version verfügbar';

  @override
  String get updateTitleRequired => 'Wichtiges Update erforderlich';

  @override
  String updateCurrentVersion(Object version) {
    return 'Aktuelle Version: $version';
  }

  @override
  String updateNewVersion(Object version) {
    return 'Neue Version: $version';
  }

  @override
  String updateReleasedAt(Object date) {
    return 'Veröffentlicht am: $date';
  }

  @override
  String get updateWhatsNew => 'Was gibt es Neues?';

  @override
  String get updateRequiredNotice =>
      'Dieses Update ist erforderlich, um die App weiter nutzen zu können.';

  @override
  String get updateForceExplanation =>
      'Um die App weiter nutzen zu können, musst du auf die neueste Version updaten.';

  @override
  String updateRequiredVersion(Object version) {
    return 'Erforderliche Version: $version';
  }

  @override
  String get updateLater => 'Später erinnern';

  @override
  String get updateSkipVersion => 'Version überspringen';

  @override
  String get updateOpenFailedTitle => 'Browser lässt sich nicht öffnen';

  @override
  String get updateOpenFailedMessage =>
      'Öffne diese Adresse selbst im Browser:';

  @override
  String get updateRequiredByServer =>
      'Der Server deiner Wache verlangt eine neuere Version der App. Installiert wird nur von app.katschko.de.';

  @override
  String get updateClose => 'Schließen';

  @override
  String get updateDownload => 'Update herunterladen';

  @override
  String get updateNow => 'Jetzt updaten';

  @override
  String updateVersionEntry(Object version) {
    return 'Version $version';
  }

  @override
  String chatKeyChangedSeen(String name) {
    return 'Der Schlüssel von $name hat sich geändert. Vielleicht ein neues Gerät, vielleicht liest jemand anderes mit. Vergleicht die Nummer persönlich oder am Telefon. Bis zu deiner Entscheidung wird nichts gesendet.';
  }

  @override
  String get chatKeyCompared => 'Nummer verglichen, bestätigen';

  @override
  String get chatKeyUseAnyway => 'Ohne Vergleich verwenden';

  @override
  String chatKeyReplaced(String names) {
    return 'Ersetzter Schlüssel, noch nicht verglichen: $names';
  }

  @override
  String chatNewPeople(String names) {
    return 'Neu dabei: $names. Neue Nachrichten sind auch für diese Person lesbar.';
  }

  @override
  String get chatNewPeopleSeen => 'Gesehen, weiterschreiben';

  @override
  String get chatCheckFirst =>
      'Nicht gesendet. Bitte zuerst den Hinweis prüfen.';

  @override
  String get chatOwnKeyChanged =>
      'Achtung: Auf dem Server liegt nicht mehr der Schlüssel, den du zuletzt auf diesem Gerät benutzt hast. Hast du ihn nicht selbst ersetzt, ändere dein Passwort, sage deinen Kollegen Bescheid und schreib nichts Vertrauliches.';

  @override
  String chatRecipients(String names) {
    return 'Geht an: $names';
  }

  @override
  String chatRecipientsMore(String names, int count) {
    return 'Geht an: $names und $count weitere';
  }

  @override
  String chatKeyNotCompared(String names) {
    return 'Sicherheitsnummer noch nicht verglichen: $names. Erst nach dem Vergleich ist sicher, dass niemand sonst mitliest.';
  }

  @override
  String get chatPassphraseWeak =>
      'Deine Passphrase ist kurz oder leicht zu erraten. Wer die Datenbank hat, könnte sie durchprobieren und deine Nachrichten lesen. Ändere sie oben rechts unter „Schlüssel verifizieren“.';

  @override
  String get chatRecipientsNone => 'Niemand außer dir kann das lesen.';

  @override
  String get chatReadableByServer => 'Unverschlüsselt: für den Server lesbar';

  @override
  String get chatPrivacyTitle => 'Wer kann was lesen?';

  @override
  String get chatPrivacyContent =>
      'Der Inhalt deiner Nachrichten und Bilder ist verschlüsselt gespeichert. Wer den Server betreibt oder Admin ist, kann ihn aus der Datenbank und aus Backups nicht lesen, auch nicht mit einem zurückgesetzten Anmelde-Passwort. Das hängt an deiner Passphrase: Sie muss lang sein und darf niemandem bekannt sein. Ausnahme: Meldet jemand eine Nachricht, bekommen die Admins ihren Text.';

  @override
  String get chatPrivacyVisible =>
      'Sichtbar bleibt: wer wem wann schreibt, wer in welcher Gruppe ist, auf welche Nachricht jemand antwortet, wie die Gruppe heißt und wie groß Nachrichten und Dateien sind.';

  @override
  String get chatPrivacyApp =>
      'Im Browser kommt auch das Programm selbst vom Server. Wer den Server verändert, könnte dort beim nächsten Laden mitlesen. Für Vertrauliches ist deshalb diese installierte App der stärkere Weg.';

  @override
  String get chatPrivacyCompare =>
      'Vergleicht einmal eure Sicherheitsnummern. Nur so fällt auf, wenn der Server einen falschen Schlüssel unterschiebt.';

  @override
  String get chatPrivacyLost =>
      'Passphrase vergessen heißt: Alte Nachrichten sind verloren. Niemand kann sie wiederherstellen. Einen neuen Schlüssel erzeugst du im Browser unter Mein Konto → Chat-Schlüssel.';

  @override
  String get passphraseRules =>
      'Mindestens 14 Zeichen, kein bekannter Satz und nicht dein Name. Nimm nicht dein Anmelde-Passwort: Das bekommt der Server bei jeder Anmeldung zu sehen, die Passphrase nie. Schreib sie auf und bewahre sie sicher auf.';

  @override
  String get passphraseSuggest => 'Passphrase vorschlagen';

  @override
  String get passphraseShow => 'Passphrase anzeigen';

  @override
  String get passphraseHide => 'Passphrase verbergen';

  @override
  String get passphraseTooShort =>
      'Die Passphrase braucht mindestens 14 Zeichen.';

  @override
  String get passphraseHasName =>
      'Bitte nicht deinen Namen oder Benutzernamen verwenden.';

  @override
  String get passphraseCommon =>
      'Diese Passphrase ist zu leicht zu erraten. Nimm mehrere Wörter ohne Zusammenhang oder einen Vorschlag.';

  @override
  String get passphraseChange => 'Passphrase ändern';

  @override
  String get passphraseChangeHint =>
      'Dein Schlüssel bleibt derselbe, alte Nachrichten bleiben lesbar. Kollegen merken davon nichts.';

  @override
  String get passphraseOld => 'Bisherige Passphrase';

  @override
  String get passphraseNew => 'Neue Passphrase';

  @override
  String get passphraseLoginPassword => 'Anmelde-Passwort';

  @override
  String get passphraseLoginPasswordHint =>
      'Damit niemand mit deinem offenen Handy die Passphrase ändert.';

  @override
  String get passphraseChangeMissing => 'Bitte alle Felder ausfüllen.';

  @override
  String get passphraseChanging => 'Wird geändert …';

  @override
  String get passphraseChanged =>
      'Passphrase geändert. Alte Nachrichten bleiben lesbar.';

  @override
  String get passphraseChangeConflict =>
      'Dein Chat-Schlüssel wurde gerade anderswo geändert. Hier wurde nichts gespeichert. Versuche es noch einmal.';

  @override
  String get keyVerifyTitle => 'Schlüssel verifizieren';

  @override
  String get keyVerifyExplanation =>
      'Vergleiche die Sicherheitsnummern persönlich, am Telefon oder per QR-Scan. Stimmen sie überein, ist der Schlüssel echt. Die Nummer und der QR-Code sind in App und Browser gleich.';

  @override
  String get keyVerifyOwnKey => 'Dein Schlüssel';

  @override
  String get keyVerifyOwnTag => '(du)';

  @override
  String get keyVerifyVerifiedTag => 'verifiziert';

  @override
  String get keyVerifyScanAction => 'Per Scan verifizieren';

  @override
  String get keyVerifyScanTitle => 'Sicherheitsnummer scannen';

  @override
  String keyVerifyMatch(Object name) {
    return 'Die Sicherheitsnummer stimmt mit $name überein.';
  }

  @override
  String get keyVerifyNoMatch =>
      'Kein Mitglied mit dieser Sicherheitsnummer gefunden.';

  @override
  String get keyVerifyCopied => 'Sicherheitsnummer kopiert.';

  @override
  String get keyVerifyShowQr => 'QR-Code anzeigen';

  @override
  String get keyVerifyConfirmAction => 'Als verifiziert markieren';

  @override
  String get keyVerifyRevoke => 'Verifizierung zurückziehen';

  @override
  String keyVerifyReverified(Object name) {
    return 'Geänderter Schlüssel von $name erneut verifiziert.';
  }

  @override
  String get keyVerifyChangedTag => 'Schlüssel geändert!';

  @override
  String keyVerifyChangedWarning(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count verifizierte Schlüssel haben sich geändert',
      one: '$count verifizierter Schlüssel hat sich geändert',
    );
    return '$_temp0. Bitte persönlich erneut prüfen.';
  }

  @override
  String keyVerifyServerMismatch(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count vom Server gemeldete Sicherheitsnummern weichen vom Schlüssel ab',
      one:
          '$count vom Server gemeldete Sicherheitsnummer weicht vom Schlüssel ab',
    );
    return '$_temp0. Mögliche Server-Manipulation – nicht verifizieren.';
  }

  @override
  String get handoverCreate => 'Neue Übergabe';

  @override
  String get handoverCreateHeading => 'Übergabe anlegen';

  @override
  String get handoverFieldTitle => 'Titel';

  @override
  String get handoverFieldDetails => 'Was ist zu übergeben?';

  @override
  String get handoverFieldCategory => 'Bereich';

  @override
  String get handoverFieldPriority => 'Dringlichkeit';

  @override
  String get handoverTitleRequired => 'Bitte einen Titel eingeben.';

  @override
  String get handoverDetailsRequired =>
      'Bitte kurz beschreiben, worum es geht.';

  @override
  String get handoverSave => 'Übergabe speichern';

  @override
  String get handoverCreated => 'Übergabe gespeichert.';

  @override
  String get handoverCreateFailed =>
      'Übergabe konnte nicht gespeichert werden.';

  @override
  String get handoverStatusTitle => 'Status';

  @override
  String handoverStatusChanged(String status) {
    return 'Status: $status';
  }

  @override
  String get handoverStatusFailed => 'Status konnte nicht geändert werden.';

  @override
  String get kaffeekasseMyStatus => 'Mein Stand';

  @override
  String get kaffeekasseOpen => 'Offen';

  @override
  String get kaffeekasseCredit => 'Guthaben';

  @override
  String get kaffeekasseAllPaid => 'Alles bezahlt';

  @override
  String get kaffeekasseNotParticipant =>
      'Du bist (noch) nicht für den Monatsbeitrag eingetragen. Sprich bitte den Kassenwart an.';

  @override
  String get kaffeekasseMonthsTitle => 'Meine Monate';

  @override
  String get kaffeekasseMonthPaid => 'bezahlt';

  @override
  String kaffeekasseMonthOpen(String amount) {
    return 'offen $amount';
  }

  @override
  String get kaffeekasseMonthWaived => 'befreit';

  @override
  String get kaffeekasseIPaid => 'Ich habe bezahlt';

  @override
  String get kaffeekassePayHint =>
      'Wie das Kreuz in der Mappe: Trag ein, was du in die Kasse gelegt oder überwiesen hast.';

  @override
  String get kaffeekassePayMethod => 'Wie hast du bezahlt?';

  @override
  String get kaffeekasseMethodCash => 'Bar in die Kasse';

  @override
  String get kaffeekasseMethodTransfer => 'Überweisung';

  @override
  String get kaffeekasseAmount => 'Betrag';

  @override
  String get kaffeekasseAmountInvalid =>
      'Bitte einen Betrag zwischen 0,01 und 500 € eingeben.';

  @override
  String get kaffeekasseNote => 'Notiz (optional)';

  @override
  String get kaffeekassePaySubmit => 'Zahlung eintragen';

  @override
  String get kaffeekassePaid => 'Danke! Deine Zahlung ist eingetragen.';

  @override
  String get kaffeekassePayFailed => 'Zahlung konnte nicht eingetragen werden.';

  @override
  String get kaffeekasseTransferTitle => 'Überweisen';

  @override
  String get kaffeekasseRecipient => 'Empfänger';

  @override
  String get kaffeekasseIban => 'IBAN';

  @override
  String get kaffeekasseSuggested => 'Betrag';

  @override
  String get kaffeekasseReference => 'Verwendungszweck';

  @override
  String get kaffeekasseOpenPaypal => 'PayPal öffnen';

  @override
  String get kaffeekasseOpenWero => 'Wero öffnen';

  @override
  String get kalenderCreate => 'Termin anlegen';

  @override
  String get kalenderFieldTitle => 'Titel';

  @override
  String get kalenderFieldDescription => 'Beschreibung (optional)';

  @override
  String get kalenderFieldStart => 'Beginn';

  @override
  String get kalenderFieldEnd => 'Ende';

  @override
  String get kalenderTitleRequired => 'Bitte einen Titel eingeben.';

  @override
  String get kalenderEndBeforeStart =>
      'Das Ende darf nicht vor dem Beginn liegen.';

  @override
  String get kalenderSave => 'Termin speichern';

  @override
  String get kalenderCreated => 'Termin gespeichert.';

  @override
  String get kalenderCreateFailed => 'Termin konnte nicht gespeichert werden.';

  @override
  String get defectEdit => 'Bearbeiten';

  @override
  String get defectUpdated => 'Mangel aktualisiert.';

  @override
  String get defectUpdateFailed => 'Mangel konnte nicht aktualisiert werden.';

  @override
  String get defectDueClear => 'Frist entfernen';

  @override
  String get attachmentPreviewUnavailable => 'Vorschau nicht verfügbar';

  @override
  String attachmentFileInfo(String filename, String contentType) {
    return '$filename ($contentType)';
  }

  @override
  String get sessionInvalidNotice =>
      'Anmeldung abgelaufen oder widerrufen. Bitte erneut anmelden.';

  @override
  String get sessionNoMembershipNotice =>
      'Für dieses Konto gibt es keinen aktiven Wachenzugang. Bitte an die Wachenleitung wenden.';

  @override
  String get freeTextBoundaryHint =>
      'Keine Patienten- oder Einsatzdaten eintragen.';

  @override
  String get handoverNoAutoRetryHint =>
      'Wird einmal gesendet. Bei einem Fehler bitte die Liste prüfen, bevor du erneut sendest.';

  @override
  String get defectsShowDone => 'Erledigte anzeigen';

  @override
  String get defectsLoadMore => 'Mehr laden';

  @override
  String defectsShownOfTotal(int shown, int total) {
    return '$shown von $total Mängeln';
  }

  @override
  String get kaffeekasseBalanceStation => 'Kassenstand der Wache';

  @override
  String get kaffeekasseBalanceOwn => 'Mein Saldo';

  @override
  String get checklistRunStart => 'Prüfung starten';

  @override
  String get checklistRunResume => 'Zwischenstand fortsetzen';

  @override
  String get checklistRunAgain => 'Erneut prüfen';

  @override
  String checklistItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Prüfpunkte',
      one: '$count Prüfpunkt',
    );
    return '$_temp0';
  }

  @override
  String get checklistRequiredBadge => 'Pflicht';

  @override
  String checklistRequiredSemantics(String item) {
    return 'Pflichtpunkt: $item';
  }

  @override
  String checklistLimitsRange(String min, String max) {
    return 'Grenzwerte $min bis $max';
  }

  @override
  String checklistLimitsMin(String min) {
    return 'mindestens $min';
  }

  @override
  String checklistLimitsMax(String max) {
    return 'höchstens $max';
  }

  @override
  String get checklistValueLabel => 'Messwert';

  @override
  String get checklistValueOutOfLimits =>
      'Außerhalb der Grenzwerte: Beim Abschluss wird der Punkt „nicht in Ordnung“.';

  @override
  String get checklistStatusOk => 'In Ordnung';

  @override
  String get checklistStatusNotOk => 'Nicht in Ordnung';

  @override
  String get checklistStatusNa => 'Entfällt';

  @override
  String get checklistStatusOpen => 'nicht bewertet';

  @override
  String get checklistReasonRequiredLabel => 'Begründung (Pflicht)';

  @override
  String get checklistFindingLabel => 'Feststellung (optional)';

  @override
  String get checklistNoteLabel => 'Notiz zum Lauf (optional)';

  @override
  String get checklistSaveDraft => 'Zwischenstand speichern';

  @override
  String get checklistDraftSaved =>
      'Zwischenstand gespeichert. Die nächste Person kann fortsetzen.';

  @override
  String get checklistFinish => 'Abschließen';

  @override
  String checklistDraftInfo(String time, String name) {
    return 'Zwischenstand vom $time · $name';
  }

  @override
  String checklistDraftLoaded(String time, String name) {
    return 'Zwischenstand vom $time · $name geladen.';
  }

  @override
  String checklistDraftLoadFailed(String message) {
    return 'Zwischenstand konnte nicht geladen werden: $message';
  }

  @override
  String get checklistDraftShared =>
      'Der Zwischenstand gehört der Wache: Speichern ersetzt ihn für alle.';

  @override
  String get checklistDraftSaveBlocked =>
      '„Zwischenstand speichern“ geht erst, wenn der gespeicherte Zwischenstand geladen ist – sonst würde er ungesehen ersetzt.';

  @override
  String get checklistDraftReloadTitle => 'Zwischenstand laden?';

  @override
  String get checklistDraftReloadMessage =>
      'Ein gespeicherter Zwischenstand ersetzt deine bisherigen Eingaben in diesem Lauf.';

  @override
  String get checklistDraftReloadConfirm => 'Laden';

  @override
  String get checklistValidationFailed =>
      'Der Server hat den Lauf nicht angenommen. Deine Eingaben sind erhalten.';

  @override
  String get checklistRunDoneTitle => 'Checkliste abgeschlossen';

  @override
  String get checklistRunResultsTitle => 'Ergebnis wie gespeichert';

  @override
  String checklistRunDefectCreated(int id) {
    return 'Mangel #$id angelegt';
  }

  @override
  String checklistRunDefectLinked(int id) {
    return 'Mit offenem Mangel #$id verknüpft';
  }

  @override
  String get checklistRunOpenDefects => 'Mängel öffnen';

  @override
  String get checklistRunDone => 'Fertig';

  @override
  String get checklistDiscardTitle => 'Eingaben verwerfen?';

  @override
  String get checklistDiscardMessage =>
      'Nicht gespeicherte Eingaben gehen verloren. Mit „Zwischenstand speichern“ kann die nächste Person weitermachen.';

  @override
  String get checklistDiscardConfirm => 'Verwerfen';

  @override
  String get checklistContinueEditing => 'Weiter bearbeiten';

  @override
  String get checklistPaperBackfillMarker => 'Nachtrag vom Papierbogen';

  @override
  String get defectQuickTitle => 'Mangel melden';

  @override
  String defectQuickForAsset(String asset) {
    return 'Mangel melden: $asset';
  }

  @override
  String get defectQuickWithPhoto => 'Mangel mit Foto';

  @override
  String get defectQuickPhotoCamera => 'Foto aufnehmen';

  @override
  String get defectQuickPhotoGallery => 'Aus Mediathek';

  @override
  String get defectQuickPhotoRemove => 'Foto entfernen';

  @override
  String defectQuickPhotoReady(String size) {
    return 'Foto bereit ($size)';
  }

  @override
  String get defectQuickPhotoDownscaled =>
      'Das Foto wurde für den Versand verkleinert.';

  @override
  String get defectQuickPhotoUnsupported =>
      'Dieses Bildformat wird nicht unterstützt (JPEG, PNG oder WebP).';

  @override
  String get defectQuickPhotoUnavailable =>
      'Kamera oder Mediathek ist nicht verfügbar.';

  @override
  String get defectReferenceNone => 'Ohne Bezug';

  @override
  String get defectReferenceOther => 'Anderer Bezug (Freitext)';

  @override
  String get defectReferenceText => 'Bezug als Text';

  @override
  String get defectReferenceGroupVehicles => 'Fahrzeuge';

  @override
  String get defectReferenceGroupDevices => 'Geräte';

  @override
  String get defectReferenceGroupKeys => 'Schlüssel';

  @override
  String get defectReferenceScanQr => 'QR-Code am Fahrzeug oder Gerät scannen';

  @override
  String get defectReferenceQrNoMatch =>
      'Zu diesem QR-Code gibt es keinen Eintrag in „Geräte & Fahrzeuge“ dieser Wache.';

  @override
  String get defectTitleOptionalLabel => 'Titel (optional)';

  @override
  String defectTitleAutoHint(String title) {
    return 'Leer lassen ergibt: $title';
  }

  @override
  String defectAutoTitle(String category, String reference) {
    return '$category: $reference';
  }

  @override
  String defectAutoTitleNoReference(String category) {
    return '$category: ohne Bezug';
  }

  @override
  String get defectNeedsContent =>
      'Bitte ein Foto, einen Bezug, einen Titel oder eine Beschreibung angeben.';

  @override
  String get defectDuplicateTitle => 'Bereits gemeldet';

  @override
  String defectDuplicateCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count offene Mängel zu diesem Bezug. Bitte prüfen, ob es derselbe ist.',
      one:
          '$count offener Mangel zu diesem Bezug. Bitte prüfen, ob es derselbe ist.',
    );
    return '$_temp0';
  }

  @override
  String get defectCreated => 'Mangel angelegt.';

  @override
  String get defectCreatedWithPhoto => 'Mangel mit Foto angelegt.';

  @override
  String defectCreatedPhotoFailed(String message) {
    return 'Mangel angelegt, Foto nicht hochgeladen: $message Das Foto kann im Mangel erneut hinzugefügt werden.';
  }

  @override
  String get defectCategoryVehicle => 'Fahrzeug';

  @override
  String get defectCategoryMaterial => 'Material';

  @override
  String get defectCategorySafety => 'Sicherheit';

  @override
  String get defectCategoryFacility => 'Gebäude';

  @override
  String get defectCategoryKey => 'Schlüssel';

  @override
  String get defectCategoryDevice => 'Gerät';

  @override
  String get defectCategoryTask => 'Aufgabe';

  @override
  String get defectQrCameraMessage =>
      'Staffeta nutzt die Kamera hier nur, um den QR-Code am Fahrzeug oder Gerät zu lesen. Es wird dabei kein Foto gespeichert.';

  @override
  String get defectQrScanTitle => 'QR-Code am Fahrzeug oder Gerät';

  @override
  String get defectQrScanInvalid =>
      'Kein QR-Code eines Fahrzeugs oder Geräts dieses Servers.';

  @override
  String get defectQrCameraDenied =>
      'Ohne Kamerazugriff kannst du den QR-Code nicht scannen. Wähle den Bezug aus der Liste oder aktiviere die Kamera in den Systemeinstellungen.';

  @override
  String get sopScreenTitle => 'Dienstanweisungen lesen';

  @override
  String get sopStartCardTitle => 'Dienstanweisungen lesen';

  @override
  String sopOpenCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count offen',
      one: '$count offen',
    );
    return '$_temp0';
  }

  @override
  String sopOverdueCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count überfällig',
      one: '$count überfällig',
    );
    return '$_temp0';
  }

  @override
  String sopRevision(String version) {
    return 'Version $version';
  }

  @override
  String sopDue(String date) {
    return 'Lesen bis $date';
  }

  @override
  String sopOverdue(String date) {
    return 'Überfällig seit $date';
  }

  @override
  String sopAcknowledgedAt(String date) {
    return 'Bestätigt am $date';
  }

  @override
  String get sopOpenText => 'Text öffnen';

  @override
  String get sopAcknowledge => 'Gelesen und verstanden';

  @override
  String get sopAckConfirmTitle => 'Lesen bestätigen?';

  @override
  String get sopAckConfirmMessage =>
      'Bestätige nur, was du gelesen und verstanden hast. Gespeichert werden Person, Version und Zeitpunkt.';

  @override
  String get sopAckConfirm => 'Bestätigen';

  @override
  String get sopAckDone => 'Lesebestätigung gespeichert.';

  @override
  String get sopAckNewerVersion =>
      'Es gibt eine neuere Version. Bitte zuerst die aktuelle Fassung lesen.';

  @override
  String get sopEmptyTitle => 'Alles gelesen';

  @override
  String get sopEmpty => 'Keine offenen Dienstanweisungen.';

  @override
  String get sopUnavailable =>
      'Dieser Server bietet Lesebestätigungen in der App erst ab Staffeta 0.28.';

  @override
  String get sopShowAcknowledged => 'Auch bestätigte anzeigen';

  @override
  String get sopOpenFailed => 'Die Seite konnte nicht geöffnet werden.';

  @override
  String get noticesTitle => 'Hinweise';

  @override
  String get noticesEmpty => 'Keine Hinweise.';

  @override
  String get noticesHint =>
      'Hinweise erscheinen auch als Benachrichtigung auf dem Gerät und gelten danach als gelesen.';

  @override
  String get noticeKindVehicleReady => 'Fahrzeugfreigabe';

  @override
  String get noticeKindCoffeeDue => 'Kaffeekasse';

  @override
  String get noticeKindDeadline => 'Frist';

  @override
  String get noticeKindDigest => 'Wochenübersicht';

  @override
  String get noticeKindSop => 'Lesefrist';

  @override
  String get noticeKindMpgTraining => 'MPG-Einweisung';

  @override
  String get noticeKindChatSecurity => 'Sicherheit im Chat';

  @override
  String get noticeKindSystemHealth => 'Technik';

  @override
  String get noticeUnread => 'neu';

  @override
  String get noticeOpenInBrowser => 'Im Browser öffnen';

  @override
  String get handoverPaperBackfill => 'Nachtrag vom Papierbogen';

  @override
  String handoverPaperBackfillEvent(String occurred) {
    return 'Nachtrag vom Papierbogen · Ereignis $occurred';
  }

  @override
  String handoverPaperBackfillFull(String occurred, String recorded) {
    return 'Nachtrag vom Papierbogen · Ereignis $occurred · erfasst $recorded';
  }

  @override
  String get noticeChannelName => 'Hinweise der Wache';

  @override
  String get noticePrivateBody =>
      'Neuer Hinweis der Wache – Details in der App unter „Hinweise“.';

  @override
  String get noticeChannelDescription =>
      'Fristen, Wochenübersicht, Lesefristen und weitere persönliche Hinweise deines Staffeta-Servers.';

  @override
  String get accountNotificationsTitle => 'Benachrichtigungen';

  @override
  String get accountNotificationsSubtitle =>
      'Neue Nachrichten und Hinweise auf diesem Gerät melden, ohne Inhalt der Nachricht. Zustellung über Google oder Apple, jederzeit abschaltbar.';

  @override
  String get pushBlockedTitle => 'Benachrichtigungen sind gesperrt';

  @override
  String get pushBlockedMessage =>
      'Dein Gerät lässt für Staffeta keine Benachrichtigungen zu. Erlaube sie in den Einstellungen des Geräts, dann meldet sich Staffeta beim nächsten Öffnen der App dafür an.';

  @override
  String get accountNotificationsDemoSubtitle =>
      'In der Demo sind Push-Benachrichtigungen deaktiviert.';

  @override
  String get appUpdateTitle => 'App-Update';

  @override
  String appUpdateInstalled(String version) {
    return 'Installiert: $version';
  }

  @override
  String get appUpdateUpToDate => 'Diese Version ist aktuell.';

  @override
  String appUpdateAvailable(String version) {
    return 'Version $version ist verfügbar.';
  }

  @override
  String get appUpdateNeverChecked => 'Noch nicht nach Updates gesucht.';

  @override
  String get appUpdateCheckFailed =>
      'Die Suche nach Updates ist fehlgeschlagen. Bitte später erneut versuchen.';

  @override
  String get appUpdateCheckNow => 'Nach Updates suchen';

  @override
  String get appUpdateChecking => 'Suche läuft …';

  @override
  String get appUpdateAuto => 'Täglich nach Updates suchen';

  @override
  String get appUpdateAutoHint =>
      'Fragt app.katschko.de nach der neuesten Version. Installiert wird nur, wenn du es antippst.';

  @override
  String get appUpdateInstall => 'Aktualisieren';

  @override
  String get appUpdateLater => 'Später';

  @override
  String get appUpdateCancel => 'Abbrechen';

  @override
  String get appUpdateClose => 'Schließen';

  @override
  String appUpdateDownloading(int percent) {
    return 'Wird geladen: $percent %';
  }

  @override
  String get appUpdateDownloadingUnknown => 'Wird geladen …';

  @override
  String get appUpdateVerifying => 'Prüfsumme und Signatur werden geprüft …';

  @override
  String get appUpdateInstalling =>
      'Bitte die Rückfrage von Android bestätigen.';

  @override
  String get appUpdatePermission =>
      'Android muss Staffeta erst erlauben, Apps zu installieren. Schalte „Dieser Quelle vertrauen“ ein, komm zurück und tippe erneut auf „Aktualisieren“.';

  @override
  String get appUpdateOpenSettings => 'Einstellungen öffnen';

  @override
  String get appUpdateBrowser => 'Im Browser herunterladen';

  @override
  String get appUpdateErrorNetwork =>
      'Der Download ist fehlgeschlagen. Bitte die Verbindung prüfen.';

  @override
  String get appUpdateErrorVerify =>
      'Die Datei hat die Sicherheitsprüfung nicht bestanden und wurde gelöscht.';

  @override
  String get appUpdateErrorAborted => 'Die Installation wurde abgebrochen.';

  @override
  String get appUpdateErrorInstall => 'Die Installation ist fehlgeschlagen.';

  @override
  String get chatPendingWaiting => 'Wartet auf Verbindung';

  @override
  String get chatPendingSending => 'Wird gesendet …';

  @override
  String get chatPendingSent => 'Gesendet';

  @override
  String get chatPendingCheck =>
      'Nicht gesendet. Prüf zuerst den Hinweis über dem Verlauf und sende dann erneut.';

  @override
  String get chatPendingFailed => 'Nicht gesendet';

  @override
  String get chatPendingRetry => 'Erneut senden';

  @override
  String get chatPendingRetryPlain => 'Ohne Zitat senden';

  @override
  String get chatPendingDiscard => 'Verwerfen';

  @override
  String get chatBiometricsInvalid =>
      'Fingerabdruck oder Gesicht gilt nicht mehr. Entsperre den Chat mit deiner Passphrase.';

  @override
  String get chatBiometricsFailed =>
      'Fingerabdruck oder Gesicht ging nicht. Nimm deine Passphrase.';

  @override
  String get chatListTitle => 'Chat';

  @override
  String get chatListSubtitle => 'Wache, Gruppen und Einzelchats';

  @override
  String get chatListLocked =>
      'Gesperrt. Öffne den Chat und gib deine Passphrase ein.';

  @override
  String get chatListBlocked => 'Blockiert';

  @override
  String chatListUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ungelesene Nachrichten',
      one: '1 ungelesene Nachricht',
    );
    return '$_temp0';
  }

  @override
  String get chatListGone => 'Diese Unterhaltung gibt es nicht mehr.';

  @override
  String get chatToday => 'Heute';

  @override
  String get chatYesterday => 'Gestern';

  @override
  String get chatOlder => 'Ältere Nachrichten laden';

  @override
  String get chatToNewest => 'Zu den neuesten Nachrichten';

  @override
  String get chatReply => 'Antworten';

  @override
  String chatReplyTo(String name) {
    return 'Antwort an $name';
  }

  @override
  String get chatReplyToSelf => 'Antwort auf deine Nachricht';

  @override
  String get chatReplyCancel => 'Nicht antworten';

  @override
  String get chatQuoteOlder => 'Ältere Nachricht. Tippe, um sie zu laden.';

  @override
  String get chatQuoteGone => 'Nachricht nicht mehr vorhanden';

  @override
  String get chatActions => 'Nachricht';

  @override
  String get chatCopy => 'Text kopieren';

  @override
  String get chatCopied => 'Text kopiert';

  @override
  String get chatDelete => 'Löschen';

  @override
  String get chatDeleteTitle => 'Nachricht für alle löschen?';

  @override
  String get chatDeleteMessage =>
      'Sie verschwindet bei allen, eine Datei auch. Wer sie schon gelesen hat, kennt sie trotzdem.';

  @override
  String get chatReport => 'Melden';

  @override
  String get chatReportTitle => 'Nachricht melden';

  @override
  String get chatReportSent =>
      'Das wird übermittelt: der Text unten, wer die Nachricht wann geschrieben hat, dein Grund und dein Name. Keine andere Nachricht und keine Datei.';

  @override
  String get chatReportReaders =>
      'Lesen können das die Admins deiner Wache und wer den Server betreibt. Für sie ist der Text dann nicht mehr verschlüsselt.';

  @override
  String get chatReportUnproven =>
      'Der Text gilt als Angabe von dir, nicht als Beweis. Erledigte Meldungen löscht der Server nach 30 Tagen, alle nach 180 Tagen.';

  @override
  String get chatReportText => 'Dieser Text wird übermittelt';

  @override
  String get chatReportNoText =>
      'Kein Text. Übermittelt werden nur die übrigen Angaben.';

  @override
  String get chatReportReason => 'Warum meldest du sie?';

  @override
  String get chatReportPrivacy => 'Patienten-, Einsatz- oder private Daten';

  @override
  String get chatReportHarassment => 'Beleidigung oder Bedrohung';

  @override
  String get chatReportInappropriate => 'Unangemessener Inhalt';

  @override
  String get chatReportOther => 'Etwas anderes';

  @override
  String get chatReportAction => 'Meldung absenden';

  @override
  String get chatReported =>
      'Gemeldet. Die Admins deiner Wache sehen die Meldung.';

  @override
  String get chatSettings => 'Chat-Einstellungen';

  @override
  String get chatBiometrics => 'Mit Fingerabdruck oder Gesicht entsperren';

  @override
  String get chatBiometricsHint =>
      'Dein Chat-Schlüssel liegt dann im Schlüsselspeicher dieses Geräts. Deine Passphrase gilt weiter. Vergiss sie nicht: Ändern sich die hinterlegten Fingerabdrücke oder das Gesicht, brauchst du sie wieder.';

  @override
  String get chatBiometricsUnavailable =>
      'Auf diesem Gerät ist keine sichere Biometrie eingerichtet.';

  @override
  String get chatBackground => 'Hintergrund';

  @override
  String get chatBackgroundHint => 'Gilt nur auf diesem Gerät.';

  @override
  String get chatBackgroundNone => 'Ohne';

  @override
  String get chatBackgroundNebel => 'Nebel';

  @override
  String get chatBackgroundPapier => 'Papier';

  @override
  String get chatBackgroundHoehenlinien => 'Höhenlinien';

  @override
  String get chatBackgroundWasser => 'Wasser';

  @override
  String get chatBackgroundBlaetter => 'Blätter';

  @override
  String get chatBackgroundDuenen => 'Dünen';

  @override
  String chatBlock(String name) {
    return '$name blockieren';
  }

  @override
  String get chatBlockAction => 'Blockieren';

  @override
  String chatBlockTitle(String name) {
    return '$name blockieren?';
  }

  @override
  String chatBlockMessage(String name) {
    return 'Dann könnt ihr euch im Einzelchat beide nicht mehr schreiben. Bisherige Nachrichten bleiben. $name bekommt keinen Hinweis, eigene Nachrichten kommen aber nicht mehr an. Im Wachenchat und in Gruppen lest ihr euch weiter.';
  }

  @override
  String chatBlocked(String name) {
    return 'Du hast $name blockiert. Ihr könnt euch hier nicht schreiben.';
  }

  @override
  String get chatUnblock => 'Freigeben';

  @override
  String get tasksTitle => 'Aufgaben';

  @override
  String get tasksSubtitle => 'Heute, Woche und Monat abhaken';

  @override
  String get tasksViewDay => 'Heute';

  @override
  String get tasksViewWeek => 'Woche';

  @override
  String get tasksViewMonth => 'Monat';

  @override
  String tasksDoneOf(int done, int total) {
    return '$done von $total erledigt';
  }

  @override
  String tasksPreviousOpenCount(int count) {
    return '$count vom Vortag nicht erledigt';
  }

  @override
  String get tasksNoneToday => 'Heute keine Aufgaben';

  @override
  String get tasksPreviousOpenTitle => 'Vom Vortag nicht erledigt';

  @override
  String get tasksOpenTitle => 'Offen';

  @override
  String get tasksMissedTitle => 'Nicht erledigt';

  @override
  String get tasksDoneTitle => 'Erledigt';

  @override
  String tasksBeforeStart(String day, String time) {
    return 'Es zählt noch der Aufgabentag $day. Der neue beginnt um $time Uhr.';
  }

  @override
  String tasksListOf(String day) {
    return 'Liste vom $day';
  }

  @override
  String tasksOutdated(String day) {
    return 'Stand vom $day. Bitte neu laden.';
  }

  @override
  String get taskStatusDone => 'erledigt';

  @override
  String get taskStatusMissed => 'nicht erledigt';

  @override
  String get taskStatusLate => 'nachgetragen';

  @override
  String taskDueDate(String date) {
    return 'Frist $date';
  }

  @override
  String tasksWeekNumber(int week) {
    return 'KW $week';
  }

  @override
  String get tasksPreviousWeek => 'Vorherige Woche';

  @override
  String get tasksNextWeek => 'Nächste Woche';

  @override
  String get tasksThisWeek => 'Diese Woche';

  @override
  String get tasksPreviousMonth => 'Vorheriger Monat';

  @override
  String get tasksNextMonth => 'Nächster Monat';

  @override
  String get tasksThisMonth => 'Dieser Monat';

  @override
  String tasksDaySemantics(String day, int done, int total) {
    return '$day, $done von $total erledigt';
  }

  @override
  String get tasksEmptyTitle => 'Keine Aufgaben';

  @override
  String get tasksEmptyDay => 'Für diesen Tag ist nichts eingetragen.';

  @override
  String get tasksEmptyMonth =>
      'In diesem Monat gibt es keine monatlichen oder einmaligen Aufgaben.';

  @override
  String get tasksMonthHint =>
      'Tägliche und wöchentliche Aufgaben stehen unter „Woche“.';

  @override
  String taskMarkedDone(String title) {
    return '„$title“ erledigt';
  }

  @override
  String taskMarkedOpen(String title) {
    return '„$title“ wieder offen';
  }

  @override
  String get taskUndo => 'Rückgängig';

  @override
  String taskSaveOffline(String title) {
    return 'Keine Verbindung: „$title“ ist nicht gespeichert.';
  }

  @override
  String taskSaveFailed(String title, String message) {
    return '„$title“ ist nicht gespeichert: $message';
  }

  @override
  String taskSaveGone(String title) {
    return '„$title“ gibt es nicht mehr oder gilt nicht für diesen Tag.';
  }

  @override
  String taskDoneOtherDay(String title) {
    return '„$title“ wurde an einem anderen Tag abgehakt und lässt sich nur dort wieder öffnen.';
  }

  @override
  String get taskOffline => 'Ohne Verbindung kannst du nichts abhaken.';

  @override
  String get tasksSignInAgainTitle => 'Neu anmelden';

  @override
  String get tasksSignInAgain =>
      'Bitte melde dich einmal neu an, um die Aufgaben zu sehen.';

  @override
  String get tasksUnavailable => 'Gerade nicht abrufbar';
}
