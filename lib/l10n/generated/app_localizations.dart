import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
  ];

  /// No description provided for @appName.
  ///
  /// In de, this message translates to:
  /// **'Staffeta'**
  String get appName;

  /// No description provided for @errorSemanticsLabel.
  ///
  /// In de, this message translates to:
  /// **'Fehler: {message}'**
  String errorSemanticsLabel(String message);

  /// No description provided for @commonCancel.
  ///
  /// In de, this message translates to:
  /// **'Abbrechen'**
  String get commonCancel;

  /// No description provided for @commonSwitch.
  ///
  /// In de, this message translates to:
  /// **'Wechseln'**
  String get commonSwitch;

  /// No description provided for @commonSave.
  ///
  /// In de, this message translates to:
  /// **'Speichern'**
  String get commonSave;

  /// No description provided for @commonClose.
  ///
  /// In de, this message translates to:
  /// **'Schließen'**
  String get commonClose;

  /// No description provided for @commonRetry.
  ///
  /// In de, this message translates to:
  /// **'Erneut versuchen'**
  String get commonRetry;

  /// No description provided for @noticeSessionExpired.
  ///
  /// In de, this message translates to:
  /// **'Deine Anmeldung ist abgelaufen. Bitte erneut anmelden.'**
  String get noticeSessionExpired;

  /// No description provided for @noticeSessionEnded.
  ///
  /// In de, this message translates to:
  /// **'Sitzung beendet. Bitte erneut anmelden.'**
  String get noticeSessionEnded;

  /// No description provided for @serverSwitchTitle.
  ///
  /// In de, this message translates to:
  /// **'Server wechseln?'**
  String get serverSwitchTitle;

  /// No description provided for @serverSwitchMessage.
  ///
  /// In de, this message translates to:
  /// **'Ein Link möchte die App auf\n{url}\numstellen. Die aktuelle Anmeldung wird dabei beendet.'**
  String serverSwitchMessage(String url);

  /// No description provided for @linkConfirmTitle.
  ///
  /// In de, this message translates to:
  /// **'Mit diesem Server verbinden?'**
  String get linkConfirmTitle;

  /// No description provided for @linkConfirmMessage.
  ///
  /// In de, this message translates to:
  /// **'Ein Link möchte Staffeta mit diesem Server verbinden:'**
  String get linkConfirmMessage;

  /// No description provided for @linkConfirmLogout.
  ///
  /// In de, this message translates to:
  /// **'Du wirst dabei auf diesem Gerät abgemeldet.'**
  String get linkConfirmLogout;

  /// No description provided for @linkConfirmPairing.
  ///
  /// In de, this message translates to:
  /// **'Danach bist du mit dem Konto aus dem Kopplungscode angemeldet.'**
  String get linkConfirmPairing;

  /// No description provided for @linkConfirmHint.
  ///
  /// In de, this message translates to:
  /// **'Bestätige nur, wenn der Link oder QR-Code von deiner Wache stammt.'**
  String get linkConfirmHint;

  /// No description provided for @linkConfirmAction.
  ///
  /// In de, this message translates to:
  /// **'Verbinden'**
  String get linkConfirmAction;

  /// No description provided for @linkPinRejectedTitle.
  ///
  /// In de, this message translates to:
  /// **'Link nicht übernommen'**
  String get linkPinRejectedTitle;

  /// No description provided for @linkPinRejectedMessage.
  ///
  /// In de, this message translates to:
  /// **'Der Link enthält einen anderen Zertifikats-Fingerabdruck für {server} als bisher. Aus Sicherheitsgründen ändert Staffeta ihn nicht über einen Link. Wurde das Zertifikat erneuert, richte den Server in der App neu ein und scanne dort den QR-Code deiner Wache.'**
  String linkPinRejectedMessage(String server);

  /// No description provided for @pairingFailedTitle.
  ///
  /// In de, this message translates to:
  /// **'Kopplung fehlgeschlagen'**
  String get pairingFailedTitle;

  /// No description provided for @pairingFailedMessage.
  ///
  /// In de, this message translates to:
  /// **'{error} Bitte am Wachenterminal einen neuen QR-Code erzeugen.'**
  String pairingFailedMessage(String error);

  /// No description provided for @navOverview.
  ///
  /// In de, this message translates to:
  /// **'Übersicht'**
  String get navOverview;

  /// No description provided for @navHandovers.
  ///
  /// In de, this message translates to:
  /// **'Übergaben'**
  String get navHandovers;

  /// No description provided for @navAccount.
  ///
  /// In de, this message translates to:
  /// **'Konto'**
  String get navAccount;

  /// No description provided for @refreshTooltip.
  ///
  /// In de, this message translates to:
  /// **'Aktualisieren'**
  String get refreshTooltip;

  /// No description provided for @stationFallback.
  ///
  /// In de, this message translates to:
  /// **'Staffeta'**
  String get stationFallback;

  /// No description provided for @sessionExpiredError.
  ///
  /// In de, this message translates to:
  /// **'Anmeldung abgelaufen oder widerrufen.'**
  String get sessionExpiredError;

  /// No description provided for @overviewActiveHandovers.
  ///
  /// In de, this message translates to:
  /// **'Aktive Übergaben'**
  String get overviewActiveHandovers;

  /// No description provided for @metricOpen.
  ///
  /// In de, this message translates to:
  /// **'offen'**
  String get metricOpen;

  /// No description provided for @metricInProgress.
  ///
  /// In de, this message translates to:
  /// **'in Bearbeitung'**
  String get metricInProgress;

  /// No description provided for @metricUrgent.
  ///
  /// In de, this message translates to:
  /// **'dringend'**
  String get metricUrgent;

  /// No description provided for @overviewModulesTitle.
  ///
  /// In de, this message translates to:
  /// **'Module dieser Wache'**
  String get overviewModulesTitle;

  /// No description provided for @overviewModulesHint.
  ///
  /// In de, this message translates to:
  /// **'Deine Wache und die verfügbaren Module werden automatisch aus deinem Benutzerkonto geladen.'**
  String get overviewModulesHint;

  /// No description provided for @moduleCalendarTitle.
  ///
  /// In de, this message translates to:
  /// **'Kalender'**
  String get moduleCalendarTitle;

  /// No description provided for @moduleCalendarSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Wachentermine und Dienste'**
  String get moduleCalendarSubtitle;

  /// No description provided for @moduleCoffeeTitle.
  ///
  /// In de, this message translates to:
  /// **'Kaffeekasse'**
  String get moduleCoffeeTitle;

  /// No description provided for @moduleCoffeeSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Kassenstand und Buchungen'**
  String get moduleCoffeeSubtitle;

  /// No description provided for @moduleChecklistsTitle.
  ///
  /// In de, this message translates to:
  /// **'Checklisten'**
  String get moduleChecklistsTitle;

  /// No description provided for @moduleChecklistsSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Punkte abhaken und abschließen'**
  String get moduleChecklistsSubtitle;

  /// No description provided for @moduleDefectsTitle.
  ///
  /// In de, this message translates to:
  /// **'Mängel'**
  String get moduleDefectsTitle;

  /// No description provided for @moduleDefectsSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Offene Punkte mit Owner und Frist'**
  String get moduleDefectsSubtitle;

  /// No description provided for @moduleAssetsTitle.
  ///
  /// In de, this message translates to:
  /// **'Geräte'**
  String get moduleAssetsTitle;

  /// No description provided for @moduleAssetsSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Fahrzeug- und Gerätestatus der Wache'**
  String get moduleAssetsSubtitle;

  /// No description provided for @moduleReportsTitle.
  ///
  /// In de, this message translates to:
  /// **'Auswertung'**
  String get moduleReportsTitle;

  /// No description provided for @moduleReportsSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Mängel, Fälligkeiten und Einsatzklar-Quote'**
  String get moduleReportsSubtitle;

  /// No description provided for @quickAccessTitle.
  ///
  /// In de, this message translates to:
  /// **'Schnellzugriff'**
  String get quickAccessTitle;

  /// No description provided for @defectsTitle.
  ///
  /// In de, this message translates to:
  /// **'Mängel'**
  String get defectsTitle;

  /// No description provided for @defectsHint.
  ///
  /// In de, this message translates to:
  /// **'Offene Punkte aus dem Wachalltag — Status und Zuständigkeit nachvollziehbar halten.'**
  String get defectsHint;

  /// No description provided for @defectsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine Mängel für diesen Filter.'**
  String get defectsEmpty;

  /// No description provided for @defectAdd.
  ///
  /// In de, this message translates to:
  /// **'Mangel anlegen'**
  String get defectAdd;

  /// No description provided for @defectCreateTitle.
  ///
  /// In de, this message translates to:
  /// **'Neuen Mangel anlegen'**
  String get defectCreateTitle;

  /// No description provided for @defectTitleLabel.
  ///
  /// In de, this message translates to:
  /// **'Titel'**
  String get defectTitleLabel;

  /// No description provided for @defectDescriptionLabel.
  ///
  /// In de, this message translates to:
  /// **'Beschreibung'**
  String get defectDescriptionLabel;

  /// No description provided for @defectCategoryLabel.
  ///
  /// In de, this message translates to:
  /// **'Kategorie'**
  String get defectCategoryLabel;

  /// No description provided for @defectPriorityLabel.
  ///
  /// In de, this message translates to:
  /// **'Priorität'**
  String get defectPriorityLabel;

  /// No description provided for @defectAssetLabel.
  ///
  /// In de, this message translates to:
  /// **'Bezug'**
  String get defectAssetLabel;

  /// No description provided for @defectOwnerLabel.
  ///
  /// In de, this message translates to:
  /// **'Zuständig'**
  String get defectOwnerLabel;

  /// No description provided for @defectOwnerSelf.
  ///
  /// In de, this message translates to:
  /// **'Mir zuordnen'**
  String get defectOwnerSelf;

  /// No description provided for @defectDueLabel.
  ///
  /// In de, this message translates to:
  /// **'Frist'**
  String get defectDueLabel;

  /// No description provided for @defectSetStatus.
  ///
  /// In de, this message translates to:
  /// **'Status setzen'**
  String get defectSetStatus;

  /// No description provided for @defectStatusWaiting.
  ///
  /// In de, this message translates to:
  /// **'Wartend'**
  String get defectStatusWaiting;

  /// No description provided for @defectCreateFailed.
  ///
  /// In de, this message translates to:
  /// **'Mangel konnte nicht angelegt werden.'**
  String get defectCreateFailed;

  /// No description provided for @defectPhotosTitle.
  ///
  /// In de, this message translates to:
  /// **'Fotos'**
  String get defectPhotosTitle;

  /// No description provided for @defectPhotosHint.
  ///
  /// In de, this message translates to:
  /// **'Nur Zustandsbilder des Mangels. Keine Patienten- oder Einsatzdaten fotografieren.'**
  String get defectPhotosHint;

  /// No description provided for @defectPhotosEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Fotos.'**
  String get defectPhotosEmpty;

  /// No description provided for @defectAddPhoto.
  ///
  /// In de, this message translates to:
  /// **'Foto hinzufügen'**
  String get defectAddPhoto;

  /// No description provided for @defectTakePhoto.
  ///
  /// In de, this message translates to:
  /// **'Kamera'**
  String get defectTakePhoto;

  /// No description provided for @defectChoosePhoto.
  ///
  /// In de, this message translates to:
  /// **'Fotomediathek'**
  String get defectChoosePhoto;

  /// No description provided for @defectPhotoUploadFailed.
  ///
  /// In de, this message translates to:
  /// **'Foto konnte nicht hochgeladen werden.'**
  String get defectPhotoUploadFailed;

  /// No description provided for @defectPhotoTooLarge.
  ///
  /// In de, this message translates to:
  /// **'Das Bild darf maximal 5 MiB groß sein.'**
  String get defectPhotoTooLarge;

  /// No description provided for @defectPhotoUploaded.
  ///
  /// In de, this message translates to:
  /// **'Foto wurde hochgeladen.'**
  String get defectPhotoUploaded;

  /// No description provided for @assetsBoardTitle.
  ///
  /// In de, this message translates to:
  /// **'Fahrzeug- & Gerätestatus'**
  String get assetsBoardTitle;

  /// No description provided for @assetsScreenTitle.
  ///
  /// In de, this message translates to:
  /// **'Geräte & Status'**
  String get assetsScreenTitle;

  /// No description provided for @assetsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine Geräte oder Pools verfügbar.'**
  String get assetsEmpty;

  /// No description provided for @assetStatusReady.
  ///
  /// In de, this message translates to:
  /// **'Einsatzklar'**
  String get assetStatusReady;

  /// No description provided for @assetStatusLimited.
  ///
  /// In de, this message translates to:
  /// **'Eingeschränkt'**
  String get assetStatusLimited;

  /// No description provided for @assetStatusDisinfection.
  ///
  /// In de, this message translates to:
  /// **'Desinfektion'**
  String get assetStatusDisinfection;

  /// No description provided for @assetStatusWorkshop.
  ///
  /// In de, this message translates to:
  /// **'Werkstatt'**
  String get assetStatusWorkshop;

  /// No description provided for @assetStatusOutOfService.
  ///
  /// In de, this message translates to:
  /// **'Außer Dienst'**
  String get assetStatusOutOfService;

  /// No description provided for @assetStatusOob.
  ///
  /// In de, this message translates to:
  /// **'Außer Betrieb'**
  String get assetStatusOob;

  /// No description provided for @assetStatusUnknown.
  ///
  /// In de, this message translates to:
  /// **'Status unbekannt'**
  String get assetStatusUnknown;

  /// No description provided for @inventoryTitle.
  ///
  /// In de, this message translates to:
  /// **'Schlüssel & Pools'**
  String get inventoryTitle;

  /// No description provided for @inventoryHint.
  ///
  /// In de, this message translates to:
  /// **'Checkout / Checkin für Pool-Geräte und Schlüssel.'**
  String get inventoryHint;

  /// No description provided for @inventoryAvailable.
  ///
  /// In de, this message translates to:
  /// **'Verfügbar'**
  String get inventoryAvailable;

  /// No description provided for @inventoryHolderLabel.
  ///
  /// In de, this message translates to:
  /// **'Bei'**
  String get inventoryHolderLabel;

  /// No description provided for @inventoryCheckout.
  ///
  /// In de, this message translates to:
  /// **'Ausgeben'**
  String get inventoryCheckout;

  /// No description provided for @inventoryCheckin.
  ///
  /// In de, this message translates to:
  /// **'Zurückgeben'**
  String get inventoryCheckin;

  /// No description provided for @checklistIntervalDaily.
  ///
  /// In de, this message translates to:
  /// **'Täglich'**
  String get checklistIntervalDaily;

  /// No description provided for @checklistIntervalWeekly.
  ///
  /// In de, this message translates to:
  /// **'Wöchentlich'**
  String get checklistIntervalWeekly;

  /// No description provided for @checklistIntervalMonthly.
  ///
  /// In de, this message translates to:
  /// **'Monatlich'**
  String get checklistIntervalMonthly;

  /// No description provided for @checklistDueToday.
  ///
  /// In de, this message translates to:
  /// **'Fällig heute'**
  String get checklistDueToday;

  /// No description provided for @checklistOverdue.
  ///
  /// In de, this message translates to:
  /// **'Überfällig'**
  String get checklistOverdue;

  /// No description provided for @checklistDueSection.
  ///
  /// In de, this message translates to:
  /// **'Fällig heute / überfällig'**
  String get checklistDueSection;

  /// No description provided for @reportsTitle.
  ///
  /// In de, this message translates to:
  /// **'Auswertung'**
  String get reportsTitle;

  /// No description provided for @reportsHint.
  ///
  /// In de, this message translates to:
  /// **'Leichte Stationsübersicht ohne individuelle Leistungsbewertung.'**
  String get reportsHint;

  /// No description provided for @reportsOpenDefects.
  ///
  /// In de, this message translates to:
  /// **'Offene Mängel'**
  String get reportsOpenDefects;

  /// No description provided for @reportsOverdueDefects.
  ///
  /// In de, this message translates to:
  /// **'Mängel überfällig'**
  String get reportsOverdueDefects;

  /// No description provided for @reportsOverdueChecks.
  ///
  /// In de, this message translates to:
  /// **'Checks überfällig'**
  String get reportsOverdueChecks;

  /// No description provided for @reportsAssetReady.
  ///
  /// In de, this message translates to:
  /// **'Assets einsatzklar'**
  String get reportsAssetReady;

  /// No description provided for @reportsInventoryOut.
  ///
  /// In de, this message translates to:
  /// **'Pools ausgegeben'**
  String get reportsInventoryOut;

  /// No description provided for @reportsUnacked.
  ///
  /// In de, this message translates to:
  /// **'Unquittierte Übergaben'**
  String get reportsUnacked;

  /// No description provided for @reportsOldestOpen.
  ///
  /// In de, this message translates to:
  /// **'Ältester offener Mangel'**
  String get reportsOldestOpen;

  /// No description provided for @reportsDays.
  ///
  /// In de, this message translates to:
  /// **'Tage'**
  String get reportsDays;

  /// No description provided for @reportsPrivacyHint.
  ///
  /// In de, this message translates to:
  /// **'Diese Auswertung dient der Stationsorganisation, nicht zur Leistungsbewertung einzelner Beschäftigter.'**
  String get reportsPrivacyHint;

  /// No description provided for @handoverAckButton.
  ///
  /// In de, this message translates to:
  /// **'Übernommen'**
  String get handoverAckButton;

  /// No description provided for @handoverAckDone.
  ///
  /// In de, this message translates to:
  /// **'Von dir quittiert'**
  String get handoverAckDone;

  /// No description provided for @handoverAckListTitle.
  ///
  /// In de, this message translates to:
  /// **'Quittierungen'**
  String get handoverAckListTitle;

  /// No description provided for @handoverAckEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch nicht quittiert.'**
  String get handoverAckEmpty;

  /// No description provided for @handoverAckFailed.
  ///
  /// In de, this message translates to:
  /// **'Quittierung fehlgeschlagen.'**
  String get handoverAckFailed;

  /// No description provided for @handoverSearchHint.
  ///
  /// In de, this message translates to:
  /// **'Übergaben durchsuchen'**
  String get handoverSearchHint;

  /// No description provided for @handoverSearchClear.
  ///
  /// In de, this message translates to:
  /// **'Suche löschen'**
  String get handoverSearchClear;

  /// No description provided for @filterStatus.
  ///
  /// In de, this message translates to:
  /// **'Status'**
  String get filterStatus;

  /// No description provided for @filterPriority.
  ///
  /// In de, this message translates to:
  /// **'Priorität'**
  String get filterPriority;

  /// No description provided for @handoversCount.
  ///
  /// In de, this message translates to:
  /// **'{count} von {total} Übergaben'**
  String handoversCount(int count, int total);

  /// No description provided for @filterSectionLabel.
  ///
  /// In de, this message translates to:
  /// **'{title} filtern'**
  String filterSectionLabel(String title);

  /// No description provided for @handoversNoneActive.
  ///
  /// In de, this message translates to:
  /// **'Keine aktiven Übergaben.'**
  String get handoversNoneActive;

  /// No description provided for @handoversNoneForFilter.
  ///
  /// In de, this message translates to:
  /// **'Keine Übergaben für diese Filter.'**
  String get handoversNoneForFilter;

  /// No description provided for @handoverUntitled.
  ///
  /// In de, this message translates to:
  /// **'ohne Titel'**
  String get handoverUntitled;

  /// No description provided for @handoverFallback.
  ///
  /// In de, this message translates to:
  /// **'Übergabe'**
  String get handoverFallback;

  /// No description provided for @handoverOpenSemantics.
  ///
  /// In de, this message translates to:
  /// **'Übergabe {title} öffnen'**
  String handoverOpenSemantics(String title);

  /// No description provided for @detailsLoadFailed.
  ///
  /// In de, this message translates to:
  /// **'Details konnten nicht geladen werden.'**
  String get detailsLoadFailed;

  /// No description provided for @detailsNoFurtherInfo.
  ///
  /// In de, this message translates to:
  /// **'Keine weiteren Angaben.'**
  String get detailsNoFurtherInfo;

  /// No description provided for @detailsUpdatedAt.
  ///
  /// In de, this message translates to:
  /// **'Aktualisiert {timestamp}'**
  String detailsUpdatedAt(String timestamp);

  /// No description provided for @detailsVersion.
  ///
  /// In de, this message translates to:
  /// **'Version {version}'**
  String detailsVersion(String version);

  /// No description provided for @accountLoggedInAs.
  ///
  /// In de, this message translates to:
  /// **'Angemeldet als'**
  String get accountLoggedInAs;

  /// No description provided for @accountServer.
  ///
  /// In de, this message translates to:
  /// **'Server'**
  String get accountServer;

  /// No description provided for @accountLicense.
  ///
  /// In de, this message translates to:
  /// **'Lizenz'**
  String get accountLicense;

  /// No description provided for @accountLicenseValue.
  ///
  /// In de, this message translates to:
  /// **'AGPL-3.0-or-later · Quellcode offen'**
  String get accountLicenseValue;

  /// No description provided for @accountRefreshProfile.
  ///
  /// In de, this message translates to:
  /// **'Profil aktualisieren'**
  String get accountRefreshProfile;

  /// No description provided for @accountLogout.
  ///
  /// In de, this message translates to:
  /// **'Abmelden'**
  String get accountLogout;

  /// No description provided for @accountChangeServer.
  ///
  /// In de, this message translates to:
  /// **'Anderen Server einrichten'**
  String get accountChangeServer;

  /// No description provided for @accountPrivacy.
  ///
  /// In de, this message translates to:
  /// **'Datenschutz'**
  String get accountPrivacy;

  /// No description provided for @accountMine.
  ///
  /// In de, this message translates to:
  /// **'Mein Konto'**
  String get accountMine;

  /// No description provided for @accountMineDemo.
  ///
  /// In de, this message translates to:
  /// **'In der Demo nicht verfügbar.'**
  String get accountMineDemo;

  /// No description provided for @accountMineOffline.
  ///
  /// In de, this message translates to:
  /// **'Nur mit Verbindung zum Server.'**
  String get accountMineOffline;

  /// No description provided for @accountMineOfflineBody.
  ///
  /// In de, this message translates to:
  /// **'Ohne Verbindung zum Server lässt sich dein Konto nicht ändern.'**
  String get accountMineOfflineBody;

  /// No description provided for @accountMineUnsupported.
  ///
  /// In de, this message translates to:
  /// **'Dein Server unterstützt das Ändern des Kontos in der App noch nicht. Im Browser geht es schon jetzt.'**
  String get accountMineUnsupported;

  /// No description provided for @accountMineReadOnly.
  ///
  /// In de, this message translates to:
  /// **'Diese Anmeldung darf dein Konto nur anzeigen. Melde dich in der App einmal ab und wieder an, dann kannst du es hier ändern. Gemeinsam genutzte Konten lassen sich nicht ändern.'**
  String get accountMineReadOnly;

  /// No description provided for @accountMineLoadFailed.
  ///
  /// In de, this message translates to:
  /// **'Dein Konto konnte nicht geladen werden.'**
  String get accountMineLoadFailed;

  /// No description provided for @accountMineOpenWeb.
  ///
  /// In de, this message translates to:
  /// **'Konto im Browser öffnen'**
  String get accountMineOpenWeb;

  /// No description provided for @accountMineUsername.
  ///
  /// In de, this message translates to:
  /// **'Benutzername: {username}'**
  String accountMineUsername(String username);

  /// No description provided for @accountPicture.
  ///
  /// In de, this message translates to:
  /// **'Profilbild'**
  String get accountPicture;

  /// No description provided for @accountPictureHint.
  ///
  /// In de, this message translates to:
  /// **'Dein Bild ist für dein Team sichtbar. Die App verkleinert es vor dem Senden und entfernt Aufnahmeort und Kameradaten.'**
  String get accountPictureHint;

  /// No description provided for @accountPictureNone.
  ///
  /// In de, this message translates to:
  /// **'Kein Profilbild'**
  String get accountPictureNone;

  /// No description provided for @accountPictureTake.
  ///
  /// In de, this message translates to:
  /// **'Foto aufnehmen'**
  String get accountPictureTake;

  /// No description provided for @accountPictureChoose.
  ///
  /// In de, this message translates to:
  /// **'Aus der Mediathek wählen'**
  String get accountPictureChoose;

  /// No description provided for @accountPictureRemove.
  ///
  /// In de, this message translates to:
  /// **'Bild entfernen'**
  String get accountPictureRemove;

  /// No description provided for @accountPictureRemoveConfirm.
  ///
  /// In de, this message translates to:
  /// **'Profilbild wirklich entfernen?'**
  String get accountPictureRemoveConfirm;

  /// No description provided for @accountPictureSaved.
  ///
  /// In de, this message translates to:
  /// **'Profilbild gespeichert.'**
  String get accountPictureSaved;

  /// No description provided for @accountPictureRemoved.
  ///
  /// In de, this message translates to:
  /// **'Profilbild entfernt.'**
  String get accountPictureRemoved;

  /// No description provided for @accountPictureUnsupported.
  ///
  /// In de, this message translates to:
  /// **'Dieses Bildformat lässt sich nicht verwenden.'**
  String get accountPictureUnsupported;

  /// No description provided for @accountDetails.
  ///
  /// In de, this message translates to:
  /// **'Persönliche Angaben'**
  String get accountDetails;

  /// No description provided for @accountFirstName.
  ///
  /// In de, this message translates to:
  /// **'Vorname'**
  String get accountFirstName;

  /// No description provided for @accountLastName.
  ///
  /// In de, this message translates to:
  /// **'Nachname'**
  String get accountLastName;

  /// No description provided for @accountEmail.
  ///
  /// In de, this message translates to:
  /// **'E-Mail'**
  String get accountEmail;

  /// No description provided for @accountEmailHint.
  ///
  /// In de, this message translates to:
  /// **'An diese Adresse geht das Einmalpasswort bei „Passwort vergessen?“.'**
  String get accountEmailHint;

  /// No description provided for @accountEmailNeedsPassword.
  ///
  /// In de, this message translates to:
  /// **'Eine andere E-Mail-Adresse verlangt dein aktuelles Passwort.'**
  String get accountEmailNeedsPassword;

  /// No description provided for @accountSave.
  ///
  /// In de, this message translates to:
  /// **'Speichern'**
  String get accountSave;

  /// No description provided for @accountSaved.
  ///
  /// In de, this message translates to:
  /// **'Angaben gespeichert.'**
  String get accountSaved;

  /// No description provided for @accountNoConnection.
  ///
  /// In de, this message translates to:
  /// **'Keine Verbindung zum Server. Bitte erneut versuchen.'**
  String get accountNoConnection;

  /// No description provided for @accountPassword.
  ///
  /// In de, this message translates to:
  /// **'Passwort'**
  String get accountPassword;

  /// No description provided for @accountPasswordHint.
  ///
  /// In de, this message translates to:
  /// **'Nach der Änderung sind alle anderen Geräte und Browser abgemeldet. Diese App bleibt angemeldet.'**
  String get accountPasswordHint;

  /// No description provided for @accountPasswordUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Für dieses Konto ist kein Passwort eingerichtet.'**
  String get accountPasswordUnavailable;

  /// No description provided for @accountPasswordChange.
  ///
  /// In de, this message translates to:
  /// **'Passwort ändern'**
  String get accountPasswordChange;

  /// No description provided for @accountPasswordCurrent.
  ///
  /// In de, this message translates to:
  /// **'Aktuelles Passwort'**
  String get accountPasswordCurrent;

  /// No description provided for @accountPasswordNew.
  ///
  /// In de, this message translates to:
  /// **'Neues Passwort'**
  String get accountPasswordNew;

  /// No description provided for @accountPasswordRepeat.
  ///
  /// In de, this message translates to:
  /// **'Neues Passwort wiederholen'**
  String get accountPasswordRepeat;

  /// No description provided for @accountPasswordRules.
  ///
  /// In de, this message translates to:
  /// **'Mindestens 8 Zeichen, nicht nur Ziffern, kein häufig benutztes Passwort und nicht dein Name oder deine E-Mail-Adresse.'**
  String get accountPasswordRules;

  /// No description provided for @accountPasswordNewRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte ein neues Passwort eingeben.'**
  String get accountPasswordNewRequired;

  /// No description provided for @accountPasswordCurrentRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte das aktuelle Passwort eingeben.'**
  String get accountPasswordCurrentRequired;

  /// No description provided for @accountPasswordMismatch.
  ///
  /// In de, this message translates to:
  /// **'Die beiden neuen Passwörter stimmen nicht überein.'**
  String get accountPasswordMismatch;

  /// No description provided for @accountPasswordChanged.
  ///
  /// In de, this message translates to:
  /// **'Passwort geändert. Alle anderen Geräte sind abgemeldet.'**
  String get accountPasswordChanged;

  /// No description provided for @accountPasswordUnclear.
  ///
  /// In de, this message translates to:
  /// **'Keine Antwort vom Server. Es ist unklar, ob das Passwort geändert wurde. Prüfe die Verbindung und versuche es erneut. Wird das aktuelle Passwort dann abgelehnt, gilt schon das neue.'**
  String get accountPasswordUnclear;

  /// No description provided for @accountPasswordSignInTitle.
  ///
  /// In de, this message translates to:
  /// **'Bitte neu anmelden'**
  String get accountPasswordSignInTitle;

  /// No description provided for @accountPasswordSignInBody.
  ///
  /// In de, this message translates to:
  /// **'Dein Passwort ist geändert. Der Server hat dabei auch diese App abgemeldet. Melde dich mit dem neuen Passwort wieder an.'**
  String get accountPasswordSignInBody;

  /// No description provided for @accountPasswordSignIn.
  ///
  /// In de, this message translates to:
  /// **'Zur Anmeldung'**
  String get accountPasswordSignIn;

  /// No description provided for @accountTwoFactor.
  ///
  /// In de, this message translates to:
  /// **'Zwei-Faktor-Anmeldung'**
  String get accountTwoFactor;

  /// No description provided for @accountTwoFactorOn.
  ///
  /// In de, this message translates to:
  /// **'Eingeschaltet'**
  String get accountTwoFactorOn;

  /// No description provided for @accountTwoFactorOff.
  ///
  /// In de, this message translates to:
  /// **'Ausgeschaltet'**
  String get accountTwoFactorOff;

  /// No description provided for @accountTwoFactorUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Auf diesem Server nicht eingeschaltet.'**
  String get accountTwoFactorUnavailable;

  /// No description provided for @accountTwoFactorApp.
  ///
  /// In de, this message translates to:
  /// **'Authenticator-App'**
  String get accountTwoFactorApp;

  /// No description provided for @accountTwoFactorPasskeys.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, one {{count} Passkey} other {{count} Passkeys}}'**
  String accountTwoFactorPasskeys(int count);

  /// No description provided for @accountTwoFactorRequired.
  ///
  /// In de, this message translates to:
  /// **'Deine Wache verlangt einen zweiten Faktor.'**
  String get accountTwoFactorRequired;

  /// No description provided for @accountTwoFactorWhy.
  ///
  /// In de, this message translates to:
  /// **'Ändern geht nur im Browser, und du meldest dich dort selbst an. So kann niemand mit einem verlorenen Handy deinen zweiten Faktor abschalten.'**
  String get accountTwoFactorWhy;

  /// No description provided for @accountTwoFactorManage.
  ///
  /// In de, this message translates to:
  /// **'Im Browser verwalten'**
  String get accountTwoFactorManage;

  /// No description provided for @offlineCacheTitle.
  ///
  /// In de, this message translates to:
  /// **'Offline-Daten'**
  String get offlineCacheTitle;

  /// No description provided for @offlineCacheEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine Offline-Daten gespeichert'**
  String get offlineCacheEmpty;

  /// No description provided for @offlineCacheStatus.
  ///
  /// In de, this message translates to:
  /// **'Zwischengespeicherte Offline-Daten (Stand: {age})'**
  String offlineCacheStatus(String age);

  /// No description provided for @offlineCacheClear.
  ///
  /// In de, this message translates to:
  /// **'Offline-Daten löschen'**
  String get offlineCacheClear;

  /// No description provided for @offlineCacheCleared.
  ///
  /// In de, this message translates to:
  /// **'Offline-Daten wurden gelöscht.'**
  String get offlineCacheCleared;

  /// No description provided for @offlineBannerTitle.
  ///
  /// In de, this message translates to:
  /// **'Keine Verbindung'**
  String get offlineBannerTitle;

  /// No description provided for @offlineBannerRetry.
  ///
  /// In de, this message translates to:
  /// **'Erneut'**
  String get offlineBannerRetry;

  /// No description provided for @kalenderTitle.
  ///
  /// In de, this message translates to:
  /// **'Kalender'**
  String get kalenderTitle;

  /// No description provided for @kalenderEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine anstehenden Termine.'**
  String get kalenderEmpty;

  /// No description provided for @kalenderEmptyTitle.
  ///
  /// In de, this message translates to:
  /// **'Keine Termine'**
  String get kalenderEmptyTitle;

  /// No description provided for @kalenderEntryFallback.
  ///
  /// In de, this message translates to:
  /// **'Termin'**
  String get kalenderEntryFallback;

  /// No description provided for @kalenderTimeTbd.
  ///
  /// In de, this message translates to:
  /// **'Zeit folgt'**
  String get kalenderTimeTbd;

  /// No description provided for @kalenderAllDay.
  ///
  /// In de, this message translates to:
  /// **'Ganztägig'**
  String get kalenderAllDay;

  /// No description provided for @kaffeekasseTitle.
  ///
  /// In de, this message translates to:
  /// **'Kaffeekasse'**
  String get kaffeekasseTitle;

  /// No description provided for @kaffeekasseBalanceLabel.
  ///
  /// In de, this message translates to:
  /// **'Aktueller Kassenstand'**
  String get kaffeekasseBalanceLabel;

  /// No description provided for @kaffeekasseNegative.
  ///
  /// In de, this message translates to:
  /// **'Die Kasse ist im Minus – bitte nachzahlen.'**
  String get kaffeekasseNegative;

  /// No description provided for @kaffeekasseLastTransactions.
  ///
  /// In de, this message translates to:
  /// **'Letzte Buchungen'**
  String get kaffeekasseLastTransactions;

  /// No description provided for @kaffeekasseEmptyLedger.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Buchungen.'**
  String get kaffeekasseEmptyLedger;

  /// No description provided for @kaffeekasseEmptyLedgerTitle.
  ///
  /// In de, this message translates to:
  /// **'Keine Buchungen'**
  String get kaffeekasseEmptyLedgerTitle;

  /// No description provided for @kaffeekasseEntryFallback.
  ///
  /// In de, this message translates to:
  /// **'Buchung'**
  String get kaffeekasseEntryFallback;

  /// No description provided for @checklistenTitle.
  ///
  /// In de, this message translates to:
  /// **'Checklisten'**
  String get checklistenTitle;

  /// No description provided for @checklistenEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine Checklisten verfügbar.'**
  String get checklistenEmpty;

  /// No description provided for @checklistenEmptyTitle.
  ///
  /// In de, this message translates to:
  /// **'Keine Checklisten'**
  String get checklistenEmptyTitle;

  /// No description provided for @checklistFallback.
  ///
  /// In de, this message translates to:
  /// **'Checkliste'**
  String get checklistFallback;

  /// No description provided for @checklistNoItems.
  ///
  /// In de, this message translates to:
  /// **'Keine Punkte.'**
  String get checklistNoItems;

  /// No description provided for @checklistCompleteButton.
  ///
  /// In de, this message translates to:
  /// **'Checkliste abschließen'**
  String get checklistCompleteButton;

  /// No description provided for @checklistItemFallback.
  ///
  /// In de, this message translates to:
  /// **'Punkt'**
  String get checklistItemFallback;

  /// No description provided for @checklistCompletedAt.
  ///
  /// In de, this message translates to:
  /// **'Abgeschlossen {timestamp}'**
  String checklistCompletedAt(String timestamp);

  /// No description provided for @loginAppBarTitle.
  ///
  /// In de, this message translates to:
  /// **'Anmelden'**
  String get loginAppBarTitle;

  /// No description provided for @loginChangeServer.
  ///
  /// In de, this message translates to:
  /// **'Server ändern'**
  String get loginChangeServer;

  /// No description provided for @loginHeading.
  ///
  /// In de, this message translates to:
  /// **'Anmeldung'**
  String get loginHeading;

  /// No description provided for @loginTokenLabel.
  ///
  /// In de, this message translates to:
  /// **'App-Token (wb_…)'**
  String get loginTokenLabel;

  /// No description provided for @loginTokenHelper.
  ///
  /// In de, this message translates to:
  /// **'Aus dem Web unter /konto/api/ – nötig bei MFA'**
  String get loginTokenHelper;

  /// No description provided for @loginTokenRequired.
  ///
  /// In de, this message translates to:
  /// **'Token erforderlich'**
  String get loginTokenRequired;

  /// No description provided for @loginUsername.
  ///
  /// In de, this message translates to:
  /// **'Benutzername'**
  String get loginUsername;

  /// No description provided for @loginUsernameRequired.
  ///
  /// In de, this message translates to:
  /// **'Benutzername erforderlich'**
  String get loginUsernameRequired;

  /// No description provided for @loginPassword.
  ///
  /// In de, this message translates to:
  /// **'Passwort'**
  String get loginPassword;

  /// No description provided for @loginPasswordRequired.
  ///
  /// In de, this message translates to:
  /// **'Passwort erforderlich'**
  String get loginPasswordRequired;

  /// No description provided for @loginForgotPassword.
  ///
  /// In de, this message translates to:
  /// **'Passwort vergessen?'**
  String get loginForgotPassword;

  /// No description provided for @loginShow.
  ///
  /// In de, this message translates to:
  /// **'Anzeigen'**
  String get loginShow;

  /// No description provided for @loginHide.
  ///
  /// In de, this message translates to:
  /// **'Verbergen'**
  String get loginHide;

  /// No description provided for @loginSubmit.
  ///
  /// In de, this message translates to:
  /// **'Anmelden'**
  String get loginSubmit;

  /// No description provided for @loginUseCredentials.
  ///
  /// In de, this message translates to:
  /// **'Mit Benutzername und Passwort'**
  String get loginUseCredentials;

  /// No description provided for @loginUseToken.
  ///
  /// In de, this message translates to:
  /// **'Stattdessen App-Token nutzen'**
  String get loginUseToken;

  /// No description provided for @loginTokenPasteHint.
  ///
  /// In de, this message translates to:
  /// **'Bitte App-Token einfügen (aus /konto/api/).'**
  String get loginTokenPasteHint;

  /// No description provided for @loginMfaHint.
  ///
  /// In de, this message translates to:
  /// **'Bei Zwei-Faktor: App-Token im Web unter Mein Konto → App-Tokens erzeugen.'**
  String get loginMfaHint;

  /// No description provided for @loginInvalidInput.
  ///
  /// In de, this message translates to:
  /// **'Ungültige Eingabe.'**
  String get loginInvalidInput;

  /// No description provided for @setupServerAddressTitle.
  ///
  /// In de, this message translates to:
  /// **'Server-Adresse deiner Wache'**
  String get setupServerAddressTitle;

  /// No description provided for @setupHint.
  ///
  /// In de, this message translates to:
  /// **'Gib die Adresse ein oder scanne den QR-Code aus dem Web.'**
  String get setupHint;

  /// No description provided for @setupAddressLabel.
  ///
  /// In de, this message translates to:
  /// **'Adresse'**
  String get setupAddressLabel;

  /// No description provided for @setupAddressHint.
  ///
  /// In de, this message translates to:
  /// **'https://wache.example.org'**
  String get setupAddressHint;

  /// No description provided for @setupScanQr.
  ///
  /// In de, this message translates to:
  /// **'QR-Code scannen'**
  String get setupScanQr;

  /// No description provided for @setupAddressRequired.
  ///
  /// In de, this message translates to:
  /// **'Adresse eingeben'**
  String get setupAddressRequired;

  /// No description provided for @setupAddressInvalid.
  ///
  /// In de, this message translates to:
  /// **'Ungültige Adresse'**
  String get setupAddressInvalid;

  /// No description provided for @setupConfirm.
  ///
  /// In de, this message translates to:
  /// **'Bestätigen'**
  String get setupConfirm;

  /// No description provided for @setupFooter.
  ///
  /// In de, this message translates to:
  /// **'Play-Store-Client: Verbindung nur zu deinem selbst gehosteten Server. Produktion: HTTPS erforderlich.'**
  String get setupFooter;

  /// No description provided for @setupDemoButton.
  ///
  /// In de, this message translates to:
  /// **'Demo-Modus ausprobieren'**
  String get setupDemoButton;

  /// No description provided for @setupDemoTitle.
  ///
  /// In de, this message translates to:
  /// **'Demo-Modus wählen'**
  String get setupDemoTitle;

  /// No description provided for @setupDemoSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Lokale Musterdaten ohne Server — für Rettungsdienst, Feuerwehr, FFW oder Polizei.'**
  String get setupDemoSubtitle;

  /// No description provided for @setupDemoRettungsdienst.
  ///
  /// In de, this message translates to:
  /// **'Rettungsdienst'**
  String get setupDemoRettungsdienst;

  /// No description provided for @setupDemoRettungsdienstHint.
  ///
  /// In de, this message translates to:
  /// **'Schichtübergabe & Material auf der Rettungswache'**
  String get setupDemoRettungsdienstHint;

  /// No description provided for @setupDemoFeuerwehr.
  ///
  /// In de, this message translates to:
  /// **'Feuerwehr'**
  String get setupDemoFeuerwehr;

  /// No description provided for @setupDemoFeuerwehrHint.
  ///
  /// In de, this message translates to:
  /// **'Gerätehaus, Fahrzeuge und Dienstübergabe'**
  String get setupDemoFeuerwehrHint;

  /// No description provided for @setupDemoFfw.
  ///
  /// In de, this message translates to:
  /// **'Freiwillige Feuerwehr'**
  String get setupDemoFfw;

  /// No description provided for @setupDemoFfwHint.
  ///
  /// In de, this message translates to:
  /// **'Gerätehaus, Fahrzeuge und ehrenamtlicher Wachalltag'**
  String get setupDemoFfwHint;

  /// No description provided for @setupDemoPolizei.
  ///
  /// In de, this message translates to:
  /// **'Polizei'**
  String get setupDemoPolizei;

  /// No description provided for @setupDemoPolizeiHint.
  ///
  /// In de, this message translates to:
  /// **'Wachalltag, Material und Dienstgruppe'**
  String get setupDemoPolizeiHint;

  /// No description provided for @demoBannerLabel.
  ///
  /// In de, this message translates to:
  /// **'Demo-Modus'**
  String get demoBannerLabel;

  /// No description provided for @demoBannerRettungsdienst.
  ///
  /// In de, this message translates to:
  /// **'Rettungsdienst'**
  String get demoBannerRettungsdienst;

  /// No description provided for @demoBannerFeuerwehr.
  ///
  /// In de, this message translates to:
  /// **'Feuerwehr'**
  String get demoBannerFeuerwehr;

  /// No description provided for @demoBannerFfw.
  ///
  /// In de, this message translates to:
  /// **'Freiwillige Feuerwehr'**
  String get demoBannerFfw;

  /// No description provided for @demoBannerPolizei.
  ///
  /// In de, this message translates to:
  /// **'Polizei'**
  String get demoBannerPolizei;

  /// No description provided for @qrScanTitle.
  ///
  /// In de, this message translates to:
  /// **'Server-QR scannen'**
  String get qrScanTitle;

  /// No description provided for @qrScanCameraHint.
  ///
  /// In de, this message translates to:
  /// **'Die Kamera wird hier nur zum Lesen der Server-Adresse genutzt. Es werden dabei keine Fotos gespeichert oder hochgeladen.'**
  String get qrScanCameraHint;

  /// No description provided for @qrScanInvalid.
  ///
  /// In de, this message translates to:
  /// **'Kein gültiger Staffeta-Server-QR.'**
  String get qrScanInvalid;

  /// No description provided for @qrScanWebHint.
  ///
  /// In de, this message translates to:
  /// **'QR aus dem Staffeta-Web unter Mein Konto → App-Tokens'**
  String get qrScanWebHint;

  /// No description provided for @qrCameraDialogTitle.
  ///
  /// In de, this message translates to:
  /// **'Kamera für QR-Code'**
  String get qrCameraDialogTitle;

  /// No description provided for @qrCameraDialogMessage.
  ///
  /// In de, this message translates to:
  /// **'Staffeta benötigt die Kamera hier ausschließlich, um den QR-Code mit der Server-Adresse deiner Wache zu scannen. Ohne Kamera kannst du die Adresse auch manuell eingeben.'**
  String get qrCameraDialogMessage;

  /// No description provided for @qrCameraContinue.
  ///
  /// In de, this message translates to:
  /// **'Weiter'**
  String get qrCameraContinue;

  /// No description provided for @qrCameraDeniedTitle.
  ///
  /// In de, this message translates to:
  /// **'Kamera nicht freigegeben'**
  String get qrCameraDeniedTitle;

  /// No description provided for @qrCameraDeniedMessage.
  ///
  /// In de, this message translates to:
  /// **'Ohne Kamerazugriff kannst du den QR nicht scannen. Gib die Server-Adresse manuell ein oder aktiviere die Kamera in den Systemeinstellungen.'**
  String get qrCameraDeniedMessage;

  /// No description provided for @qrCameraOk.
  ///
  /// In de, this message translates to:
  /// **'OK'**
  String get qrCameraOk;

  /// No description provided for @qrCameraSettings.
  ///
  /// In de, this message translates to:
  /// **'Einstellungen'**
  String get qrCameraSettings;

  /// No description provided for @handoverStatusOpen.
  ///
  /// In de, this message translates to:
  /// **'Offen'**
  String get handoverStatusOpen;

  /// No description provided for @handoverStatusInProgress.
  ///
  /// In de, this message translates to:
  /// **'In Bearbeitung'**
  String get handoverStatusInProgress;

  /// No description provided for @handoverStatusDone.
  ///
  /// In de, this message translates to:
  /// **'Erledigt'**
  String get handoverStatusDone;

  /// No description provided for @handoverPriorityNormal.
  ///
  /// In de, this message translates to:
  /// **'Normal'**
  String get handoverPriorityNormal;

  /// No description provided for @handoverPriorityImportant.
  ///
  /// In de, this message translates to:
  /// **'Wichtig'**
  String get handoverPriorityImportant;

  /// No description provided for @handoverPriorityUrgent.
  ///
  /// In de, this message translates to:
  /// **'Dringend'**
  String get handoverPriorityUrgent;

  /// No description provided for @handoverCategoryStation.
  ///
  /// In de, this message translates to:
  /// **'Wache'**
  String get handoverCategoryStation;

  /// No description provided for @handoverCategoryVehicle.
  ///
  /// In de, this message translates to:
  /// **'Fahrzeugstatus'**
  String get handoverCategoryVehicle;

  /// No description provided for @handoverCategoryMaterial.
  ///
  /// In de, this message translates to:
  /// **'Material'**
  String get handoverCategoryMaterial;

  /// No description provided for @handoverCategoryTask.
  ///
  /// In de, this message translates to:
  /// **'Offene Aufgabe'**
  String get handoverCategoryTask;

  /// No description provided for @handoverCategorySafety.
  ///
  /// In de, this message translates to:
  /// **'Sicherheit/Mangel'**
  String get handoverCategorySafety;

  /// No description provided for @handoverEnumUnknown.
  ///
  /// In de, this message translates to:
  /// **'Nicht angegeben'**
  String get handoverEnumUnknown;

  /// No description provided for @chatTitle.
  ///
  /// In de, this message translates to:
  /// **'Wachenchat'**
  String get chatTitle;

  /// No description provided for @chatSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Ende-zu-Ende verschlüsselt'**
  String get chatSubtitle;

  /// No description provided for @chatSetupTitle.
  ///
  /// In de, this message translates to:
  /// **'Chat-Schlüssel einrichten'**
  String get chatSetupTitle;

  /// No description provided for @chatSetupHint.
  ///
  /// In de, this message translates to:
  /// **'Lege eine Passphrase fest. Sie schützt deinen privaten Schlüssel und wird nie an den Server übertragen. Ohne sie sind deine Nachrichten verloren, niemand kann sie zurücksetzen.'**
  String get chatSetupHint;

  /// No description provided for @chatSetupAction.
  ///
  /// In de, this message translates to:
  /// **'Schlüssel erstellen'**
  String get chatSetupAction;

  /// No description provided for @chatUnlockTitle.
  ///
  /// In de, this message translates to:
  /// **'Chat entsperren'**
  String get chatUnlockTitle;

  /// No description provided for @chatUnlockHint.
  ///
  /// In de, this message translates to:
  /// **'Gib deine Passphrase ein, um verschlüsselte Nachrichten zu lesen und zu schreiben.'**
  String get chatUnlockHint;

  /// No description provided for @chatUnlockAction.
  ///
  /// In de, this message translates to:
  /// **'Entsperren'**
  String get chatUnlockAction;

  /// No description provided for @chatPassphrase.
  ///
  /// In de, this message translates to:
  /// **'Passphrase'**
  String get chatPassphrase;

  /// No description provided for @chatWrongPassphrase.
  ///
  /// In de, this message translates to:
  /// **'Falsche Passphrase oder beschädigter Schlüssel.'**
  String get chatWrongPassphrase;

  /// No description provided for @chatUpdateApp.
  ///
  /// In de, this message translates to:
  /// **'Bitte die App aktualisieren. Diese Version kann deinen Chat-Schlüssel nicht öffnen.'**
  String get chatUpdateApp;

  /// No description provided for @chatComposeHint.
  ///
  /// In de, this message translates to:
  /// **'Kurze Nachricht an die Wache …'**
  String get chatComposeHint;

  /// No description provided for @chatSend.
  ///
  /// In de, this message translates to:
  /// **'Senden'**
  String get chatSend;

  /// No description provided for @chatEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Nachrichten.'**
  String get chatEmpty;

  /// No description provided for @chatUnreadable.
  ///
  /// In de, this message translates to:
  /// **'Nachricht nicht lesbar (kein Schlüssel für dich).'**
  String get chatUnreadable;

  /// No description provided for @chatLoadError.
  ///
  /// In de, this message translates to:
  /// **'Chat konnte nicht geladen werden.'**
  String get chatLoadError;

  /// No description provided for @chatMe.
  ///
  /// In de, this message translates to:
  /// **'Ich'**
  String get chatMe;

  /// No description provided for @chatSendFailed.
  ///
  /// In de, this message translates to:
  /// **'Die Nachricht konnte nicht verschlüsselt werden und wurde nicht gesendet.'**
  String get chatSendFailed;

  /// No description provided for @chatKeyChanged.
  ///
  /// In de, this message translates to:
  /// **'Der bestätigte Schlüssel von {names} hat sich geändert. Es wird nichts gesendet, bis du die neue Nummer persönlich oder am Telefon verglichen hast.'**
  String chatKeyChanged(String names);

  /// No description provided for @chatKeySkipped.
  ///
  /// In de, this message translates to:
  /// **'Ungültiger Schlüssel, erhält keine Nachrichten: {names}'**
  String chatKeySkipped(String names);

  /// No description provided for @chatAttach.
  ///
  /// In de, this message translates to:
  /// **'Bild oder Video senden'**
  String get chatAttach;

  /// No description provided for @chatMediaHintTitle.
  ///
  /// In de, this message translates to:
  /// **'Keine Patienten- oder Einsatzfotos'**
  String get chatMediaHintTitle;

  /// No description provided for @chatMediaHintBody.
  ///
  /// In de, this message translates to:
  /// **'Sende nur Bilder und Videos aus dem Wachalltag. Patienten, Einsatzstellen, Einsatzunterlagen und fremde Kennzeichen gehören nicht in den Chat.\n\nDie App verkleinert und verschlüsselt die Datei auf deinem Gerät und entfernt den Aufnahmeort. Nach der Frist deiner Wache löscht der Server sie.'**
  String get chatMediaHintBody;

  /// No description provided for @chatMediaHintAccept.
  ///
  /// In de, this message translates to:
  /// **'Verstanden'**
  String get chatMediaHintAccept;

  /// No description provided for @chatMediaTakePhoto.
  ///
  /// In de, this message translates to:
  /// **'Foto aufnehmen'**
  String get chatMediaTakePhoto;

  /// No description provided for @chatMediaRecordVideo.
  ///
  /// In de, this message translates to:
  /// **'Video aufnehmen (höchstens 30 Sekunden)'**
  String get chatMediaRecordVideo;

  /// No description provided for @chatMediaLibrary.
  ///
  /// In de, this message translates to:
  /// **'Aus der Mediathek wählen'**
  String get chatMediaLibrary;

  /// No description provided for @chatMediaPreviewTitle.
  ///
  /// In de, this message translates to:
  /// **'Vorschau'**
  String get chatMediaPreviewTitle;

  /// No description provided for @chatMediaPreparing.
  ///
  /// In de, this message translates to:
  /// **'Datei wird verkleinert …'**
  String get chatMediaPreparing;

  /// No description provided for @chatMediaCaption.
  ///
  /// In de, this message translates to:
  /// **'Beschreibung (optional)'**
  String get chatMediaCaption;

  /// No description provided for @chatMediaSize.
  ///
  /// In de, this message translates to:
  /// **'Größe: {size}'**
  String chatMediaSize(String size);

  /// No description provided for @chatMediaShortened.
  ///
  /// In de, this message translates to:
  /// **'Gesendet werden nur die ersten 30 Sekunden.'**
  String get chatMediaShortened;

  /// No description provided for @chatMediaSending.
  ///
  /// In de, this message translates to:
  /// **'Datei wird verschlüsselt und gesendet …'**
  String get chatMediaSending;

  /// No description provided for @chatMediaImage.
  ///
  /// In de, this message translates to:
  /// **'Bild'**
  String get chatMediaImage;

  /// No description provided for @chatMediaVideo.
  ///
  /// In de, this message translates to:
  /// **'Video'**
  String get chatMediaVideo;

  /// No description provided for @chatMediaPlay.
  ///
  /// In de, this message translates to:
  /// **'Video abspielen ({duration})'**
  String chatMediaPlay(String duration);

  /// No description provided for @chatMediaPause.
  ///
  /// In de, this message translates to:
  /// **'Video anhalten'**
  String get chatMediaPause;

  /// No description provided for @chatMediaExpired.
  ///
  /// In de, this message translates to:
  /// **'Datei abgelaufen'**
  String get chatMediaExpired;

  /// No description provided for @chatMediaUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Datei nicht verfügbar'**
  String get chatMediaUnavailable;

  /// No description provided for @chatMediaInvalid.
  ///
  /// In de, this message translates to:
  /// **'Die Datei hat die Prüfung nicht bestanden und wird nicht angezeigt.'**
  String get chatMediaInvalid;

  /// No description provided for @chatMediaLoadFailed.
  ///
  /// In de, this message translates to:
  /// **'Datei konnte nicht geladen werden. Zum Wiederholen tippen.'**
  String get chatMediaLoadFailed;

  /// No description provided for @chatMediaPlayFailed.
  ///
  /// In de, this message translates to:
  /// **'Das Video lässt sich nicht abspielen.'**
  String get chatMediaPlayFailed;

  /// No description provided for @chatMediaErrorUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Kamera oder Mediathek ist nicht verfügbar. Prüfe die Berechtigung in den Einstellungen.'**
  String get chatMediaErrorUnavailable;

  /// No description provided for @chatMediaErrorUnsupported.
  ///
  /// In de, this message translates to:
  /// **'Dieses Format lässt sich nicht senden.'**
  String get chatMediaErrorUnsupported;

  /// No description provided for @chatMediaErrorTooLarge.
  ///
  /// In de, this message translates to:
  /// **'Die Datei ist auch verkleinert noch zu groß.'**
  String get chatMediaErrorTooLarge;

  /// No description provided for @chatMediaErrorFailed.
  ///
  /// In de, this message translates to:
  /// **'Die Datei konnte nicht verkleinert werden.'**
  String get chatMediaErrorFailed;

  /// No description provided for @groupsTitle.
  ///
  /// In de, this message translates to:
  /// **'Gruppen'**
  String get groupsTitle;

  /// No description provided for @groupsSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Gruppen-Chats (Ende-zu-Ende)'**
  String get groupsSubtitle;

  /// No description provided for @groupsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Gruppen.'**
  String get groupsEmpty;

  /// No description provided for @groupsCreate.
  ///
  /// In de, this message translates to:
  /// **'Gruppe erstellen'**
  String get groupsCreate;

  /// No description provided for @groupName.
  ///
  /// In de, this message translates to:
  /// **'Gruppenname'**
  String get groupName;

  /// No description provided for @groupMembers.
  ///
  /// In de, this message translates to:
  /// **'Mitglieder'**
  String get groupMembers;

  /// No description provided for @groupCreateAction.
  ///
  /// In de, this message translates to:
  /// **'Erstellen'**
  String get groupCreateAction;

  /// No description provided for @groupSelectMembers.
  ///
  /// In de, this message translates to:
  /// **'Mitglieder auswählen'**
  String get groupSelectMembers;

  /// No description provided for @groupNoColleagues.
  ///
  /// In de, this message translates to:
  /// **'Keine Kolleginnen und Kollegen mit Schlüsseln verfügbar.'**
  String get groupNoColleagues;

  /// No description provided for @privateChatsTitle.
  ///
  /// In de, this message translates to:
  /// **'Einzelchats'**
  String get privateChatsTitle;

  /// No description provided for @privateChatsSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Unter vier Augen, Ende-zu-Ende verschlüsselt'**
  String get privateChatsSubtitle;

  /// No description provided for @privateChatsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Einzelchats.'**
  String get privateChatsEmpty;

  /// No description provided for @privateChatsEmptyHint.
  ///
  /// In de, this message translates to:
  /// **'Starte einen neuen Chat mit einer Kollegin oder einem Kollegen.'**
  String get privateChatsEmptyHint;

  /// No description provided for @privateChatNew.
  ///
  /// In de, this message translates to:
  /// **'Neuer Chat'**
  String get privateChatNew;

  /// No description provided for @privateChatLastActivity.
  ///
  /// In de, this message translates to:
  /// **'Zuletzt aktiv: {time}'**
  String privateChatLastActivity(String time);

  /// No description provided for @privateChatPick.
  ///
  /// In de, this message translates to:
  /// **'Mit wem möchtest du schreiben?'**
  String get privateChatPick;

  /// No description provided for @privateChatNoColleagues.
  ///
  /// In de, this message translates to:
  /// **'Auf deiner Wache ist sonst niemand für Nachrichten freigeschaltet.'**
  String get privateChatNoColleagues;

  /// No description provided for @privateChatPickNoKey.
  ///
  /// In de, this message translates to:
  /// **'Hat noch keinen Chat-Schlüssel eingerichtet'**
  String get privateChatPickNoKey;

  /// No description provided for @privateChatPickInvalidKey.
  ///
  /// In de, this message translates to:
  /// **'Chat-Schlüssel ist ungültig'**
  String get privateChatPickInvalidKey;

  /// No description provided for @privateChatComposeHint.
  ///
  /// In de, this message translates to:
  /// **'Nachricht schreiben …'**
  String get privateChatComposeHint;

  /// No description provided for @privateChatNoKey.
  ///
  /// In de, this message translates to:
  /// **'{name} hat keinen Chat-Schlüssel. Es wird nichts gesendet, bis der Schlüssel eingerichtet ist.'**
  String privateChatNoKey(String name);

  /// No description provided for @privateChatOwnKeyMismatch.
  ///
  /// In de, this message translates to:
  /// **'Dein Schlüssel auf dem Server passt nicht zu deinem entsperrten Schlüssel. Es wird nichts gesendet. Hast du ihn selbst ersetzt, melde dich ab und wieder an und entsperre den Chat neu. Sonst ändere dein Passwort und sage deinen Kollegen Bescheid.'**
  String get privateChatOwnKeyMismatch;

  /// No description provided for @privateChatParticipantsInvalid.
  ///
  /// In de, this message translates to:
  /// **'Der Server nennt andere Beteiligte als erwartet. Es wird nichts gesendet.'**
  String get privateChatParticipantsInvalid;

  /// No description provided for @pinboardTitle.
  ///
  /// In de, this message translates to:
  /// **'Pinnwand'**
  String get pinboardTitle;

  /// No description provided for @pinboardSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Aushänge und Hinweise für die Wache'**
  String get pinboardSubtitle;

  /// No description provided for @pinboardEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Aushänge an der Pinnwand.'**
  String get pinboardEmpty;

  /// No description provided for @pinboardCreate.
  ///
  /// In de, this message translates to:
  /// **'Aushang anlegen'**
  String get pinboardCreate;

  /// No description provided for @pinboardFieldTitle.
  ///
  /// In de, this message translates to:
  /// **'Titel'**
  String get pinboardFieldTitle;

  /// No description provided for @pinboardFieldBody.
  ///
  /// In de, this message translates to:
  /// **'Text'**
  String get pinboardFieldBody;

  /// No description provided for @pinboardCategory.
  ///
  /// In de, this message translates to:
  /// **'Art'**
  String get pinboardCategory;

  /// No description provided for @pinboardPinned.
  ///
  /// In de, this message translates to:
  /// **'Angepinnt'**
  String get pinboardPinned;

  /// No description provided for @pinboardSave.
  ///
  /// In de, this message translates to:
  /// **'Speichern'**
  String get pinboardSave;

  /// No description provided for @pinboardCancel.
  ///
  /// In de, this message translates to:
  /// **'Abbrechen'**
  String get pinboardCancel;

  /// No description provided for @pinboardCategoryInfo.
  ///
  /// In de, this message translates to:
  /// **'Info'**
  String get pinboardCategoryInfo;

  /// No description provided for @pinboardCategoryImportant.
  ///
  /// In de, this message translates to:
  /// **'Wichtig'**
  String get pinboardCategoryImportant;

  /// No description provided for @pinboardCategoryEvent.
  ///
  /// In de, this message translates to:
  /// **'Termin/Hinweis'**
  String get pinboardCategoryEvent;

  /// No description provided for @pinboardLoadError.
  ///
  /// In de, this message translates to:
  /// **'Pinnwand konnte nicht geladen werden.'**
  String get pinboardLoadError;

  /// No description provided for @pinboardCreated.
  ///
  /// In de, this message translates to:
  /// **'Aushang wurde angelegt.'**
  String get pinboardCreated;

  /// No description provided for @updateTitleAvailable.
  ///
  /// In de, this message translates to:
  /// **'Neue Version verfügbar'**
  String get updateTitleAvailable;

  /// No description provided for @updateTitleRequired.
  ///
  /// In de, this message translates to:
  /// **'Wichtiges Update erforderlich'**
  String get updateTitleRequired;

  /// No description provided for @updateCurrentVersion.
  ///
  /// In de, this message translates to:
  /// **'Aktuelle Version: {version}'**
  String updateCurrentVersion(Object version);

  /// No description provided for @updateNewVersion.
  ///
  /// In de, this message translates to:
  /// **'Neue Version: {version}'**
  String updateNewVersion(Object version);

  /// No description provided for @updateReleasedAt.
  ///
  /// In de, this message translates to:
  /// **'Veröffentlicht am: {date}'**
  String updateReleasedAt(Object date);

  /// No description provided for @updateWhatsNew.
  ///
  /// In de, this message translates to:
  /// **'Was gibt es Neues?'**
  String get updateWhatsNew;

  /// No description provided for @updateRequiredNotice.
  ///
  /// In de, this message translates to:
  /// **'Dieses Update ist erforderlich, um die App weiter nutzen zu können.'**
  String get updateRequiredNotice;

  /// No description provided for @updateForceExplanation.
  ///
  /// In de, this message translates to:
  /// **'Um die App weiter nutzen zu können, musst du auf die neueste Version updaten.'**
  String get updateForceExplanation;

  /// No description provided for @updateRequiredVersion.
  ///
  /// In de, this message translates to:
  /// **'Erforderliche Version: {version}'**
  String updateRequiredVersion(Object version);

  /// No description provided for @updateLater.
  ///
  /// In de, this message translates to:
  /// **'Später erinnern'**
  String get updateLater;

  /// No description provided for @updateSkipVersion.
  ///
  /// In de, this message translates to:
  /// **'Version überspringen'**
  String get updateSkipVersion;

  /// No description provided for @updateOpenFailedTitle.
  ///
  /// In de, this message translates to:
  /// **'Browser lässt sich nicht öffnen'**
  String get updateOpenFailedTitle;

  /// No description provided for @updateOpenFailedMessage.
  ///
  /// In de, this message translates to:
  /// **'Öffne diese Adresse selbst im Browser:'**
  String get updateOpenFailedMessage;

  /// No description provided for @updateRequiredByServer.
  ///
  /// In de, this message translates to:
  /// **'Der Server deiner Wache verlangt eine neuere Version der App. Installiert wird nur von app.katschko.de.'**
  String get updateRequiredByServer;

  /// No description provided for @updateClose.
  ///
  /// In de, this message translates to:
  /// **'Schließen'**
  String get updateClose;

  /// No description provided for @updateDownload.
  ///
  /// In de, this message translates to:
  /// **'Update herunterladen'**
  String get updateDownload;

  /// No description provided for @updateNow.
  ///
  /// In de, this message translates to:
  /// **'Jetzt updaten'**
  String get updateNow;

  /// No description provided for @updateVersionEntry.
  ///
  /// In de, this message translates to:
  /// **'Version {version}'**
  String updateVersionEntry(Object version);

  /// No description provided for @chatKeyChangedSeen.
  ///
  /// In de, this message translates to:
  /// **'Der Schlüssel von {name} hat sich geändert. Vielleicht ein neues Gerät, vielleicht liest jemand anderes mit. Vergleicht die Nummer persönlich oder am Telefon. Bis zu deiner Entscheidung wird nichts gesendet.'**
  String chatKeyChangedSeen(String name);

  /// No description provided for @chatKeyCompared.
  ///
  /// In de, this message translates to:
  /// **'Nummer verglichen, bestätigen'**
  String get chatKeyCompared;

  /// No description provided for @chatKeyUseAnyway.
  ///
  /// In de, this message translates to:
  /// **'Ohne Vergleich verwenden'**
  String get chatKeyUseAnyway;

  /// No description provided for @chatKeyReplaced.
  ///
  /// In de, this message translates to:
  /// **'Ersetzter Schlüssel, noch nicht verglichen: {names}'**
  String chatKeyReplaced(String names);

  /// No description provided for @chatNewPeople.
  ///
  /// In de, this message translates to:
  /// **'Neu dabei: {names}. Neue Nachrichten sind auch für diese Person lesbar.'**
  String chatNewPeople(String names);

  /// No description provided for @chatNewPeopleSeen.
  ///
  /// In de, this message translates to:
  /// **'Gesehen, weiterschreiben'**
  String get chatNewPeopleSeen;

  /// No description provided for @chatCheckFirst.
  ///
  /// In de, this message translates to:
  /// **'Nicht gesendet. Bitte zuerst den Hinweis prüfen.'**
  String get chatCheckFirst;

  /// No description provided for @chatOwnKeyChanged.
  ///
  /// In de, this message translates to:
  /// **'Achtung: Auf dem Server liegt nicht mehr der Schlüssel, den du zuletzt auf diesem Gerät benutzt hast. Hast du ihn nicht selbst ersetzt, ändere dein Passwort, sage deinen Kollegen Bescheid und schreib nichts Vertrauliches.'**
  String get chatOwnKeyChanged;

  /// No description provided for @chatRecipients.
  ///
  /// In de, this message translates to:
  /// **'Geht an: {names}'**
  String chatRecipients(String names);

  /// No description provided for @chatRecipientsMore.
  ///
  /// In de, this message translates to:
  /// **'Geht an: {names} und {count} weitere'**
  String chatRecipientsMore(String names, int count);

  /// No description provided for @chatKeyNotCompared.
  ///
  /// In de, this message translates to:
  /// **'Sicherheitsnummer noch nicht verglichen: {names}. Erst nach dem Vergleich ist sicher, dass niemand sonst mitliest.'**
  String chatKeyNotCompared(String names);

  /// No description provided for @chatPassphraseWeak.
  ///
  /// In de, this message translates to:
  /// **'Deine Passphrase ist kurz oder leicht zu erraten. Wer die Datenbank hat, könnte sie durchprobieren und deine Nachrichten lesen. Ändere sie oben rechts unter „Schlüssel verifizieren“.'**
  String get chatPassphraseWeak;

  /// No description provided for @chatRecipientsNone.
  ///
  /// In de, this message translates to:
  /// **'Niemand außer dir kann das lesen.'**
  String get chatRecipientsNone;

  /// No description provided for @chatReadableByServer.
  ///
  /// In de, this message translates to:
  /// **'Unverschlüsselt: für den Server lesbar'**
  String get chatReadableByServer;

  /// No description provided for @chatPrivacyTitle.
  ///
  /// In de, this message translates to:
  /// **'Wer kann was lesen?'**
  String get chatPrivacyTitle;

  /// No description provided for @chatPrivacyContent.
  ///
  /// In de, this message translates to:
  /// **'Der Inhalt deiner Nachrichten und Bilder ist verschlüsselt gespeichert. Wer den Server betreibt oder Admin ist, kann ihn aus der Datenbank und aus Backups nicht lesen, auch nicht mit einem zurückgesetzten Anmelde-Passwort. Das hängt an deiner Passphrase: Sie muss lang sein und darf niemandem bekannt sein. Ausnahme: Meldet jemand eine Nachricht, bekommen die Admins ihren Text.'**
  String get chatPrivacyContent;

  /// No description provided for @chatPrivacyVisible.
  ///
  /// In de, this message translates to:
  /// **'Sichtbar bleibt: wer wem wann schreibt, wer in welcher Gruppe ist, auf welche Nachricht jemand antwortet, wie die Gruppe heißt und wie groß Nachrichten und Dateien sind.'**
  String get chatPrivacyVisible;

  /// No description provided for @chatPrivacyApp.
  ///
  /// In de, this message translates to:
  /// **'Im Browser kommt auch das Programm selbst vom Server. Wer den Server verändert, könnte dort beim nächsten Laden mitlesen. Für Vertrauliches ist deshalb diese installierte App der stärkere Weg.'**
  String get chatPrivacyApp;

  /// No description provided for @chatPrivacyCompare.
  ///
  /// In de, this message translates to:
  /// **'Vergleicht einmal eure Sicherheitsnummern. Nur so fällt auf, wenn der Server einen falschen Schlüssel unterschiebt.'**
  String get chatPrivacyCompare;

  /// No description provided for @chatPrivacyLost.
  ///
  /// In de, this message translates to:
  /// **'Passphrase vergessen heißt: Alte Nachrichten sind verloren. Niemand kann sie wiederherstellen. Einen neuen Schlüssel erzeugst du im Browser unter Mein Konto → Chat-Schlüssel.'**
  String get chatPrivacyLost;

  /// No description provided for @passphraseRules.
  ///
  /// In de, this message translates to:
  /// **'Mindestens 14 Zeichen, kein bekannter Satz und nicht dein Name. Nimm nicht dein Anmelde-Passwort: Das bekommt der Server bei jeder Anmeldung zu sehen, die Passphrase nie. Schreib sie auf und bewahre sie sicher auf.'**
  String get passphraseRules;

  /// No description provided for @passphraseSuggest.
  ///
  /// In de, this message translates to:
  /// **'Passphrase vorschlagen'**
  String get passphraseSuggest;

  /// No description provided for @passphraseShow.
  ///
  /// In de, this message translates to:
  /// **'Passphrase anzeigen'**
  String get passphraseShow;

  /// No description provided for @passphraseHide.
  ///
  /// In de, this message translates to:
  /// **'Passphrase verbergen'**
  String get passphraseHide;

  /// No description provided for @passphraseTooShort.
  ///
  /// In de, this message translates to:
  /// **'Die Passphrase braucht mindestens 14 Zeichen.'**
  String get passphraseTooShort;

  /// No description provided for @passphraseHasName.
  ///
  /// In de, this message translates to:
  /// **'Bitte nicht deinen Namen oder Benutzernamen verwenden.'**
  String get passphraseHasName;

  /// No description provided for @passphraseCommon.
  ///
  /// In de, this message translates to:
  /// **'Diese Passphrase ist zu leicht zu erraten. Nimm mehrere Wörter ohne Zusammenhang oder einen Vorschlag.'**
  String get passphraseCommon;

  /// No description provided for @passphraseChange.
  ///
  /// In de, this message translates to:
  /// **'Passphrase ändern'**
  String get passphraseChange;

  /// No description provided for @passphraseChangeHint.
  ///
  /// In de, this message translates to:
  /// **'Dein Schlüssel bleibt derselbe, alte Nachrichten bleiben lesbar. Kollegen merken davon nichts.'**
  String get passphraseChangeHint;

  /// No description provided for @passphraseOld.
  ///
  /// In de, this message translates to:
  /// **'Bisherige Passphrase'**
  String get passphraseOld;

  /// No description provided for @passphraseNew.
  ///
  /// In de, this message translates to:
  /// **'Neue Passphrase'**
  String get passphraseNew;

  /// No description provided for @passphraseLoginPassword.
  ///
  /// In de, this message translates to:
  /// **'Anmelde-Passwort'**
  String get passphraseLoginPassword;

  /// No description provided for @passphraseLoginPasswordHint.
  ///
  /// In de, this message translates to:
  /// **'Damit niemand mit deinem offenen Handy die Passphrase ändert.'**
  String get passphraseLoginPasswordHint;

  /// No description provided for @passphraseChangeMissing.
  ///
  /// In de, this message translates to:
  /// **'Bitte alle Felder ausfüllen.'**
  String get passphraseChangeMissing;

  /// No description provided for @passphraseChanging.
  ///
  /// In de, this message translates to:
  /// **'Wird geändert …'**
  String get passphraseChanging;

  /// No description provided for @passphraseChanged.
  ///
  /// In de, this message translates to:
  /// **'Passphrase geändert. Alte Nachrichten bleiben lesbar.'**
  String get passphraseChanged;

  /// No description provided for @passphraseChangeConflict.
  ///
  /// In de, this message translates to:
  /// **'Dein Chat-Schlüssel wurde gerade anderswo geändert. Hier wurde nichts gespeichert. Versuche es noch einmal.'**
  String get passphraseChangeConflict;

  /// No description provided for @keyVerifyTitle.
  ///
  /// In de, this message translates to:
  /// **'Schlüssel verifizieren'**
  String get keyVerifyTitle;

  /// No description provided for @keyVerifyExplanation.
  ///
  /// In de, this message translates to:
  /// **'Vergleiche die Sicherheitsnummern persönlich, am Telefon oder per QR-Scan. Stimmen sie überein, ist der Schlüssel echt. Die Nummer und der QR-Code sind in App und Browser gleich.'**
  String get keyVerifyExplanation;

  /// No description provided for @keyVerifyOwnKey.
  ///
  /// In de, this message translates to:
  /// **'Dein Schlüssel'**
  String get keyVerifyOwnKey;

  /// No description provided for @keyVerifyOwnTag.
  ///
  /// In de, this message translates to:
  /// **'(du)'**
  String get keyVerifyOwnTag;

  /// No description provided for @keyVerifyVerifiedTag.
  ///
  /// In de, this message translates to:
  /// **'verifiziert'**
  String get keyVerifyVerifiedTag;

  /// No description provided for @keyVerifyScanAction.
  ///
  /// In de, this message translates to:
  /// **'Per Scan verifizieren'**
  String get keyVerifyScanAction;

  /// No description provided for @keyVerifyScanTitle.
  ///
  /// In de, this message translates to:
  /// **'Sicherheitsnummer scannen'**
  String get keyVerifyScanTitle;

  /// No description provided for @keyVerifyMatch.
  ///
  /// In de, this message translates to:
  /// **'Die Sicherheitsnummer stimmt mit {name} überein.'**
  String keyVerifyMatch(Object name);

  /// No description provided for @keyVerifyNoMatch.
  ///
  /// In de, this message translates to:
  /// **'Kein Mitglied mit dieser Sicherheitsnummer gefunden.'**
  String get keyVerifyNoMatch;

  /// No description provided for @keyVerifyCopied.
  ///
  /// In de, this message translates to:
  /// **'Sicherheitsnummer kopiert.'**
  String get keyVerifyCopied;

  /// No description provided for @keyVerifyShowQr.
  ///
  /// In de, this message translates to:
  /// **'QR-Code anzeigen'**
  String get keyVerifyShowQr;

  /// No description provided for @keyVerifyConfirmAction.
  ///
  /// In de, this message translates to:
  /// **'Als verifiziert markieren'**
  String get keyVerifyConfirmAction;

  /// No description provided for @keyVerifyRevoke.
  ///
  /// In de, this message translates to:
  /// **'Verifizierung zurückziehen'**
  String get keyVerifyRevoke;

  /// No description provided for @keyVerifyReverified.
  ///
  /// In de, this message translates to:
  /// **'Geänderter Schlüssel von {name} erneut verifiziert.'**
  String keyVerifyReverified(Object name);

  /// No description provided for @keyVerifyChangedTag.
  ///
  /// In de, this message translates to:
  /// **'Schlüssel geändert!'**
  String get keyVerifyChangedTag;

  /// No description provided for @keyVerifyChangedWarning.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, one {{count} verifizierter Schlüssel hat sich geändert} other {{count} verifizierte Schlüssel haben sich geändert}}. Bitte persönlich erneut prüfen.'**
  String keyVerifyChangedWarning(num count);

  /// No description provided for @keyVerifyServerMismatch.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, one {{count} vom Server gemeldete Sicherheitsnummer weicht vom Schlüssel ab} other {{count} vom Server gemeldete Sicherheitsnummern weichen vom Schlüssel ab}}. Mögliche Server-Manipulation – nicht verifizieren.'**
  String keyVerifyServerMismatch(num count);

  /// No description provided for @handoverCreate.
  ///
  /// In de, this message translates to:
  /// **'Neue Übergabe'**
  String get handoverCreate;

  /// No description provided for @handoverCreateHeading.
  ///
  /// In de, this message translates to:
  /// **'Übergabe anlegen'**
  String get handoverCreateHeading;

  /// No description provided for @handoverFieldTitle.
  ///
  /// In de, this message translates to:
  /// **'Titel'**
  String get handoverFieldTitle;

  /// No description provided for @handoverFieldDetails.
  ///
  /// In de, this message translates to:
  /// **'Was ist zu übergeben?'**
  String get handoverFieldDetails;

  /// No description provided for @handoverFieldCategory.
  ///
  /// In de, this message translates to:
  /// **'Bereich'**
  String get handoverFieldCategory;

  /// No description provided for @handoverFieldPriority.
  ///
  /// In de, this message translates to:
  /// **'Dringlichkeit'**
  String get handoverFieldPriority;

  /// No description provided for @handoverTitleRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte einen Titel eingeben.'**
  String get handoverTitleRequired;

  /// No description provided for @handoverDetailsRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte kurz beschreiben, worum es geht.'**
  String get handoverDetailsRequired;

  /// No description provided for @handoverSave.
  ///
  /// In de, this message translates to:
  /// **'Übergabe speichern'**
  String get handoverSave;

  /// No description provided for @handoverCreated.
  ///
  /// In de, this message translates to:
  /// **'Übergabe gespeichert.'**
  String get handoverCreated;

  /// No description provided for @handoverCreateFailed.
  ///
  /// In de, this message translates to:
  /// **'Übergabe konnte nicht gespeichert werden.'**
  String get handoverCreateFailed;

  /// No description provided for @handoverStatusTitle.
  ///
  /// In de, this message translates to:
  /// **'Status'**
  String get handoverStatusTitle;

  /// No description provided for @handoverStatusChanged.
  ///
  /// In de, this message translates to:
  /// **'Status: {status}'**
  String handoverStatusChanged(String status);

  /// No description provided for @handoverStatusFailed.
  ///
  /// In de, this message translates to:
  /// **'Status konnte nicht geändert werden.'**
  String get handoverStatusFailed;

  /// No description provided for @kaffeekasseMyStatus.
  ///
  /// In de, this message translates to:
  /// **'Mein Stand'**
  String get kaffeekasseMyStatus;

  /// No description provided for @kaffeekasseOpen.
  ///
  /// In de, this message translates to:
  /// **'Offen'**
  String get kaffeekasseOpen;

  /// No description provided for @kaffeekasseCredit.
  ///
  /// In de, this message translates to:
  /// **'Guthaben'**
  String get kaffeekasseCredit;

  /// No description provided for @kaffeekasseAllPaid.
  ///
  /// In de, this message translates to:
  /// **'Alles bezahlt'**
  String get kaffeekasseAllPaid;

  /// No description provided for @kaffeekasseNotParticipant.
  ///
  /// In de, this message translates to:
  /// **'Du bist (noch) nicht für den Monatsbeitrag eingetragen. Sprich bitte den Kassenwart an.'**
  String get kaffeekasseNotParticipant;

  /// No description provided for @kaffeekasseMonthsTitle.
  ///
  /// In de, this message translates to:
  /// **'Meine Monate'**
  String get kaffeekasseMonthsTitle;

  /// No description provided for @kaffeekasseMonthPaid.
  ///
  /// In de, this message translates to:
  /// **'bezahlt'**
  String get kaffeekasseMonthPaid;

  /// No description provided for @kaffeekasseMonthOpen.
  ///
  /// In de, this message translates to:
  /// **'offen {amount}'**
  String kaffeekasseMonthOpen(String amount);

  /// No description provided for @kaffeekasseMonthWaived.
  ///
  /// In de, this message translates to:
  /// **'befreit'**
  String get kaffeekasseMonthWaived;

  /// No description provided for @kaffeekasseIPaid.
  ///
  /// In de, this message translates to:
  /// **'Ich habe bezahlt'**
  String get kaffeekasseIPaid;

  /// No description provided for @kaffeekassePayHint.
  ///
  /// In de, this message translates to:
  /// **'Wie das Kreuz in der Mappe: Trag ein, was du in die Kasse gelegt oder überwiesen hast.'**
  String get kaffeekassePayHint;

  /// No description provided for @kaffeekassePayMethod.
  ///
  /// In de, this message translates to:
  /// **'Wie hast du bezahlt?'**
  String get kaffeekassePayMethod;

  /// No description provided for @kaffeekasseMethodCash.
  ///
  /// In de, this message translates to:
  /// **'Bar in die Kasse'**
  String get kaffeekasseMethodCash;

  /// No description provided for @kaffeekasseMethodTransfer.
  ///
  /// In de, this message translates to:
  /// **'Überweisung'**
  String get kaffeekasseMethodTransfer;

  /// No description provided for @kaffeekasseAmount.
  ///
  /// In de, this message translates to:
  /// **'Betrag'**
  String get kaffeekasseAmount;

  /// No description provided for @kaffeekasseAmountInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte einen Betrag zwischen 0,01 und 500 € eingeben.'**
  String get kaffeekasseAmountInvalid;

  /// No description provided for @kaffeekasseNote.
  ///
  /// In de, this message translates to:
  /// **'Notiz (optional)'**
  String get kaffeekasseNote;

  /// No description provided for @kaffeekassePaySubmit.
  ///
  /// In de, this message translates to:
  /// **'Zahlung eintragen'**
  String get kaffeekassePaySubmit;

  /// No description provided for @kaffeekassePaid.
  ///
  /// In de, this message translates to:
  /// **'Danke! Deine Zahlung ist eingetragen.'**
  String get kaffeekassePaid;

  /// No description provided for @kaffeekassePayFailed.
  ///
  /// In de, this message translates to:
  /// **'Zahlung konnte nicht eingetragen werden.'**
  String get kaffeekassePayFailed;

  /// No description provided for @kaffeekasseTransferTitle.
  ///
  /// In de, this message translates to:
  /// **'Überweisen'**
  String get kaffeekasseTransferTitle;

  /// No description provided for @kaffeekasseRecipient.
  ///
  /// In de, this message translates to:
  /// **'Empfänger'**
  String get kaffeekasseRecipient;

  /// No description provided for @kaffeekasseIban.
  ///
  /// In de, this message translates to:
  /// **'IBAN'**
  String get kaffeekasseIban;

  /// No description provided for @kaffeekasseSuggested.
  ///
  /// In de, this message translates to:
  /// **'Betrag'**
  String get kaffeekasseSuggested;

  /// No description provided for @kaffeekasseReference.
  ///
  /// In de, this message translates to:
  /// **'Verwendungszweck'**
  String get kaffeekasseReference;

  /// No description provided for @kaffeekasseOpenPaypal.
  ///
  /// In de, this message translates to:
  /// **'PayPal öffnen'**
  String get kaffeekasseOpenPaypal;

  /// No description provided for @kaffeekasseOpenWero.
  ///
  /// In de, this message translates to:
  /// **'Wero öffnen'**
  String get kaffeekasseOpenWero;

  /// No description provided for @kalenderCreate.
  ///
  /// In de, this message translates to:
  /// **'Termin anlegen'**
  String get kalenderCreate;

  /// No description provided for @kalenderFieldTitle.
  ///
  /// In de, this message translates to:
  /// **'Titel'**
  String get kalenderFieldTitle;

  /// No description provided for @kalenderFieldDescription.
  ///
  /// In de, this message translates to:
  /// **'Beschreibung (optional)'**
  String get kalenderFieldDescription;

  /// No description provided for @kalenderFieldStart.
  ///
  /// In de, this message translates to:
  /// **'Beginn'**
  String get kalenderFieldStart;

  /// No description provided for @kalenderFieldEnd.
  ///
  /// In de, this message translates to:
  /// **'Ende'**
  String get kalenderFieldEnd;

  /// No description provided for @kalenderTitleRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte einen Titel eingeben.'**
  String get kalenderTitleRequired;

  /// No description provided for @kalenderEndBeforeStart.
  ///
  /// In de, this message translates to:
  /// **'Das Ende darf nicht vor dem Beginn liegen.'**
  String get kalenderEndBeforeStart;

  /// No description provided for @kalenderSave.
  ///
  /// In de, this message translates to:
  /// **'Termin speichern'**
  String get kalenderSave;

  /// No description provided for @kalenderCreated.
  ///
  /// In de, this message translates to:
  /// **'Termin gespeichert.'**
  String get kalenderCreated;

  /// No description provided for @kalenderCreateFailed.
  ///
  /// In de, this message translates to:
  /// **'Termin konnte nicht gespeichert werden.'**
  String get kalenderCreateFailed;

  /// No description provided for @defectEdit.
  ///
  /// In de, this message translates to:
  /// **'Bearbeiten'**
  String get defectEdit;

  /// No description provided for @defectUpdated.
  ///
  /// In de, this message translates to:
  /// **'Mangel aktualisiert.'**
  String get defectUpdated;

  /// No description provided for @defectUpdateFailed.
  ///
  /// In de, this message translates to:
  /// **'Mangel konnte nicht aktualisiert werden.'**
  String get defectUpdateFailed;

  /// No description provided for @defectDueClear.
  ///
  /// In de, this message translates to:
  /// **'Frist entfernen'**
  String get defectDueClear;

  /// No description provided for @attachmentPreviewUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Vorschau nicht verfügbar'**
  String get attachmentPreviewUnavailable;

  /// No description provided for @attachmentFileInfo.
  ///
  /// In de, this message translates to:
  /// **'{filename} ({contentType})'**
  String attachmentFileInfo(String filename, String contentType);

  /// No description provided for @sessionInvalidNotice.
  ///
  /// In de, this message translates to:
  /// **'Anmeldung abgelaufen oder widerrufen. Bitte erneut anmelden.'**
  String get sessionInvalidNotice;

  /// No description provided for @sessionNoMembershipNotice.
  ///
  /// In de, this message translates to:
  /// **'Für dieses Konto gibt es keinen aktiven Wachenzugang. Bitte an die Wachenleitung wenden.'**
  String get sessionNoMembershipNotice;

  /// No description provided for @freeTextBoundaryHint.
  ///
  /// In de, this message translates to:
  /// **'Keine Patienten- oder Einsatzdaten eintragen.'**
  String get freeTextBoundaryHint;

  /// No description provided for @handoverNoAutoRetryHint.
  ///
  /// In de, this message translates to:
  /// **'Wird einmal gesendet. Bei einem Fehler bitte die Liste prüfen, bevor du erneut sendest.'**
  String get handoverNoAutoRetryHint;

  /// No description provided for @defectsShowDone.
  ///
  /// In de, this message translates to:
  /// **'Erledigte anzeigen'**
  String get defectsShowDone;

  /// No description provided for @defectsLoadMore.
  ///
  /// In de, this message translates to:
  /// **'Mehr laden'**
  String get defectsLoadMore;

  /// No description provided for @defectsShownOfTotal.
  ///
  /// In de, this message translates to:
  /// **'{shown} von {total} Mängeln'**
  String defectsShownOfTotal(int shown, int total);

  /// No description provided for @kaffeekasseBalanceStation.
  ///
  /// In de, this message translates to:
  /// **'Kassenstand der Wache'**
  String get kaffeekasseBalanceStation;

  /// No description provided for @kaffeekasseBalanceOwn.
  ///
  /// In de, this message translates to:
  /// **'Mein Saldo'**
  String get kaffeekasseBalanceOwn;

  /// No description provided for @checklistRunStart.
  ///
  /// In de, this message translates to:
  /// **'Prüfung starten'**
  String get checklistRunStart;

  /// No description provided for @checklistRunResume.
  ///
  /// In de, this message translates to:
  /// **'Zwischenstand fortsetzen'**
  String get checklistRunResume;

  /// No description provided for @checklistRunAgain.
  ///
  /// In de, this message translates to:
  /// **'Erneut prüfen'**
  String get checklistRunAgain;

  /// No description provided for @checklistItemCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, one {{count} Prüfpunkt} other {{count} Prüfpunkte}}'**
  String checklistItemCount(int count);

  /// No description provided for @checklistRequiredBadge.
  ///
  /// In de, this message translates to:
  /// **'Pflicht'**
  String get checklistRequiredBadge;

  /// No description provided for @checklistRequiredSemantics.
  ///
  /// In de, this message translates to:
  /// **'Pflichtpunkt: {item}'**
  String checklistRequiredSemantics(String item);

  /// No description provided for @checklistLimitsRange.
  ///
  /// In de, this message translates to:
  /// **'Grenzwerte {min} bis {max}'**
  String checklistLimitsRange(String min, String max);

  /// No description provided for @checklistLimitsMin.
  ///
  /// In de, this message translates to:
  /// **'mindestens {min}'**
  String checklistLimitsMin(String min);

  /// No description provided for @checklistLimitsMax.
  ///
  /// In de, this message translates to:
  /// **'höchstens {max}'**
  String checklistLimitsMax(String max);

  /// No description provided for @checklistValueLabel.
  ///
  /// In de, this message translates to:
  /// **'Messwert'**
  String get checklistValueLabel;

  /// No description provided for @checklistValueOutOfLimits.
  ///
  /// In de, this message translates to:
  /// **'Außerhalb der Grenzwerte: Beim Abschluss wird der Punkt „nicht in Ordnung“.'**
  String get checklistValueOutOfLimits;

  /// No description provided for @checklistStatusOk.
  ///
  /// In de, this message translates to:
  /// **'In Ordnung'**
  String get checklistStatusOk;

  /// No description provided for @checklistStatusNotOk.
  ///
  /// In de, this message translates to:
  /// **'Nicht in Ordnung'**
  String get checklistStatusNotOk;

  /// No description provided for @checklistStatusNa.
  ///
  /// In de, this message translates to:
  /// **'Entfällt'**
  String get checklistStatusNa;

  /// No description provided for @checklistStatusOpen.
  ///
  /// In de, this message translates to:
  /// **'nicht bewertet'**
  String get checklistStatusOpen;

  /// No description provided for @checklistReasonRequiredLabel.
  ///
  /// In de, this message translates to:
  /// **'Begründung (Pflicht)'**
  String get checklistReasonRequiredLabel;

  /// No description provided for @checklistFindingLabel.
  ///
  /// In de, this message translates to:
  /// **'Feststellung (optional)'**
  String get checklistFindingLabel;

  /// No description provided for @checklistNoteLabel.
  ///
  /// In de, this message translates to:
  /// **'Notiz zum Lauf (optional)'**
  String get checklistNoteLabel;

  /// No description provided for @checklistSaveDraft.
  ///
  /// In de, this message translates to:
  /// **'Zwischenstand speichern'**
  String get checklistSaveDraft;

  /// No description provided for @checklistDraftSaved.
  ///
  /// In de, this message translates to:
  /// **'Zwischenstand gespeichert. Die nächste Person kann fortsetzen.'**
  String get checklistDraftSaved;

  /// No description provided for @checklistFinish.
  ///
  /// In de, this message translates to:
  /// **'Abschließen'**
  String get checklistFinish;

  /// No description provided for @checklistDraftInfo.
  ///
  /// In de, this message translates to:
  /// **'Zwischenstand vom {time} · {name}'**
  String checklistDraftInfo(String time, String name);

  /// No description provided for @checklistDraftLoaded.
  ///
  /// In de, this message translates to:
  /// **'Zwischenstand vom {time} · {name} geladen.'**
  String checklistDraftLoaded(String time, String name);

  /// No description provided for @checklistDraftLoadFailed.
  ///
  /// In de, this message translates to:
  /// **'Zwischenstand konnte nicht geladen werden: {message}'**
  String checklistDraftLoadFailed(String message);

  /// No description provided for @checklistDraftShared.
  ///
  /// In de, this message translates to:
  /// **'Der Zwischenstand gehört der Wache: Speichern ersetzt ihn für alle.'**
  String get checklistDraftShared;

  /// No description provided for @checklistDraftSaveBlocked.
  ///
  /// In de, this message translates to:
  /// **'„Zwischenstand speichern“ geht erst, wenn der gespeicherte Zwischenstand geladen ist – sonst würde er ungesehen ersetzt.'**
  String get checklistDraftSaveBlocked;

  /// No description provided for @checklistDraftReloadTitle.
  ///
  /// In de, this message translates to:
  /// **'Zwischenstand laden?'**
  String get checklistDraftReloadTitle;

  /// No description provided for @checklistDraftReloadMessage.
  ///
  /// In de, this message translates to:
  /// **'Ein gespeicherter Zwischenstand ersetzt deine bisherigen Eingaben in diesem Lauf.'**
  String get checklistDraftReloadMessage;

  /// No description provided for @checklistDraftReloadConfirm.
  ///
  /// In de, this message translates to:
  /// **'Laden'**
  String get checklistDraftReloadConfirm;

  /// No description provided for @checklistValidationFailed.
  ///
  /// In de, this message translates to:
  /// **'Der Server hat den Lauf nicht angenommen. Deine Eingaben sind erhalten.'**
  String get checklistValidationFailed;

  /// No description provided for @checklistRunDoneTitle.
  ///
  /// In de, this message translates to:
  /// **'Checkliste abgeschlossen'**
  String get checklistRunDoneTitle;

  /// No description provided for @checklistRunResultsTitle.
  ///
  /// In de, this message translates to:
  /// **'Ergebnis wie gespeichert'**
  String get checklistRunResultsTitle;

  /// No description provided for @checklistRunDefectCreated.
  ///
  /// In de, this message translates to:
  /// **'Mangel #{id} angelegt'**
  String checklistRunDefectCreated(int id);

  /// No description provided for @checklistRunDefectLinked.
  ///
  /// In de, this message translates to:
  /// **'Mit offenem Mangel #{id} verknüpft'**
  String checklistRunDefectLinked(int id);

  /// No description provided for @checklistRunOpenDefects.
  ///
  /// In de, this message translates to:
  /// **'Mängel öffnen'**
  String get checklistRunOpenDefects;

  /// No description provided for @checklistRunDone.
  ///
  /// In de, this message translates to:
  /// **'Fertig'**
  String get checklistRunDone;

  /// No description provided for @checklistDiscardTitle.
  ///
  /// In de, this message translates to:
  /// **'Eingaben verwerfen?'**
  String get checklistDiscardTitle;

  /// No description provided for @checklistDiscardMessage.
  ///
  /// In de, this message translates to:
  /// **'Nicht gespeicherte Eingaben gehen verloren. Mit „Zwischenstand speichern“ kann die nächste Person weitermachen.'**
  String get checklistDiscardMessage;

  /// No description provided for @checklistDiscardConfirm.
  ///
  /// In de, this message translates to:
  /// **'Verwerfen'**
  String get checklistDiscardConfirm;

  /// No description provided for @checklistContinueEditing.
  ///
  /// In de, this message translates to:
  /// **'Weiter bearbeiten'**
  String get checklistContinueEditing;

  /// No description provided for @checklistPaperBackfillMarker.
  ///
  /// In de, this message translates to:
  /// **'Nachtrag vom Papierbogen'**
  String get checklistPaperBackfillMarker;

  /// No description provided for @defectQuickTitle.
  ///
  /// In de, this message translates to:
  /// **'Mangel melden'**
  String get defectQuickTitle;

  /// No description provided for @defectQuickForAsset.
  ///
  /// In de, this message translates to:
  /// **'Mangel melden: {asset}'**
  String defectQuickForAsset(String asset);

  /// No description provided for @defectQuickWithPhoto.
  ///
  /// In de, this message translates to:
  /// **'Mangel mit Foto'**
  String get defectQuickWithPhoto;

  /// No description provided for @defectQuickPhotoCamera.
  ///
  /// In de, this message translates to:
  /// **'Foto aufnehmen'**
  String get defectQuickPhotoCamera;

  /// No description provided for @defectQuickPhotoGallery.
  ///
  /// In de, this message translates to:
  /// **'Aus Mediathek'**
  String get defectQuickPhotoGallery;

  /// No description provided for @defectQuickPhotoRemove.
  ///
  /// In de, this message translates to:
  /// **'Foto entfernen'**
  String get defectQuickPhotoRemove;

  /// No description provided for @defectQuickPhotoReady.
  ///
  /// In de, this message translates to:
  /// **'Foto bereit ({size})'**
  String defectQuickPhotoReady(String size);

  /// No description provided for @defectQuickPhotoDownscaled.
  ///
  /// In de, this message translates to:
  /// **'Das Foto wurde für den Versand verkleinert.'**
  String get defectQuickPhotoDownscaled;

  /// No description provided for @defectQuickPhotoUnsupported.
  ///
  /// In de, this message translates to:
  /// **'Dieses Bildformat wird nicht unterstützt (JPEG, PNG oder WebP).'**
  String get defectQuickPhotoUnsupported;

  /// No description provided for @defectQuickPhotoUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Kamera oder Mediathek ist nicht verfügbar.'**
  String get defectQuickPhotoUnavailable;

  /// No description provided for @defectReferenceNone.
  ///
  /// In de, this message translates to:
  /// **'Ohne Bezug'**
  String get defectReferenceNone;

  /// No description provided for @defectReferenceOther.
  ///
  /// In de, this message translates to:
  /// **'Anderer Bezug (Freitext)'**
  String get defectReferenceOther;

  /// No description provided for @defectReferenceText.
  ///
  /// In de, this message translates to:
  /// **'Bezug als Text'**
  String get defectReferenceText;

  /// No description provided for @defectReferenceGroupVehicles.
  ///
  /// In de, this message translates to:
  /// **'Fahrzeuge'**
  String get defectReferenceGroupVehicles;

  /// No description provided for @defectReferenceGroupDevices.
  ///
  /// In de, this message translates to:
  /// **'Geräte'**
  String get defectReferenceGroupDevices;

  /// No description provided for @defectReferenceGroupKeys.
  ///
  /// In de, this message translates to:
  /// **'Schlüssel'**
  String get defectReferenceGroupKeys;

  /// No description provided for @defectReferenceScanQr.
  ///
  /// In de, this message translates to:
  /// **'QR-Code am Fahrzeug oder Gerät scannen'**
  String get defectReferenceScanQr;

  /// No description provided for @defectReferenceQrNoMatch.
  ///
  /// In de, this message translates to:
  /// **'Zu diesem QR-Code gibt es keinen Eintrag in „Geräte & Fahrzeuge“ dieser Wache.'**
  String get defectReferenceQrNoMatch;

  /// No description provided for @defectTitleOptionalLabel.
  ///
  /// In de, this message translates to:
  /// **'Titel (optional)'**
  String get defectTitleOptionalLabel;

  /// No description provided for @defectTitleAutoHint.
  ///
  /// In de, this message translates to:
  /// **'Leer lassen ergibt: {title}'**
  String defectTitleAutoHint(String title);

  /// No description provided for @defectAutoTitle.
  ///
  /// In de, this message translates to:
  /// **'{category}: {reference}'**
  String defectAutoTitle(String category, String reference);

  /// No description provided for @defectAutoTitleNoReference.
  ///
  /// In de, this message translates to:
  /// **'{category}: ohne Bezug'**
  String defectAutoTitleNoReference(String category);

  /// No description provided for @defectNeedsContent.
  ///
  /// In de, this message translates to:
  /// **'Bitte ein Foto, einen Bezug, einen Titel oder eine Beschreibung angeben.'**
  String get defectNeedsContent;

  /// No description provided for @defectDuplicateTitle.
  ///
  /// In de, this message translates to:
  /// **'Bereits gemeldet'**
  String get defectDuplicateTitle;

  /// No description provided for @defectDuplicateCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, one {{count} offener Mangel zu diesem Bezug. Bitte prüfen, ob es derselbe ist.} other {{count} offene Mängel zu diesem Bezug. Bitte prüfen, ob es derselbe ist.}}'**
  String defectDuplicateCount(int count);

  /// No description provided for @defectCreated.
  ///
  /// In de, this message translates to:
  /// **'Mangel angelegt.'**
  String get defectCreated;

  /// No description provided for @defectCreatedWithPhoto.
  ///
  /// In de, this message translates to:
  /// **'Mangel mit Foto angelegt.'**
  String get defectCreatedWithPhoto;

  /// No description provided for @defectCreatedPhotoFailed.
  ///
  /// In de, this message translates to:
  /// **'Mangel angelegt, Foto nicht hochgeladen: {message} Das Foto kann im Mangel erneut hinzugefügt werden.'**
  String defectCreatedPhotoFailed(String message);

  /// No description provided for @defectCategoryVehicle.
  ///
  /// In de, this message translates to:
  /// **'Fahrzeug'**
  String get defectCategoryVehicle;

  /// No description provided for @defectCategoryMaterial.
  ///
  /// In de, this message translates to:
  /// **'Material'**
  String get defectCategoryMaterial;

  /// No description provided for @defectCategorySafety.
  ///
  /// In de, this message translates to:
  /// **'Sicherheit'**
  String get defectCategorySafety;

  /// No description provided for @defectCategoryFacility.
  ///
  /// In de, this message translates to:
  /// **'Gebäude'**
  String get defectCategoryFacility;

  /// No description provided for @defectCategoryKey.
  ///
  /// In de, this message translates to:
  /// **'Schlüssel'**
  String get defectCategoryKey;

  /// No description provided for @defectCategoryDevice.
  ///
  /// In de, this message translates to:
  /// **'Gerät'**
  String get defectCategoryDevice;

  /// No description provided for @defectCategoryTask.
  ///
  /// In de, this message translates to:
  /// **'Aufgabe'**
  String get defectCategoryTask;

  /// No description provided for @defectQrCameraMessage.
  ///
  /// In de, this message translates to:
  /// **'Staffeta nutzt die Kamera hier nur, um den QR-Code am Fahrzeug oder Gerät zu lesen. Es wird dabei kein Foto gespeichert.'**
  String get defectQrCameraMessage;

  /// No description provided for @defectQrScanTitle.
  ///
  /// In de, this message translates to:
  /// **'QR-Code am Fahrzeug oder Gerät'**
  String get defectQrScanTitle;

  /// No description provided for @defectQrScanInvalid.
  ///
  /// In de, this message translates to:
  /// **'Kein QR-Code eines Fahrzeugs oder Geräts dieses Servers.'**
  String get defectQrScanInvalid;

  /// No description provided for @defectQrCameraDenied.
  ///
  /// In de, this message translates to:
  /// **'Ohne Kamerazugriff kannst du den QR-Code nicht scannen. Wähle den Bezug aus der Liste oder aktiviere die Kamera in den Systemeinstellungen.'**
  String get defectQrCameraDenied;

  /// No description provided for @sopScreenTitle.
  ///
  /// In de, this message translates to:
  /// **'Dienstanweisungen lesen'**
  String get sopScreenTitle;

  /// No description provided for @sopStartCardTitle.
  ///
  /// In de, this message translates to:
  /// **'Dienstanweisungen lesen'**
  String get sopStartCardTitle;

  /// No description provided for @sopOpenCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, one {{count} offen} other {{count} offen}}'**
  String sopOpenCount(int count);

  /// No description provided for @sopOverdueCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, one {{count} überfällig} other {{count} überfällig}}'**
  String sopOverdueCount(int count);

  /// No description provided for @sopRevision.
  ///
  /// In de, this message translates to:
  /// **'Version {version}'**
  String sopRevision(String version);

  /// No description provided for @sopDue.
  ///
  /// In de, this message translates to:
  /// **'Lesen bis {date}'**
  String sopDue(String date);

  /// No description provided for @sopOverdue.
  ///
  /// In de, this message translates to:
  /// **'Überfällig seit {date}'**
  String sopOverdue(String date);

  /// No description provided for @sopAcknowledgedAt.
  ///
  /// In de, this message translates to:
  /// **'Bestätigt am {date}'**
  String sopAcknowledgedAt(String date);

  /// No description provided for @sopOpenText.
  ///
  /// In de, this message translates to:
  /// **'Text öffnen'**
  String get sopOpenText;

  /// No description provided for @sopAcknowledge.
  ///
  /// In de, this message translates to:
  /// **'Gelesen und verstanden'**
  String get sopAcknowledge;

  /// No description provided for @sopAckConfirmTitle.
  ///
  /// In de, this message translates to:
  /// **'Lesen bestätigen?'**
  String get sopAckConfirmTitle;

  /// No description provided for @sopAckConfirmMessage.
  ///
  /// In de, this message translates to:
  /// **'Bestätige nur, was du gelesen und verstanden hast. Gespeichert werden Person, Version und Zeitpunkt.'**
  String get sopAckConfirmMessage;

  /// No description provided for @sopAckConfirm.
  ///
  /// In de, this message translates to:
  /// **'Bestätigen'**
  String get sopAckConfirm;

  /// No description provided for @sopAckDone.
  ///
  /// In de, this message translates to:
  /// **'Lesebestätigung gespeichert.'**
  String get sopAckDone;

  /// No description provided for @sopAckNewerVersion.
  ///
  /// In de, this message translates to:
  /// **'Es gibt eine neuere Version. Bitte zuerst die aktuelle Fassung lesen.'**
  String get sopAckNewerVersion;

  /// No description provided for @sopEmptyTitle.
  ///
  /// In de, this message translates to:
  /// **'Alles gelesen'**
  String get sopEmptyTitle;

  /// No description provided for @sopEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine offenen Dienstanweisungen.'**
  String get sopEmpty;

  /// No description provided for @sopUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Dieser Server bietet Lesebestätigungen in der App erst ab Staffeta 0.28.'**
  String get sopUnavailable;

  /// No description provided for @sopShowAcknowledged.
  ///
  /// In de, this message translates to:
  /// **'Auch bestätigte anzeigen'**
  String get sopShowAcknowledged;

  /// No description provided for @sopOpenFailed.
  ///
  /// In de, this message translates to:
  /// **'Die Seite konnte nicht geöffnet werden.'**
  String get sopOpenFailed;

  /// No description provided for @noticesTitle.
  ///
  /// In de, this message translates to:
  /// **'Hinweise'**
  String get noticesTitle;

  /// No description provided for @noticesEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine Hinweise.'**
  String get noticesEmpty;

  /// No description provided for @noticesHint.
  ///
  /// In de, this message translates to:
  /// **'Hinweise erscheinen auch als Benachrichtigung auf dem Gerät und gelten danach als gelesen.'**
  String get noticesHint;

  /// No description provided for @noticeKindVehicleReady.
  ///
  /// In de, this message translates to:
  /// **'Fahrzeugfreigabe'**
  String get noticeKindVehicleReady;

  /// No description provided for @noticeKindCoffeeDue.
  ///
  /// In de, this message translates to:
  /// **'Kaffeekasse'**
  String get noticeKindCoffeeDue;

  /// No description provided for @noticeKindDeadline.
  ///
  /// In de, this message translates to:
  /// **'Frist'**
  String get noticeKindDeadline;

  /// No description provided for @noticeKindDigest.
  ///
  /// In de, this message translates to:
  /// **'Wochenübersicht'**
  String get noticeKindDigest;

  /// No description provided for @noticeKindSop.
  ///
  /// In de, this message translates to:
  /// **'Lesefrist'**
  String get noticeKindSop;

  /// No description provided for @noticeKindMpgTraining.
  ///
  /// In de, this message translates to:
  /// **'MPG-Einweisung'**
  String get noticeKindMpgTraining;

  /// No description provided for @noticeKindChatSecurity.
  ///
  /// In de, this message translates to:
  /// **'Sicherheit im Chat'**
  String get noticeKindChatSecurity;

  /// No description provided for @noticeKindSystemHealth.
  ///
  /// In de, this message translates to:
  /// **'Technik'**
  String get noticeKindSystemHealth;

  /// No description provided for @noticeUnread.
  ///
  /// In de, this message translates to:
  /// **'neu'**
  String get noticeUnread;

  /// No description provided for @noticeOpenInBrowser.
  ///
  /// In de, this message translates to:
  /// **'Im Browser öffnen'**
  String get noticeOpenInBrowser;

  /// No description provided for @handoverPaperBackfill.
  ///
  /// In de, this message translates to:
  /// **'Nachtrag vom Papierbogen'**
  String get handoverPaperBackfill;

  /// No description provided for @handoverPaperBackfillEvent.
  ///
  /// In de, this message translates to:
  /// **'Nachtrag vom Papierbogen · Ereignis {occurred}'**
  String handoverPaperBackfillEvent(String occurred);

  /// No description provided for @handoverPaperBackfillFull.
  ///
  /// In de, this message translates to:
  /// **'Nachtrag vom Papierbogen · Ereignis {occurred} · erfasst {recorded}'**
  String handoverPaperBackfillFull(String occurred, String recorded);

  /// No description provided for @noticeChannelName.
  ///
  /// In de, this message translates to:
  /// **'Hinweise der Wache'**
  String get noticeChannelName;

  /// No description provided for @noticePrivateBody.
  ///
  /// In de, this message translates to:
  /// **'Neuer Hinweis der Wache – Details in der App unter „Hinweise“.'**
  String get noticePrivateBody;

  /// No description provided for @noticeChannelDescription.
  ///
  /// In de, this message translates to:
  /// **'Fristen, Wochenübersicht, Lesefristen und weitere persönliche Hinweise deines Staffeta-Servers.'**
  String get noticeChannelDescription;

  /// No description provided for @accountNotificationsTitle.
  ///
  /// In de, this message translates to:
  /// **'Benachrichtigungen'**
  String get accountNotificationsTitle;

  /// No description provided for @accountNotificationsSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Neue Nachrichten und Hinweise auf diesem Gerät melden, ohne Inhalt der Nachricht. Zustellung über Google oder Apple, jederzeit abschaltbar.'**
  String get accountNotificationsSubtitle;

  /// No description provided for @pushBlockedTitle.
  ///
  /// In de, this message translates to:
  /// **'Benachrichtigungen sind gesperrt'**
  String get pushBlockedTitle;

  /// No description provided for @pushBlockedMessage.
  ///
  /// In de, this message translates to:
  /// **'Dein Gerät lässt für Staffeta keine Benachrichtigungen zu. Erlaube sie in den Einstellungen des Geräts, dann meldet sich Staffeta beim nächsten Öffnen der App dafür an.'**
  String get pushBlockedMessage;

  /// No description provided for @accountNotificationsDemoSubtitle.
  ///
  /// In de, this message translates to:
  /// **'In der Demo sind Push-Benachrichtigungen deaktiviert.'**
  String get accountNotificationsDemoSubtitle;

  /// No description provided for @appUpdateTitle.
  ///
  /// In de, this message translates to:
  /// **'App-Update'**
  String get appUpdateTitle;

  /// No description provided for @appUpdateInstalled.
  ///
  /// In de, this message translates to:
  /// **'Installiert: {version}'**
  String appUpdateInstalled(String version);

  /// No description provided for @appUpdateUpToDate.
  ///
  /// In de, this message translates to:
  /// **'Diese Version ist aktuell.'**
  String get appUpdateUpToDate;

  /// No description provided for @appUpdateAvailable.
  ///
  /// In de, this message translates to:
  /// **'Version {version} ist verfügbar.'**
  String appUpdateAvailable(String version);

  /// No description provided for @appUpdateNeverChecked.
  ///
  /// In de, this message translates to:
  /// **'Noch nicht nach Updates gesucht.'**
  String get appUpdateNeverChecked;

  /// No description provided for @appUpdateCheckFailed.
  ///
  /// In de, this message translates to:
  /// **'Die Suche nach Updates ist fehlgeschlagen. Bitte später erneut versuchen.'**
  String get appUpdateCheckFailed;

  /// No description provided for @appUpdateCheckNow.
  ///
  /// In de, this message translates to:
  /// **'Nach Updates suchen'**
  String get appUpdateCheckNow;

  /// No description provided for @appUpdateChecking.
  ///
  /// In de, this message translates to:
  /// **'Suche läuft …'**
  String get appUpdateChecking;

  /// No description provided for @appUpdateAuto.
  ///
  /// In de, this message translates to:
  /// **'Täglich nach Updates suchen'**
  String get appUpdateAuto;

  /// No description provided for @appUpdateAutoHint.
  ///
  /// In de, this message translates to:
  /// **'Fragt app.katschko.de nach der neuesten Version. Installiert wird nur, wenn du es antippst.'**
  String get appUpdateAutoHint;

  /// No description provided for @appUpdateInstall.
  ///
  /// In de, this message translates to:
  /// **'Aktualisieren'**
  String get appUpdateInstall;

  /// No description provided for @appUpdateLater.
  ///
  /// In de, this message translates to:
  /// **'Später'**
  String get appUpdateLater;

  /// No description provided for @appUpdateCancel.
  ///
  /// In de, this message translates to:
  /// **'Abbrechen'**
  String get appUpdateCancel;

  /// No description provided for @appUpdateClose.
  ///
  /// In de, this message translates to:
  /// **'Schließen'**
  String get appUpdateClose;

  /// No description provided for @appUpdateDownloading.
  ///
  /// In de, this message translates to:
  /// **'Wird geladen: {percent} %'**
  String appUpdateDownloading(int percent);

  /// No description provided for @appUpdateDownloadingUnknown.
  ///
  /// In de, this message translates to:
  /// **'Wird geladen …'**
  String get appUpdateDownloadingUnknown;

  /// No description provided for @appUpdateVerifying.
  ///
  /// In de, this message translates to:
  /// **'Prüfsumme und Signatur werden geprüft …'**
  String get appUpdateVerifying;

  /// No description provided for @appUpdateInstalling.
  ///
  /// In de, this message translates to:
  /// **'Bitte die Rückfrage von Android bestätigen.'**
  String get appUpdateInstalling;

  /// No description provided for @appUpdatePermission.
  ///
  /// In de, this message translates to:
  /// **'Android muss Staffeta erst erlauben, Apps zu installieren. Schalte „Dieser Quelle vertrauen“ ein, komm zurück und tippe erneut auf „Aktualisieren“.'**
  String get appUpdatePermission;

  /// No description provided for @appUpdateOpenSettings.
  ///
  /// In de, this message translates to:
  /// **'Einstellungen öffnen'**
  String get appUpdateOpenSettings;

  /// No description provided for @appUpdateBrowser.
  ///
  /// In de, this message translates to:
  /// **'Im Browser herunterladen'**
  String get appUpdateBrowser;

  /// No description provided for @appUpdateErrorNetwork.
  ///
  /// In de, this message translates to:
  /// **'Der Download ist fehlgeschlagen. Bitte die Verbindung prüfen.'**
  String get appUpdateErrorNetwork;

  /// No description provided for @appUpdateErrorVerify.
  ///
  /// In de, this message translates to:
  /// **'Die Datei hat die Sicherheitsprüfung nicht bestanden und wurde gelöscht.'**
  String get appUpdateErrorVerify;

  /// No description provided for @appUpdateErrorAborted.
  ///
  /// In de, this message translates to:
  /// **'Die Installation wurde abgebrochen.'**
  String get appUpdateErrorAborted;

  /// No description provided for @appUpdateErrorInstall.
  ///
  /// In de, this message translates to:
  /// **'Die Installation ist fehlgeschlagen.'**
  String get appUpdateErrorInstall;

  /// No description provided for @chatPendingWaiting.
  ///
  /// In de, this message translates to:
  /// **'Wartet auf Verbindung'**
  String get chatPendingWaiting;

  /// No description provided for @chatPendingSending.
  ///
  /// In de, this message translates to:
  /// **'Wird gesendet …'**
  String get chatPendingSending;

  /// No description provided for @chatPendingSent.
  ///
  /// In de, this message translates to:
  /// **'Gesendet'**
  String get chatPendingSent;

  /// No description provided for @chatPendingCheck.
  ///
  /// In de, this message translates to:
  /// **'Nicht gesendet. Prüf zuerst den Hinweis über dem Verlauf und sende dann erneut.'**
  String get chatPendingCheck;

  /// No description provided for @chatPendingFailed.
  ///
  /// In de, this message translates to:
  /// **'Nicht gesendet'**
  String get chatPendingFailed;

  /// No description provided for @chatPendingRetry.
  ///
  /// In de, this message translates to:
  /// **'Erneut senden'**
  String get chatPendingRetry;

  /// No description provided for @chatPendingRetryPlain.
  ///
  /// In de, this message translates to:
  /// **'Ohne Zitat senden'**
  String get chatPendingRetryPlain;

  /// No description provided for @chatPendingDiscard.
  ///
  /// In de, this message translates to:
  /// **'Verwerfen'**
  String get chatPendingDiscard;

  /// No description provided for @chatBiometricsInvalid.
  ///
  /// In de, this message translates to:
  /// **'Fingerabdruck oder Gesicht gilt nicht mehr. Entsperre den Chat mit deiner Passphrase.'**
  String get chatBiometricsInvalid;

  /// No description provided for @chatBiometricsFailed.
  ///
  /// In de, this message translates to:
  /// **'Fingerabdruck oder Gesicht ging nicht. Nimm deine Passphrase.'**
  String get chatBiometricsFailed;

  /// No description provided for @chatListTitle.
  ///
  /// In de, this message translates to:
  /// **'Chat'**
  String get chatListTitle;

  /// No description provided for @chatListSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Wache, Gruppen und Einzelchats'**
  String get chatListSubtitle;

  /// No description provided for @chatListLocked.
  ///
  /// In de, this message translates to:
  /// **'Gesperrt. Öffne den Chat und gib deine Passphrase ein.'**
  String get chatListLocked;

  /// No description provided for @chatListBlocked.
  ///
  /// In de, this message translates to:
  /// **'Blockiert'**
  String get chatListBlocked;

  /// No description provided for @chatListUnread.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, one{1 ungelesene Nachricht} other{{count} ungelesene Nachrichten}}'**
  String chatListUnread(int count);

  /// No description provided for @chatListGone.
  ///
  /// In de, this message translates to:
  /// **'Diese Unterhaltung gibt es nicht mehr.'**
  String get chatListGone;

  /// No description provided for @chatToday.
  ///
  /// In de, this message translates to:
  /// **'Heute'**
  String get chatToday;

  /// No description provided for @chatYesterday.
  ///
  /// In de, this message translates to:
  /// **'Gestern'**
  String get chatYesterday;

  /// No description provided for @chatOlder.
  ///
  /// In de, this message translates to:
  /// **'Ältere Nachrichten laden'**
  String get chatOlder;

  /// No description provided for @chatToNewest.
  ///
  /// In de, this message translates to:
  /// **'Zu den neuesten Nachrichten'**
  String get chatToNewest;

  /// No description provided for @chatReply.
  ///
  /// In de, this message translates to:
  /// **'Antworten'**
  String get chatReply;

  /// No description provided for @chatReplyTo.
  ///
  /// In de, this message translates to:
  /// **'Antwort an {name}'**
  String chatReplyTo(String name);

  /// No description provided for @chatReplyToSelf.
  ///
  /// In de, this message translates to:
  /// **'Antwort auf deine Nachricht'**
  String get chatReplyToSelf;

  /// No description provided for @chatReplyCancel.
  ///
  /// In de, this message translates to:
  /// **'Nicht antworten'**
  String get chatReplyCancel;

  /// No description provided for @chatQuoteOlder.
  ///
  /// In de, this message translates to:
  /// **'Ältere Nachricht. Tippe, um sie zu laden.'**
  String get chatQuoteOlder;

  /// No description provided for @chatQuoteGone.
  ///
  /// In de, this message translates to:
  /// **'Nachricht nicht mehr vorhanden'**
  String get chatQuoteGone;

  /// No description provided for @chatActions.
  ///
  /// In de, this message translates to:
  /// **'Nachricht'**
  String get chatActions;

  /// No description provided for @chatCopy.
  ///
  /// In de, this message translates to:
  /// **'Text kopieren'**
  String get chatCopy;

  /// No description provided for @chatCopied.
  ///
  /// In de, this message translates to:
  /// **'Text kopiert'**
  String get chatCopied;

  /// No description provided for @chatDelete.
  ///
  /// In de, this message translates to:
  /// **'Löschen'**
  String get chatDelete;

  /// No description provided for @chatDeleteTitle.
  ///
  /// In de, this message translates to:
  /// **'Nachricht für alle löschen?'**
  String get chatDeleteTitle;

  /// No description provided for @chatDeleteMessage.
  ///
  /// In de, this message translates to:
  /// **'Sie verschwindet bei allen, eine Datei auch. Wer sie schon gelesen hat, kennt sie trotzdem.'**
  String get chatDeleteMessage;

  /// No description provided for @chatReport.
  ///
  /// In de, this message translates to:
  /// **'Melden'**
  String get chatReport;

  /// No description provided for @chatReportTitle.
  ///
  /// In de, this message translates to:
  /// **'Nachricht melden'**
  String get chatReportTitle;

  /// No description provided for @chatReportSent.
  ///
  /// In de, this message translates to:
  /// **'Das wird übermittelt: der Text unten, wer die Nachricht wann geschrieben hat, dein Grund und dein Name. Keine andere Nachricht und keine Datei.'**
  String get chatReportSent;

  /// No description provided for @chatReportReaders.
  ///
  /// In de, this message translates to:
  /// **'Lesen können das die Admins deiner Wache und wer den Server betreibt. Für sie ist der Text dann nicht mehr verschlüsselt.'**
  String get chatReportReaders;

  /// No description provided for @chatReportUnproven.
  ///
  /// In de, this message translates to:
  /// **'Der Text gilt als Angabe von dir, nicht als Beweis. Erledigte Meldungen löscht der Server nach 30 Tagen, alle nach 180 Tagen.'**
  String get chatReportUnproven;

  /// No description provided for @chatReportText.
  ///
  /// In de, this message translates to:
  /// **'Dieser Text wird übermittelt'**
  String get chatReportText;

  /// No description provided for @chatReportNoText.
  ///
  /// In de, this message translates to:
  /// **'Kein Text. Übermittelt werden nur die übrigen Angaben.'**
  String get chatReportNoText;

  /// No description provided for @chatReportReason.
  ///
  /// In de, this message translates to:
  /// **'Warum meldest du sie?'**
  String get chatReportReason;

  /// No description provided for @chatReportPrivacy.
  ///
  /// In de, this message translates to:
  /// **'Patienten-, Einsatz- oder private Daten'**
  String get chatReportPrivacy;

  /// No description provided for @chatReportHarassment.
  ///
  /// In de, this message translates to:
  /// **'Beleidigung oder Bedrohung'**
  String get chatReportHarassment;

  /// No description provided for @chatReportInappropriate.
  ///
  /// In de, this message translates to:
  /// **'Unangemessener Inhalt'**
  String get chatReportInappropriate;

  /// No description provided for @chatReportOther.
  ///
  /// In de, this message translates to:
  /// **'Etwas anderes'**
  String get chatReportOther;

  /// No description provided for @chatReportAction.
  ///
  /// In de, this message translates to:
  /// **'Meldung absenden'**
  String get chatReportAction;

  /// No description provided for @chatReported.
  ///
  /// In de, this message translates to:
  /// **'Gemeldet. Die Admins deiner Wache sehen die Meldung.'**
  String get chatReported;

  /// No description provided for @chatSettings.
  ///
  /// In de, this message translates to:
  /// **'Chat-Einstellungen'**
  String get chatSettings;

  /// No description provided for @chatBiometrics.
  ///
  /// In de, this message translates to:
  /// **'Mit Fingerabdruck oder Gesicht entsperren'**
  String get chatBiometrics;

  /// No description provided for @chatBiometricsHint.
  ///
  /// In de, this message translates to:
  /// **'Dein Chat-Schlüssel liegt dann im Schlüsselspeicher dieses Geräts. Deine Passphrase gilt weiter. Vergiss sie nicht: Ändern sich die hinterlegten Fingerabdrücke oder das Gesicht, brauchst du sie wieder.'**
  String get chatBiometricsHint;

  /// No description provided for @chatBiometricsUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Auf diesem Gerät ist keine sichere Biometrie eingerichtet.'**
  String get chatBiometricsUnavailable;

  /// No description provided for @chatBackground.
  ///
  /// In de, this message translates to:
  /// **'Hintergrund'**
  String get chatBackground;

  /// No description provided for @chatBackgroundHint.
  ///
  /// In de, this message translates to:
  /// **'Gilt nur auf diesem Gerät.'**
  String get chatBackgroundHint;

  /// No description provided for @chatBackgroundNone.
  ///
  /// In de, this message translates to:
  /// **'Ohne'**
  String get chatBackgroundNone;

  /// No description provided for @chatBackgroundNebel.
  ///
  /// In de, this message translates to:
  /// **'Nebel'**
  String get chatBackgroundNebel;

  /// No description provided for @chatBackgroundPapier.
  ///
  /// In de, this message translates to:
  /// **'Papier'**
  String get chatBackgroundPapier;

  /// No description provided for @chatBackgroundHoehenlinien.
  ///
  /// In de, this message translates to:
  /// **'Höhenlinien'**
  String get chatBackgroundHoehenlinien;

  /// No description provided for @chatBackgroundWasser.
  ///
  /// In de, this message translates to:
  /// **'Wasser'**
  String get chatBackgroundWasser;

  /// No description provided for @chatBackgroundBlaetter.
  ///
  /// In de, this message translates to:
  /// **'Blätter'**
  String get chatBackgroundBlaetter;

  /// No description provided for @chatBackgroundDuenen.
  ///
  /// In de, this message translates to:
  /// **'Dünen'**
  String get chatBackgroundDuenen;

  /// No description provided for @chatBlock.
  ///
  /// In de, this message translates to:
  /// **'{name} blockieren'**
  String chatBlock(String name);

  /// No description provided for @chatBlockAction.
  ///
  /// In de, this message translates to:
  /// **'Blockieren'**
  String get chatBlockAction;

  /// No description provided for @chatBlockTitle.
  ///
  /// In de, this message translates to:
  /// **'{name} blockieren?'**
  String chatBlockTitle(String name);

  /// No description provided for @chatBlockMessage.
  ///
  /// In de, this message translates to:
  /// **'Dann könnt ihr euch im Einzelchat beide nicht mehr schreiben. Bisherige Nachrichten bleiben. {name} bekommt keinen Hinweis, eigene Nachrichten kommen aber nicht mehr an. Im Wachenchat und in Gruppen lest ihr euch weiter.'**
  String chatBlockMessage(String name);

  /// No description provided for @chatBlocked.
  ///
  /// In de, this message translates to:
  /// **'Du hast {name} blockiert. Ihr könnt euch hier nicht schreiben.'**
  String chatBlocked(String name);

  /// No description provided for @chatUnblock.
  ///
  /// In de, this message translates to:
  /// **'Freigeben'**
  String get chatUnblock;

  /// No description provided for @tasksTitle.
  ///
  /// In de, this message translates to:
  /// **'Aufgaben'**
  String get tasksTitle;

  /// No description provided for @tasksSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Heute, Woche und Monat abhaken'**
  String get tasksSubtitle;

  /// No description provided for @tasksViewDay.
  ///
  /// In de, this message translates to:
  /// **'Heute'**
  String get tasksViewDay;

  /// No description provided for @tasksViewWeek.
  ///
  /// In de, this message translates to:
  /// **'Woche'**
  String get tasksViewWeek;

  /// No description provided for @tasksViewMonth.
  ///
  /// In de, this message translates to:
  /// **'Monat'**
  String get tasksViewMonth;

  /// No description provided for @tasksDoneOf.
  ///
  /// In de, this message translates to:
  /// **'{done} von {total} erledigt'**
  String tasksDoneOf(int done, int total);

  /// No description provided for @tasksPreviousOpenCount.
  ///
  /// In de, this message translates to:
  /// **'{count} vom Vortag nicht erledigt'**
  String tasksPreviousOpenCount(int count);

  /// No description provided for @tasksNoneToday.
  ///
  /// In de, this message translates to:
  /// **'Heute keine Aufgaben'**
  String get tasksNoneToday;

  /// No description provided for @tasksPreviousOpenTitle.
  ///
  /// In de, this message translates to:
  /// **'Vom Vortag nicht erledigt'**
  String get tasksPreviousOpenTitle;

  /// No description provided for @tasksOpenTitle.
  ///
  /// In de, this message translates to:
  /// **'Offen'**
  String get tasksOpenTitle;

  /// No description provided for @tasksMissedTitle.
  ///
  /// In de, this message translates to:
  /// **'Nicht erledigt'**
  String get tasksMissedTitle;

  /// No description provided for @tasksDoneTitle.
  ///
  /// In de, this message translates to:
  /// **'Erledigt'**
  String get tasksDoneTitle;

  /// No description provided for @tasksBeforeStart.
  ///
  /// In de, this message translates to:
  /// **'Es zählt noch der Aufgabentag {day}. Der neue beginnt um {time} Uhr.'**
  String tasksBeforeStart(String day, String time);

  /// No description provided for @tasksListOf.
  ///
  /// In de, this message translates to:
  /// **'Liste vom {day}'**
  String tasksListOf(String day);

  /// No description provided for @tasksOutdated.
  ///
  /// In de, this message translates to:
  /// **'Stand vom {day}. Bitte neu laden.'**
  String tasksOutdated(String day);

  /// No description provided for @taskStatusDone.
  ///
  /// In de, this message translates to:
  /// **'erledigt'**
  String get taskStatusDone;

  /// No description provided for @taskStatusMissed.
  ///
  /// In de, this message translates to:
  /// **'nicht erledigt'**
  String get taskStatusMissed;

  /// No description provided for @taskStatusLate.
  ///
  /// In de, this message translates to:
  /// **'nachgetragen'**
  String get taskStatusLate;

  /// No description provided for @taskDueDate.
  ///
  /// In de, this message translates to:
  /// **'Frist {date}'**
  String taskDueDate(String date);

  /// No description provided for @tasksWeekNumber.
  ///
  /// In de, this message translates to:
  /// **'KW {week}'**
  String tasksWeekNumber(int week);

  /// No description provided for @tasksPreviousWeek.
  ///
  /// In de, this message translates to:
  /// **'Vorherige Woche'**
  String get tasksPreviousWeek;

  /// No description provided for @tasksNextWeek.
  ///
  /// In de, this message translates to:
  /// **'Nächste Woche'**
  String get tasksNextWeek;

  /// No description provided for @tasksThisWeek.
  ///
  /// In de, this message translates to:
  /// **'Diese Woche'**
  String get tasksThisWeek;

  /// No description provided for @tasksPreviousMonth.
  ///
  /// In de, this message translates to:
  /// **'Vorheriger Monat'**
  String get tasksPreviousMonth;

  /// No description provided for @tasksNextMonth.
  ///
  /// In de, this message translates to:
  /// **'Nächster Monat'**
  String get tasksNextMonth;

  /// No description provided for @tasksThisMonth.
  ///
  /// In de, this message translates to:
  /// **'Dieser Monat'**
  String get tasksThisMonth;

  /// No description provided for @tasksDaySemantics.
  ///
  /// In de, this message translates to:
  /// **'{day}, {done} von {total} erledigt'**
  String tasksDaySemantics(String day, int done, int total);

  /// No description provided for @tasksEmptyTitle.
  ///
  /// In de, this message translates to:
  /// **'Keine Aufgaben'**
  String get tasksEmptyTitle;

  /// No description provided for @tasksEmptyDay.
  ///
  /// In de, this message translates to:
  /// **'Für diesen Tag ist nichts eingetragen.'**
  String get tasksEmptyDay;

  /// No description provided for @tasksEmptyMonth.
  ///
  /// In de, this message translates to:
  /// **'In diesem Monat gibt es keine monatlichen oder einmaligen Aufgaben.'**
  String get tasksEmptyMonth;

  /// No description provided for @tasksMonthHint.
  ///
  /// In de, this message translates to:
  /// **'Tägliche und wöchentliche Aufgaben stehen unter „Woche“.'**
  String get tasksMonthHint;

  /// No description provided for @taskMarkedDone.
  ///
  /// In de, this message translates to:
  /// **'„{title}“ erledigt'**
  String taskMarkedDone(String title);

  /// No description provided for @taskMarkedOpen.
  ///
  /// In de, this message translates to:
  /// **'„{title}“ wieder offen'**
  String taskMarkedOpen(String title);

  /// No description provided for @taskUndo.
  ///
  /// In de, this message translates to:
  /// **'Rückgängig'**
  String get taskUndo;

  /// No description provided for @taskSaveOffline.
  ///
  /// In de, this message translates to:
  /// **'Keine Verbindung: „{title}“ ist nicht gespeichert.'**
  String taskSaveOffline(String title);

  /// No description provided for @taskSaveFailed.
  ///
  /// In de, this message translates to:
  /// **'„{title}“ ist nicht gespeichert: {message}'**
  String taskSaveFailed(String title, String message);

  /// No description provided for @taskSaveGone.
  ///
  /// In de, this message translates to:
  /// **'„{title}“ gibt es nicht mehr oder gilt nicht für diesen Tag.'**
  String taskSaveGone(String title);

  /// No description provided for @taskDoneOtherDay.
  ///
  /// In de, this message translates to:
  /// **'„{title}“ wurde an einem anderen Tag abgehakt und lässt sich nur dort wieder öffnen.'**
  String taskDoneOtherDay(String title);

  /// No description provided for @taskOffline.
  ///
  /// In de, this message translates to:
  /// **'Ohne Verbindung kannst du nichts abhaken.'**
  String get taskOffline;

  /// No description provided for @tasksSignInAgainTitle.
  ///
  /// In de, this message translates to:
  /// **'Neu anmelden'**
  String get tasksSignInAgainTitle;

  /// No description provided for @tasksSignInAgain.
  ///
  /// In de, this message translates to:
  /// **'Bitte melde dich einmal neu an, um die Aufgaben zu sehen.'**
  String get tasksSignInAgain;

  /// No description provided for @tasksUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Gerade nicht abrufbar'**
  String get tasksUnavailable;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
