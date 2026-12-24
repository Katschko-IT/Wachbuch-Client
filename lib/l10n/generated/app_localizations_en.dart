// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Staffeta';

  @override
  String errorSemanticsLabel(String message) {
    return 'Error: $message';
  }

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonSwitch => 'Switch';

  @override
  String get commonSave => 'Save';

  @override
  String get commonClose => 'Close';

  @override
  String get commonRetry => 'Try again';

  @override
  String get noticeSessionExpired =>
      'Your session has expired. Please sign in again.';

  @override
  String get noticeSessionEnded => 'Session ended. Please sign in again.';

  @override
  String get serverSwitchTitle => 'Switch server?';

  @override
  String serverSwitchMessage(String url) {
    return 'A link wants to switch the app to\n$url.\nThe current login will be ended.';
  }

  @override
  String get navOverview => 'Overview';

  @override
  String get navHandovers => 'Handovers';

  @override
  String get navAccount => 'Account';

  @override
  String get refreshTooltip => 'Refresh';

  @override
  String get stationFallback => 'Staffeta';

  @override
  String get sessionExpiredError => 'Login expired or revoked.';

  @override
  String get overviewActiveHandovers => 'Active handovers';

  @override
  String get metricOpen => 'open';

  @override
  String get metricInProgress => 'in progress';

  @override
  String get metricUrgent => 'urgent';

  @override
  String get overviewModulesTitle => 'Modules of this station';

  @override
  String get overviewModulesHint =>
      'Your station and the available modules are loaded automatically from your account.';

  @override
  String get moduleCalendarTitle => 'Calendar';

  @override
  String get moduleCalendarSubtitle => 'Shift schedules and duties';

  @override
  String get moduleCoffeeTitle => 'Coffee fund';

  @override
  String get moduleCoffeeSubtitle => 'Balance and transactions';

  @override
  String get moduleChecklistsTitle => 'Checklists';

  @override
  String get moduleChecklistsSubtitle => 'Tick off items and complete';

  @override
  String get moduleDefectsTitle => 'Defects';

  @override
  String get moduleDefectsSubtitle => 'Open items with owner and due date';

  @override
  String get moduleAssetsTitle => 'Assets';

  @override
  String get moduleAssetsSubtitle =>
      'Vehicle and equipment status at the station';

  @override
  String get moduleReportsTitle => 'Reports';

  @override
  String get moduleReportsSubtitle => 'Defects, due checks and readiness rate';

  @override
  String get quickAccessTitle => 'Quick access';

  @override
  String get defectsTitle => 'Defects';

  @override
  String get defectsHint =>
      'Open station items — keep status and ownership traceable.';

  @override
  String get defectsEmpty => 'No defects for this filter.';

  @override
  String get defectAdd => 'Add defect';

  @override
  String get defectCreateTitle => 'Create defect';

  @override
  String get defectTitleLabel => 'Title';

  @override
  String get defectDescriptionLabel => 'Description';

  @override
  String get defectCategoryLabel => 'Category';

  @override
  String get defectPriorityLabel => 'Priority';

  @override
  String get defectAssetLabel => 'Asset';

  @override
  String get defectOwnerLabel => 'Owner';

  @override
  String get defectOwnerSelf => 'Assign to me';

  @override
  String get defectDueLabel => 'Due';

  @override
  String get defectSetStatus => 'Set status';

  @override
  String get defectStatusWaiting => 'Waiting';

  @override
  String get defectCreateFailed => 'Defect could not be created.';

  @override
  String get defectPhotosTitle => 'Photos';

  @override
  String get defectPhotosHint =>
      'Only photograph the defect condition. Do not photograph patient or incident data.';

  @override
  String get defectPhotosEmpty => 'No photos yet.';

  @override
  String get defectAddPhoto => 'Add photo';

  @override
  String get defectTakePhoto => 'Camera';

  @override
  String get defectChoosePhoto => 'Photo library';

  @override
  String get defectPhotoUploadFailed => 'Photo could not be uploaded.';

  @override
  String get defectPhotoTooLarge => 'The image may be at most 5 MiB.';

  @override
  String get defectPhotoUploaded => 'Photo uploaded.';

  @override
  String get assetsBoardTitle => 'Vehicle & equipment status';

  @override
  String get assetsScreenTitle => 'Assets & status';

  @override
  String get assetsEmpty => 'No assets or pools available.';

  @override
  String get assetStatusReady => 'Ready';

  @override
  String get assetStatusLimited => 'Limited';

  @override
  String get assetStatusDisinfection => 'Disinfection';

  @override
  String get assetStatusWorkshop => 'Workshop';

  @override
  String get assetStatusOutOfService => 'Out of service';

  @override
  String get assetStatusOob => 'Out of service';

  @override
  String get assetStatusUnknown => 'Status unknown';

  @override
  String get inventoryTitle => 'Keys & pools';

  @override
  String get inventoryHint =>
      'Checkout / check-in for pooled devices and keys.';

  @override
  String get inventoryAvailable => 'Available';

  @override
  String get inventoryHolderLabel => 'Held by';

  @override
  String get inventoryCheckout => 'Check out';

  @override
  String get inventoryCheckin => 'Check in';

  @override
  String get checklistIntervalDaily => 'Daily';

  @override
  String get checklistIntervalWeekly => 'Weekly';

  @override
  String get checklistIntervalMonthly => 'Monthly';

  @override
  String get checklistDueToday => 'Due today';

  @override
  String get checklistOverdue => 'Overdue';

  @override
  String get checklistDueSection => 'Due today / overdue';

  @override
  String get reportsTitle => 'Reports';

  @override
  String get reportsHint =>
      'Lightweight station overview without individual performance scoring.';

  @override
  String get reportsOpenDefects => 'Open defects';

  @override
  String get reportsOverdueDefects => 'Overdue defects';

  @override
  String get reportsOverdueChecks => 'Overdue checks';

  @override
  String get reportsAssetReady => 'Assets ready';

  @override
  String get reportsInventoryOut => 'Pools checked out';

  @override
  String get reportsUnacked => 'Unacknowledged handovers';

  @override
  String get reportsOldestOpen => 'Oldest open defect';

  @override
  String get reportsDays => 'days';

  @override
  String get reportsPrivacyHint =>
      'This report supports station organisation and is not intended for individual employee performance scoring.';

  @override
  String get handoverAckButton => 'Acknowledged';

  @override
  String get handoverAckDone => 'Acknowledged by you';

  @override
  String get handoverAckListTitle => 'Acknowledgements';

  @override
  String get handoverAckEmpty => 'Not acknowledged yet.';

  @override
  String get handoverAckFailed => 'Acknowledgement failed.';

  @override
  String get handoverSearchHint => 'Search handovers';

  @override
  String get handoverSearchClear => 'Clear search';

  @override
  String get filterStatus => 'Status';

  @override
  String get filterPriority => 'Priority';

  @override
  String handoversCount(int count, int total) {
    return '$count of $total handovers';
  }

  @override
  String filterSectionLabel(String title) {
    return 'Filter $title';
  }

  @override
  String get handoversNoneActive => 'No active handovers.';

  @override
  String get handoversNoneForFilter => 'No handovers match these filters.';

  @override
  String get handoverUntitled => 'untitled';

  @override
  String get handoverFallback => 'Handover';

  @override
  String handoverOpenSemantics(String title) {
    return 'Open handover $title';
  }

  @override
  String get detailsLoadFailed => 'Details could not be loaded.';

  @override
  String get detailsNoFurtherInfo => 'No further details.';

  @override
  String detailsUpdatedAt(String timestamp) {
    return 'Updated $timestamp';
  }

  @override
  String detailsVersion(String version) {
    return 'Version $version';
  }

  @override
  String get accountLoggedInAs => 'Signed in as';

  @override
  String get accountServer => 'Server';

  @override
  String get accountLicense => 'License';

  @override
  String get accountLicenseValue => 'AGPL-3.0-or-later · Open source';

  @override
  String get accountRefreshProfile => 'Refresh profile';

  @override
  String get accountLogout => 'Sign out';

  @override
  String get accountChangeServer => 'Set up another server';

  @override
  String get accountPrivacy => 'Privacy';

  @override
  String get offlineCacheTitle => 'Offline data';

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
  String get kalenderTitle => 'Calendar';

  @override
  String get kalenderEmpty => 'No upcoming appointments.';

  @override
  String get kalenderEmptyTitle => 'No appointments';

  @override
  String get kalenderEntryFallback => 'Appointment';

  @override
  String get kalenderTimeTbd => 'Time to be announced';

  @override
  String get kalenderAllDay => 'All day';

  @override
  String get kaffeekasseTitle => 'Coffee fund';

  @override
  String get kaffeekasseBalanceLabel => 'Current balance';

  @override
  String get kaffeekasseNegative =>
      'The fund is in the negative – please top up.';

  @override
  String get kaffeekasseLastTransactions => 'Recent transactions';

  @override
  String get kaffeekasseEmptyLedger => 'No transactions yet.';

  @override
  String get kaffeekasseEmptyLedgerTitle => 'No transactions';

  @override
  String get kaffeekasseEntryFallback => 'Transaction';

  @override
  String get checklistenTitle => 'Checklists';

  @override
  String get checklistenEmpty => 'No checklists available.';

  @override
  String get checklistenEmptyTitle => 'No checklists';

  @override
  String get checklistFallback => 'Checklist';

  @override
  String get checklistNoItems => 'No items.';

  @override
  String get checklistCompleteButton => 'Complete checklist';

  @override
  String get checklistItemFallback => 'Item';

  @override
  String checklistCompletedAt(String timestamp) {
    return 'Completed $timestamp';
  }

  @override
  String get loginAppBarTitle => 'Sign in';

  @override
  String get loginChangeServer => 'Change server';

  @override
  String get loginHeading => 'Sign in';

  @override
  String get loginTokenLabel => 'App token (wb_…)';

  @override
  String get loginTokenHelper =>
      'From the web at /konto/api/ – required for MFA';

  @override
  String get loginTokenRequired => 'Token required';

  @override
  String get loginUsername => 'Username';

  @override
  String get loginUsernameRequired => 'Username required';

  @override
  String get loginPassword => 'Password';

  @override
  String get loginPasswordRequired => 'Password required';

  @override
  String get loginShow => 'Show';

  @override
  String get loginHide => 'Hide';

  @override
  String get loginSubmit => 'Sign in';

  @override
  String get loginUseCredentials => 'With username and password';

  @override
  String get loginUseToken => 'Use an app token instead';

  @override
  String get loginTokenPasteHint =>
      'Please paste an app token (from /konto/api/).';

  @override
  String get loginMfaHint =>
      'For two-factor: create an app token on the web under My Account → App Tokens.';

  @override
  String get loginInvalidInput => 'Invalid input.';

  @override
  String get setupServerAddressTitle => 'Server address of your station';

  @override
  String get setupHint => 'Enter the address or scan the QR code from the web.';

  @override
  String get setupAddressLabel => 'Address';

  @override
  String get setupAddressHint => 'https://station.example.org';

  @override
  String get setupScanQr => 'Scan QR code';

  @override
  String get setupAddressRequired => 'Enter an address';

  @override
  String get setupAddressInvalid => 'Invalid address';

  @override
  String get setupConfirm => 'Confirm';

  @override
  String get setupFooter =>
      'Play Store client: connects only to your self-hosted server. Production: HTTPS required.';

  @override
  String get setupDemoButton => 'Try demo mode';

  @override
  String get setupDemoTitle => 'Choose a demo';

  @override
  String get setupDemoSubtitle =>
      'Local sample data without a server — for EMS, fire service, volunteer fire or police.';

  @override
  String get setupDemoRettungsdienst => 'Emergency medical services';

  @override
  String get setupDemoRettungsdienstHint =>
      'Shift handover and equipment at the EMS station';

  @override
  String get setupDemoFeuerwehr => 'Fire service';

  @override
  String get setupDemoFeuerwehrHint =>
      'Station house, vehicles and duty handover';

  @override
  String get setupDemoFfw => 'Volunteer fire service';

  @override
  String get setupDemoFfwHint =>
      'Station house, vehicles and volunteer routines';

  @override
  String get setupDemoPolizei => 'Police';

  @override
  String get setupDemoPolizeiHint =>
      'Station routines, equipment and duty group';

  @override
  String get demoBannerLabel => 'Demo mode';

  @override
  String get demoBannerRettungsdienst => 'EMS';

  @override
  String get demoBannerFeuerwehr => 'Fire service';

  @override
  String get demoBannerFfw => 'Volunteer fire';

  @override
  String get demoBannerPolizei => 'Police';

  @override
  String get qrScanTitle => 'Scan server QR';

  @override
  String get qrScanCameraHint =>
      'The camera is used here only to read the server address. No photos are saved or uploaded during QR scanning.';

  @override
  String get qrScanInvalid => 'Not a valid Staffeta server QR code.';

  @override
  String get qrScanWebHint =>
      'QR from the Staffeta web under My Account → App Tokens';

  @override
  String get qrCameraDialogTitle => 'Camera for QR code';

  @override
  String get qrCameraDialogMessage =>
      'Staffeta needs the camera here solely to scan the QR code containing your station\'s server address. You can also enter the address manually without the camera.';

  @override
  String get qrCameraContinue => 'Continue';

  @override
  String get qrCameraDeniedTitle => 'Camera not enabled';

  @override
  String get qrCameraDeniedMessage =>
      'Without camera access you cannot scan the QR code. Enter the server address manually or enable the camera in the system settings.';

  @override
  String get qrCameraOk => 'OK';

  @override
  String get qrCameraSettings => 'Settings';

  @override
  String get handoverStatusOpen => 'Open';

  @override
  String get handoverStatusInProgress => 'In progress';

  @override
  String get handoverStatusDone => 'Done';

  @override
  String get handoverPriorityNormal => 'Normal';

  @override
  String get handoverPriorityImportant => 'Important';

  @override
  String get handoverPriorityUrgent => 'Urgent';

  @override
  String get handoverCategoryStation => 'Station';

  @override
  String get handoverCategoryVehicle => 'Vehicle status';

  @override
  String get handoverCategoryMaterial => 'Material';

  @override
  String get handoverCategoryTask => 'Open task';

  @override
  String get handoverCategorySafety => 'Safety/defect';

  @override
  String get handoverEnumUnknown => 'Not specified';

  @override
  String get chatTitle => 'Station chat';

  @override
  String get chatSubtitle => 'End-to-end encrypted';

  @override
  String get chatSetupTitle => 'Set up chat keys';

  @override
  String get chatSetupHint =>
      'Choose a passphrase. It protects your private key and is never sent to the server.';

  @override
  String get chatSetupAction => 'Create keys';

  @override
  String get chatUnlockTitle => 'Unlock chat';

  @override
  String get chatUnlockHint =>
      'Enter your passphrase to read and write encrypted messages.';

  @override
  String get chatUnlockAction => 'Unlock';

  @override
  String get chatPassphrase => 'Passphrase';

  @override
  String get chatWrongPassphrase => 'Wrong passphrase or damaged key.';

  @override
  String get chatComposeHint => 'Short message to the station …';

  @override
  String get chatSend => 'Send';

  @override
  String get chatEmpty => 'No messages yet.';

  @override
  String get chatUnreadable => 'Message not readable (no key for you).';

  @override
  String get chatLoadError => 'Could not load the chat.';

  @override
  String get chatMe => 'Me';

  @override
  String get groupsTitle => 'Groups';

  @override
  String get groupsSubtitle => 'Group chats (end-to-end)';

  @override
  String get groupsEmpty => 'No groups yet.';

  @override
  String get groupsCreate => 'Create group';

  @override
  String get groupName => 'Group name';

  @override
  String get groupMembers => 'Members';

  @override
  String get groupCreateAction => 'Create';

  @override
  String get groupSelectMembers => 'Select members';

  @override
  String get groupNoColleagues => 'No colleagues with keys available.';

  @override
  String get pinboardTitle => 'Pinboard';

  @override
  String get pinboardSubtitle => 'Notices and hints for the station';

  @override
  String get pinboardEmpty => 'No notices on the pinboard yet.';

  @override
  String get pinboardCreate => 'New notice';

  @override
  String get pinboardFieldTitle => 'Title';

  @override
  String get pinboardFieldBody => 'Text';

  @override
  String get pinboardCategory => 'Type';

  @override
  String get pinboardPinned => 'Pinned';

  @override
  String get pinboardSave => 'Save';

  @override
  String get pinboardCancel => 'Cancel';

  @override
  String get pinboardCategoryInfo => 'Info';

  @override
  String get pinboardCategoryImportant => 'Important';

  @override
  String get pinboardCategoryEvent => 'Event/Note';

  @override
  String get pinboardLoadError => 'Could not load the pinboard.';

  @override
  String get pinboardCreated => 'Notice created.';

  @override
  String get updateTitleAvailable => 'New version available';

  @override
  String get updateTitleRequired => 'Important update required';

  @override
  String updateCurrentVersion(Object version) {
    return 'Current version: $version';
  }

  @override
  String updateNewVersion(Object version) {
    return 'New version: $version';
  }

  @override
  String updateReleasedAt(Object date) {
    return 'Released on: $date';
  }

  @override
  String get updateWhatsNew => 'What\'s new?';

  @override
  String get updateRequiredNotice =>
      'This update is required to continue using the app.';

  @override
  String get updateForceExplanation =>
      'To continue using the app, you need to update to the latest version.';

  @override
  String updateRequiredVersion(Object version) {
    return 'Required version: $version';
  }

  @override
  String get updateLater => 'Remind me later';

  @override
  String get updateClose => 'Close';

  @override
  String get updateDownload => 'Download update';

  @override
  String get updateNow => 'Update now';

  @override
  String updateVersionEntry(Object version) {
    return 'Version $version';
  }

  @override
  String get keyVerifyTitle => 'Verify keys';

  @override
  String get keyVerifyExplanation =>
      'Compare your key fingerprint with your colleagues\' — in person or by scanning a QR code. Matching fingerprints mean the key is genuine.';

  @override
  String get keyVerifyOwnKey => 'Your key';

  @override
  String get keyVerifyOwnTag => '(you)';

  @override
  String get keyVerifyVerifiedTag => 'verified';

  @override
  String get keyVerifyScanAction => 'Verify by scan';

  @override
  String get keyVerifyScanTitle => 'Scan fingerprint';

  @override
  String keyVerifyMatch(Object name) {
    return 'Fingerprint matches $name.';
  }

  @override
  String get keyVerifyNoMatch => 'No member with this fingerprint found.';

  @override
  String get keyVerifyCopied => 'Fingerprint copied.';

  @override
  String get keyVerifyShowQr => 'Show QR code';

  @override
  String get keyVerifyConfirmAction => 'Mark as verified';

  @override
  String get keyVerifyRevoke => 'Revoke verification';

  @override
  String keyVerifyReverified(Object name) {
    return 'Changed key of $name verified again.';
  }

  @override
  String get keyVerifyChangedTag => 'Key changed!';

  @override
  String keyVerifyChangedWarning(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count verified keys have changed',
      one: '$count verified key has changed',
    );
    return '$_temp0. Please compare again in person.';
  }

  @override
  String keyVerifyServerMismatch(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count server-reported fingerprints disagree with the key',
      one: '$count server-reported fingerprint disagrees with the key',
    );
    return '$_temp0. Possible server tampering – do not verify.';
  }

  @override
  String get handoverCreate => 'New handover';

  @override
  String get handoverCreateHeading => 'Create handover';

  @override
  String get handoverFieldTitle => 'Title';

  @override
  String get handoverFieldDetails => 'What needs to be handed over?';

  @override
  String get handoverFieldCategory => 'Area';

  @override
  String get handoverFieldPriority => 'Urgency';

  @override
  String get handoverTitleRequired => 'Please enter a title.';

  @override
  String get handoverDetailsRequired =>
      'Please briefly describe what it is about.';

  @override
  String get handoverSave => 'Save handover';

  @override
  String get handoverCreated => 'Handover saved.';

  @override
  String get handoverCreateFailed => 'Handover could not be saved.';

  @override
  String get handoverStatusTitle => 'Status';

  @override
  String handoverStatusChanged(String status) {
    return 'Status: $status';
  }

  @override
  String get handoverStatusFailed => 'Status could not be changed.';

  @override
  String get kaffeekasseMyStatus => 'My balance';

  @override
  String get kaffeekasseOpen => 'Outstanding';

  @override
  String get kaffeekasseCredit => 'Credit';

  @override
  String get kaffeekasseAllPaid => 'All paid';

  @override
  String get kaffeekasseNotParticipant =>
      'You are not (yet) registered for the monthly fee. Please talk to the treasurer.';

  @override
  String get kaffeekasseMonthsTitle => 'My months';

  @override
  String get kaffeekasseMonthPaid => 'paid';

  @override
  String kaffeekasseMonthOpen(String amount) {
    return '$amount open';
  }

  @override
  String get kaffeekasseMonthWaived => 'waived';

  @override
  String get kaffeekasseIPaid => 'I have paid';

  @override
  String get kaffeekassePayHint =>
      'Like the tick in the ledger book: record what you put in the cash box or transferred.';

  @override
  String get kaffeekassePayMethod => 'How did you pay?';

  @override
  String get kaffeekasseMethodCash => 'Cash into the box';

  @override
  String get kaffeekasseMethodTransfer => 'Bank transfer';

  @override
  String get kaffeekasseAmount => 'Amount';

  @override
  String get kaffeekasseAmountInvalid =>
      'Please enter an amount between €0.01 and €500.';

  @override
  String get kaffeekasseNote => 'Note (optional)';

  @override
  String get kaffeekassePaySubmit => 'Record payment';

  @override
  String get kaffeekassePaid => 'Thank you! Your payment has been recorded.';

  @override
  String get kaffeekassePayFailed => 'Payment could not be recorded.';

  @override
  String get kaffeekasseTransferTitle => 'Bank transfer';

  @override
  String get kaffeekasseRecipient => 'Recipient';

  @override
  String get kaffeekasseIban => 'IBAN';

  @override
  String get kaffeekasseSuggested => 'Amount';

  @override
  String get kaffeekasseReference => 'Reference';

  @override
  String get kaffeekasseOpenPaypal => 'Open PayPal';

  @override
  String get kaffeekasseOpenWero => 'Open Wero';

  @override
  String get kalenderCreate => 'Add event';

  @override
  String get kalenderFieldTitle => 'Title';

  @override
  String get kalenderFieldDescription => 'Description (optional)';

  @override
  String get kalenderFieldStart => 'Start';

  @override
  String get kalenderFieldEnd => 'End';

  @override
  String get kalenderTitleRequired => 'Please enter a title.';

  @override
  String get kalenderEndBeforeStart => 'The end must not be before the start.';

  @override
  String get kalenderSave => 'Save event';

  @override
  String get kalenderCreated => 'Event saved.';

  @override
  String get kalenderCreateFailed => 'Event could not be saved.';

  @override
  String get defectEdit => 'Edit';

  @override
  String get defectUpdated => 'Defect updated.';

  @override
  String get defectUpdateFailed => 'Defect could not be updated.';

  @override
  String get defectDueClear => 'Remove deadline';

  @override
  String get attachmentPreviewUnavailable => 'Preview not available';

  @override
  String attachmentFileInfo(String filename, String contentType) {
    return '$filename ($contentType)';
  }

  @override
  String get sessionInvalidNotice =>
      'Your sign-in expired or was revoked. Please sign in again.';

  @override
  String get sessionNoMembershipNotice =>
      'This account has no active station access. Please contact your station management.';

  @override
  String get freeTextBoundaryHint => 'Do not enter patient or mission data.';

  @override
  String get handoverNoAutoRetryHint =>
      'Sent once. If an error occurs, please check the list before sending again.';

  @override
  String get defectsShowDone => 'Show completed';

  @override
  String get defectsLoadMore => 'Load more';

  @override
  String defectsShownOfTotal(int shown, int total) {
    return '$shown of $total defects';
  }

  @override
  String get kaffeekasseBalanceStation => 'Station fund balance';

  @override
  String get kaffeekasseBalanceOwn => 'My balance';

  @override
  String get checklistRunStart => 'Start check';

  @override
  String get checklistRunResume => 'Resume saved progress';

  @override
  String get checklistRunAgain => 'Check again';

  @override
  String checklistItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '$count item',
    );
    return '$_temp0';
  }

  @override
  String get checklistRequiredBadge => 'Required';

  @override
  String checklistRequiredSemantics(String item) {
    return 'Required item: $item';
  }

  @override
  String checklistLimitsRange(String min, String max) {
    return 'Limits $min to $max';
  }

  @override
  String checklistLimitsMin(String min) {
    return 'at least $min';
  }

  @override
  String checklistLimitsMax(String max) {
    return 'at most $max';
  }

  @override
  String get checklistValueLabel => 'Measured value';

  @override
  String get checklistValueOutOfLimits =>
      'Outside the limits: the item is marked “not OK” when you finish.';

  @override
  String get checklistStatusOk => 'OK';

  @override
  String get checklistStatusNotOk => 'Not OK';

  @override
  String get checklistStatusNa => 'Not applicable';

  @override
  String get checklistStatusOpen => 'not rated';

  @override
  String get checklistReasonRequiredLabel => 'Reason (required)';

  @override
  String get checklistFindingLabel => 'Finding (optional)';

  @override
  String get checklistNoteLabel => 'Note for this run (optional)';

  @override
  String get checklistSaveDraft => 'Save progress';

  @override
  String get checklistDraftSaved =>
      'Progress saved. The next person can continue.';

  @override
  String get checklistFinish => 'Finish';

  @override
  String checklistDraftInfo(String time, String name) {
    return 'Saved progress from $time · $name';
  }

  @override
  String checklistDraftLoaded(String time, String name) {
    return 'Loaded saved progress from $time · $name.';
  }

  @override
  String checklistDraftLoadFailed(String message) {
    return 'Saved progress could not be loaded: $message';
  }

  @override
  String get checklistDraftShared =>
      'Saved progress belongs to the station: saving replaces it for everyone.';

  @override
  String get checklistDraftSaveBlocked =>
      '“Save progress” is available once the saved progress has loaded – otherwise it would be replaced unseen.';

  @override
  String get checklistDraftReloadTitle => 'Load saved progress?';

  @override
  String get checklistDraftReloadMessage =>
      'Saved progress replaces what you have entered in this run.';

  @override
  String get checklistDraftReloadConfirm => 'Load';

  @override
  String get checklistValidationFailed =>
      'The server did not accept the run. Your input is kept.';

  @override
  String get checklistRunDoneTitle => 'Checklist completed';

  @override
  String get checklistRunResultsTitle => 'Result as stored';

  @override
  String checklistRunDefectCreated(int id) {
    return 'Defect #$id created';
  }

  @override
  String checklistRunDefectLinked(int id) {
    return 'Linked to open defect #$id';
  }

  @override
  String get checklistRunOpenDefects => 'Open defects';

  @override
  String get checklistRunDone => 'Done';

  @override
  String get checklistDiscardTitle => 'Discard input?';

  @override
  String get checklistDiscardMessage =>
      'Unsaved input will be lost. With “Save progress” the next person can continue.';

  @override
  String get checklistDiscardConfirm => 'Discard';

  @override
  String get checklistContinueEditing => 'Keep editing';

  @override
  String get checklistPaperBackfillMarker => 'Paper backfill';

  @override
  String get defectQuickTitle => 'Report defect';

  @override
  String defectQuickForAsset(String asset) {
    return 'Report defect: $asset';
  }

  @override
  String get defectQuickWithPhoto => 'Defect with photo';

  @override
  String get defectQuickPhotoCamera => 'Take photo';

  @override
  String get defectQuickPhotoGallery => 'From library';

  @override
  String get defectQuickPhotoRemove => 'Remove photo';

  @override
  String defectQuickPhotoReady(String size) {
    return 'Photo ready ($size)';
  }

  @override
  String get defectQuickPhotoDownscaled =>
      'The photo was reduced in size for upload.';

  @override
  String get defectQuickPhotoUnsupported =>
      'This image format is not supported (JPEG, PNG or WebP).';

  @override
  String get defectQuickPhotoUnavailable =>
      'Camera or photo library is not available.';

  @override
  String get defectReferenceNone => 'No reference';

  @override
  String get defectReferenceOther => 'Other reference (free text)';

  @override
  String get defectReferenceText => 'Reference as text';

  @override
  String get defectReferenceGroupVehicles => 'Vehicles';

  @override
  String get defectReferenceGroupDevices => 'Devices';

  @override
  String get defectReferenceGroupKeys => 'Keys';

  @override
  String get defectReferenceScanQr => 'Scan QR code on vehicle or device';

  @override
  String get defectReferenceQrNoMatch =>
      'There is no entry for this QR code in this station\'s vehicles and devices.';

  @override
  String get defectTitleOptionalLabel => 'Title (optional)';

  @override
  String defectTitleAutoHint(String title) {
    return 'If left empty: $title';
  }

  @override
  String defectAutoTitle(String category, String reference) {
    return '$category: $reference';
  }

  @override
  String defectAutoTitleNoReference(String category) {
    return '$category: no reference';
  }

  @override
  String get defectNeedsContent =>
      'Please add a photo, a reference, a title or a description.';

  @override
  String get defectDuplicateTitle => 'Already reported';

  @override
  String defectDuplicateCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count open defects for this reference. Please check whether it is the same one.',
      one:
          '$count open defect for this reference. Please check whether it is the same one.',
    );
    return '$_temp0';
  }

  @override
  String get defectCreated => 'Defect created.';

  @override
  String get defectCreatedWithPhoto => 'Defect created with photo.';

  @override
  String defectCreatedPhotoFailed(String message) {
    return 'Defect created, photo not uploaded: $message You can add the photo again in the defect.';
  }

  @override
  String get defectCategoryVehicle => 'Vehicle';

  @override
  String get defectCategoryMaterial => 'Material';

  @override
  String get defectCategorySafety => 'Safety';

  @override
  String get defectCategoryFacility => 'Building';

  @override
  String get defectCategoryKey => 'Key';

  @override
  String get defectCategoryDevice => 'Device';

  @override
  String get defectCategoryTask => 'Task';

  @override
  String get defectQrCameraMessage =>
      'Staffeta uses the camera here only to read the QR code on the vehicle or device. No photo is stored.';

  @override
  String get defectQrScanTitle => 'QR code on vehicle or device';

  @override
  String get defectQrScanInvalid =>
      'Not a QR code of a vehicle or device on this server.';

  @override
  String get defectQrCameraDenied =>
      'Without camera access you cannot scan the QR code. Choose the reference from the list or allow the camera in the system settings.';

  @override
  String get sopScreenTitle => 'Work instructions to read';

  @override
  String get sopStartCardTitle => 'Work instructions to read';

  @override
  String sopOpenCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count open',
      one: '$count open',
    );
    return '$_temp0';
  }

  @override
  String sopOverdueCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count overdue',
      one: '$count overdue',
    );
    return '$_temp0';
  }

  @override
  String sopRevision(String version) {
    return 'Version $version';
  }

  @override
  String sopDue(String date) {
    return 'Read by $date';
  }

  @override
  String sopOverdue(String date) {
    return 'Overdue since $date';
  }

  @override
  String sopAcknowledgedAt(String date) {
    return 'Confirmed on $date';
  }

  @override
  String get sopOpenText => 'Open text';

  @override
  String get sopAcknowledge => 'Read and understood';

  @override
  String get sopAckConfirmTitle => 'Confirm reading?';

  @override
  String get sopAckConfirmMessage =>
      'Only confirm what you have read and understood. Your name, the version and the time are stored.';

  @override
  String get sopAckConfirm => 'Confirm';

  @override
  String get sopAckDone => 'Read confirmation saved.';

  @override
  String get sopAckNewerVersion =>
      'There is a newer version. Please read the current version first.';

  @override
  String get sopEmptyTitle => 'All read';

  @override
  String get sopEmpty => 'No open work instructions.';

  @override
  String get sopUnavailable =>
      'This server offers read confirmations in the app from Staffeta 0.28.';

  @override
  String get sopShowAcknowledged => 'Show confirmed ones too';

  @override
  String get sopOpenFailed => 'The page could not be opened.';

  @override
  String get noticesTitle => 'Notices';

  @override
  String get noticesEmpty => 'No notices.';

  @override
  String get noticesHint =>
      'Notices also appear as device notifications and count as read afterwards.';

  @override
  String get noticeKindVehicleReady => 'Vehicle release';

  @override
  String get noticeKindCoffeeDue => 'Coffee fund';

  @override
  String get noticeKindDeadline => 'Deadline';

  @override
  String get noticeKindDigest => 'Weekly overview';

  @override
  String get noticeKindSop => 'Reading deadline';

  @override
  String get noticeKindMpgTraining => 'Device training';

  @override
  String get noticeKindSystemHealth => 'System';

  @override
  String get noticeUnread => 'new';

  @override
  String get noticeOpenInBrowser => 'Open in browser';

  @override
  String get handoverPaperBackfill => 'Paper backfill';

  @override
  String handoverPaperBackfillEvent(String occurred) {
    return 'Paper backfill · event $occurred';
  }

  @override
  String handoverPaperBackfillFull(String occurred, String recorded) {
    return 'Paper backfill · event $occurred · recorded $recorded';
  }

  @override
  String get noticeChannelName => 'Station notices';

  @override
  String get noticePrivateBody =>
      'New notice from your station – details in the app under “Notices”.';

  @override
  String get noticeChannelDescription =>
      'Deadlines, weekly overview, reading deadlines and other personal notices from your Staffeta server.';

  @override
  String get accountNotificationsTitle => 'Notifications';

  @override
  String get accountNotificationsSubtitle =>
      'Receive push notices via the Staffeta relay for this account (can be turned off at any time).';

  @override
  String get accountNotificationsDemoSubtitle =>
      'Push notifications are disabled in demo mode.';

  @override
  String get appUpdateTitle => 'App update';

  @override
  String appUpdateInstalled(String version) {
    return 'Installed: $version';
  }

  @override
  String get appUpdateUpToDate => 'This version is up to date.';

  @override
  String appUpdateAvailable(String version) {
    return 'Version $version is available.';
  }

  @override
  String get appUpdateNeverChecked => 'Not checked for updates yet.';

  @override
  String get appUpdateCheckFailed =>
      'Checking for updates failed. Please try again later.';

  @override
  String get appUpdateCheckNow => 'Check for updates';

  @override
  String get appUpdateChecking => 'Checking …';

  @override
  String get appUpdateAuto => 'Check for updates daily';

  @override
  String get appUpdateAutoHint =>
      'Asks app.katschko.de for the latest version. Nothing is installed unless you tap it.';

  @override
  String get appUpdateInstall => 'Update';

  @override
  String get appUpdateLater => 'Later';

  @override
  String get appUpdateCancel => 'Cancel';

  @override
  String get appUpdateClose => 'Close';

  @override
  String appUpdateDownloading(int percent) {
    return 'Downloading: $percent%';
  }

  @override
  String get appUpdateDownloadingUnknown => 'Downloading …';

  @override
  String get appUpdateVerifying => 'Verifying checksum and signature …';

  @override
  String get appUpdateInstalling => 'Please confirm the Android prompt.';

  @override
  String get appUpdatePermission =>
      'Android must first allow Staffeta to install apps. Turn on “Allow from this source”, come back and tap “Update” again.';

  @override
  String get appUpdateOpenSettings => 'Open settings';

  @override
  String get appUpdateBrowser => 'Download in browser';

  @override
  String get appUpdateErrorNetwork =>
      'The download failed. Please check your connection.';

  @override
  String get appUpdateErrorVerify =>
      'The file did not pass the security check and was deleted.';

  @override
  String get appUpdateErrorAborted => 'The installation was cancelled.';

  @override
  String get appUpdateErrorInstall => 'The installation failed.';
}
