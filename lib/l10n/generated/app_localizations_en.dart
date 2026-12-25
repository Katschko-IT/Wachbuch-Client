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
  String get linkConfirmTitle => 'Connect to this server?';

  @override
  String get linkConfirmMessage =>
      'A link wants to connect Staffeta to this server:';

  @override
  String get linkConfirmLogout => 'You will be signed out on this device.';

  @override
  String get linkConfirmPairing =>
      'You will then be signed in with the account from the pairing code.';

  @override
  String get linkConfirmHint =>
      'Only confirm if the link or QR code comes from your station.';

  @override
  String get linkConfirmAction => 'Connect';

  @override
  String get linkPinRejectedTitle => 'Link not applied';

  @override
  String linkPinRejectedMessage(String server) {
    return 'The link contains a different certificate fingerprint for $server than before. For security reasons Staffeta does not change it through a link. If the certificate was renewed, set up the server again in the app and scan your station\'s QR code there.';
  }

  @override
  String get pairingFailedTitle => 'Pairing failed';

  @override
  String pairingFailedMessage(String error) {
    return '$error Please create a new QR code on the station terminal.';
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
  String get accountMine => 'My account';

  @override
  String get accountMineDemo => 'Not available in the demo.';

  @override
  String get accountMineOffline => 'Only with a connection to the server.';

  @override
  String get accountMineOfflineBody =>
      'Your account cannot be changed without a connection to the server.';

  @override
  String get accountMineUnsupported =>
      'Your server does not support changing the account in the app yet. You can already do it in the browser.';

  @override
  String get accountMineReadOnly =>
      'This sign-in may only view your account. Sign out of the app and back in once, then you can change it here. Shared accounts cannot be changed.';

  @override
  String get accountMineLoadFailed => 'Your account could not be loaded.';

  @override
  String get accountMineOpenWeb => 'Open account in browser';

  @override
  String accountMineUsername(String username) {
    return 'Username: $username';
  }

  @override
  String get accountPicture => 'Profile picture';

  @override
  String get accountPictureHint =>
      'Your team can see your picture. The app shrinks it before sending and removes the location and camera data.';

  @override
  String get accountPictureNone => 'No profile picture';

  @override
  String get accountPictureTake => 'Take photo';

  @override
  String get accountPictureChoose => 'Choose from library';

  @override
  String get accountPictureRemove => 'Remove picture';

  @override
  String get accountPictureRemoveConfirm =>
      'Really remove your profile picture?';

  @override
  String get accountPictureSaved => 'Profile picture saved.';

  @override
  String get accountPictureRemoved => 'Profile picture removed.';

  @override
  String get accountPictureUnsupported => 'This image format cannot be used.';

  @override
  String get accountDetails => 'Personal details';

  @override
  String get accountFirstName => 'First name';

  @override
  String get accountLastName => 'Last name';

  @override
  String get accountEmail => 'E-mail';

  @override
  String get accountEmailHint =>
      'The one-time password for “Forgot password?” is sent to this address.';

  @override
  String get accountEmailNeedsPassword =>
      'A different e-mail address requires your current password.';

  @override
  String get accountSave => 'Save';

  @override
  String get accountSaved => 'Details saved.';

  @override
  String get accountNoConnection =>
      'No connection to the server. Please try again.';

  @override
  String get accountPassword => 'Password';

  @override
  String get accountPasswordHint =>
      'After the change, all other devices and browsers are signed out. This app stays signed in.';

  @override
  String get accountPasswordUnavailable =>
      'No password is set up for this account.';

  @override
  String get accountPasswordChange => 'Change password';

  @override
  String get accountPasswordCurrent => 'Current password';

  @override
  String get accountPasswordNew => 'New password';

  @override
  String get accountPasswordRepeat => 'Repeat new password';

  @override
  String get accountPasswordRules =>
      'At least 8 characters, not only digits, not a commonly used password and not your name or e-mail address.';

  @override
  String get accountPasswordNewRequired => 'Please enter a new password.';

  @override
  String get accountPasswordCurrentRequired =>
      'Please enter your current password.';

  @override
  String get accountPasswordMismatch => 'The two new passwords do not match.';

  @override
  String get accountPasswordChanged =>
      'Password changed. All other devices are signed out.';

  @override
  String get accountPasswordUnclear =>
      'No answer from the server. It is unclear whether the password was changed. Check the connection and try again. If your current password is then rejected, the new one already applies.';

  @override
  String get accountPasswordSignInTitle => 'Please sign in again';

  @override
  String get accountPasswordSignInBody =>
      'Your password has been changed. The server also signed out this app. Sign in again with the new password.';

  @override
  String get accountPasswordSignIn => 'Go to sign-in';

  @override
  String get accountTwoFactor => 'Two-factor sign-in';

  @override
  String get accountTwoFactorOn => 'Turned on';

  @override
  String get accountTwoFactorOff => 'Turned off';

  @override
  String get accountTwoFactorUnavailable => 'Not turned on for this server.';

  @override
  String get accountTwoFactorApp => 'Authenticator app';

  @override
  String accountTwoFactorPasskeys(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count passkeys',
      one: '$count passkey',
    );
    return '$_temp0';
  }

  @override
  String get accountTwoFactorRequired =>
      'Your station requires a second factor.';

  @override
  String get accountTwoFactorWhy =>
      'Changes are only possible in the browser, where you sign in yourself. This way nobody can turn off your second factor with a lost phone.';

  @override
  String get accountTwoFactorManage => 'Manage in browser';

  @override
  String get offlineCacheTitle => 'Offline data';

  @override
  String get offlineCacheEmpty => 'No offline data stored';

  @override
  String offlineCacheStatus(String age) {
    return 'Cached offline data (as of $age)';
  }

  @override
  String get offlineCacheClear => 'Delete offline data';

  @override
  String get offlineCacheCleared => 'Offline data deleted.';

  @override
  String get offlineBannerTitle => 'No connection';

  @override
  String get offlineBannerRetry => 'Retry';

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
  String get loginForgotPassword => 'Forgot your password?';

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
      'Choose a passphrase. It protects your private key and is never sent to the server. Without it your messages are lost; nobody can reset it.';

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
  String get chatUpdateApp =>
      'Please update the app. This version cannot open your chat key.';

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
  String get chatSendFailed =>
      'The message could not be encrypted and was not sent.';

  @override
  String chatKeyChanged(String names) {
    return 'The confirmed key of $names has changed. Nothing will be sent until you compare the new number in person or by phone.';
  }

  @override
  String chatKeySkipped(String names) {
    return 'Invalid key, cannot receive messages: $names';
  }

  @override
  String get chatAttach => 'Send a photo or video';

  @override
  String get chatMediaHintTitle => 'No photos of patients or incidents';

  @override
  String get chatMediaHintBody =>
      'Only send photos and videos from everyday station life. Patients, incident scenes, incident documents and other people\'s number plates do not belong in the chat.\n\nThe app shrinks and encrypts the file on your device and removes the location. The server deletes it after the period set by your station.';

  @override
  String get chatMediaHintAccept => 'Understood';

  @override
  String get chatMediaTakePhoto => 'Take a photo';

  @override
  String get chatMediaRecordVideo => 'Record a video (30 seconds at most)';

  @override
  String get chatMediaLibrary => 'Choose from the library';

  @override
  String get chatMediaPreviewTitle => 'Preview';

  @override
  String get chatMediaPreparing => 'Shrinking the file …';

  @override
  String get chatMediaCaption => 'Description (optional)';

  @override
  String chatMediaSize(String size) {
    return 'Size: $size';
  }

  @override
  String get chatMediaShortened => 'Only the first 30 seconds will be sent.';

  @override
  String get chatMediaSending => 'Encrypting and sending the file …';

  @override
  String get chatMediaImage => 'Photo';

  @override
  String get chatMediaVideo => 'Video clip';

  @override
  String chatMediaPlay(String duration) {
    return 'Play video ($duration)';
  }

  @override
  String get chatMediaPause => 'Pause video';

  @override
  String get chatMediaExpired => 'File expired';

  @override
  String get chatMediaUnavailable => 'File not available';

  @override
  String get chatMediaInvalid =>
      'The file did not pass the check and is not shown.';

  @override
  String get chatMediaLoadFailed =>
      'The file could not be loaded. Tap to try again.';

  @override
  String get chatMediaPlayFailed => 'This video cannot be played.';

  @override
  String get chatMediaErrorUnavailable =>
      'The camera or library is not available. Check the permission in the settings.';

  @override
  String get chatMediaErrorUnsupported => 'This format cannot be sent.';

  @override
  String get chatMediaErrorTooLarge =>
      'The file is still too large after shrinking.';

  @override
  String get chatMediaErrorFailed => 'The file could not be shrunk.';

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
  String get privateChatsTitle => 'Direct messages';

  @override
  String get privateChatsSubtitle => 'One to one, end-to-end encrypted';

  @override
  String get privateChatsEmpty => 'No direct messages yet.';

  @override
  String get privateChatsEmptyHint => 'Start a new chat with a colleague.';

  @override
  String get privateChatNew => 'New chat';

  @override
  String privateChatLastActivity(String time) {
    return 'Last activity: $time';
  }

  @override
  String get privateChatPick => 'Who do you want to message?';

  @override
  String get privateChatNoColleagues =>
      'Nobody else at your station can use messages yet.';

  @override
  String get privateChatPickNoKey => 'Has not set up a chat key yet';

  @override
  String get privateChatPickInvalidKey => 'Chat key is invalid';

  @override
  String get privateChatComposeHint => 'Write a message …';

  @override
  String privateChatNoKey(String name) {
    return '$name has no chat key. Nothing will be sent until the key is set up.';
  }

  @override
  String get privateChatOwnKeyMismatch =>
      'Your key on the server does not match your unlocked key. Nothing will be sent. If you replaced it yourself, sign out and back in, then unlock the chat again. Otherwise change your password and tell your colleagues.';

  @override
  String get privateChatParticipantsInvalid =>
      'The server lists different participants than expected. Nothing will be sent.';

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
  String get updateSkipVersion => 'Skip this version';

  @override
  String get updateOpenFailedTitle => 'Could not open the browser';

  @override
  String get updateOpenFailedMessage =>
      'Open this address in your browser yourself:';

  @override
  String get updateRequiredByServer =>
      'Your station\'s server requires a newer version of the app. Updates are only installed from app.katschko.de.';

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
  String chatKeyChangedSeen(String name) {
    return 'The key of $name has changed. It may be a new device, or someone else may be reading along. Compare the number in person or by phone. Nothing is sent until you decide.';
  }

  @override
  String get chatKeyCompared => 'Number compared, confirm';

  @override
  String get chatKeyUseAnyway => 'Use without comparing';

  @override
  String chatKeyReplaced(String names) {
    return 'Replaced key, not compared yet: $names';
  }

  @override
  String chatNewPeople(String names) {
    return 'New here: $names. New messages can be read by this person too.';
  }

  @override
  String get chatNewPeopleSeen => 'Got it, continue';

  @override
  String get chatCheckFirst => 'Not sent. Please check the notice first.';

  @override
  String get chatOwnKeyChanged =>
      'Warning: the server no longer holds the key you last used on this device. If you did not replace it yourself, change your password, tell your colleagues and do not write anything confidential.';

  @override
  String chatRecipients(String names) {
    return 'Goes to: $names';
  }

  @override
  String chatRecipientsMore(String names, int count) {
    return 'Goes to: $names and $count more';
  }

  @override
  String chatKeyNotCompared(String names) {
    return 'Safety number not compared yet: $names. Only after comparing can you be sure that nobody else is reading along.';
  }

  @override
  String get chatPassphraseWeak =>
      'Your passphrase is short or easy to guess. Whoever has the database could try it out and read your messages. Change it at the top right under “Verify keys”.';

  @override
  String get chatRecipientsNone => 'Nobody but you can read this.';

  @override
  String get chatReadableByServer => 'Not encrypted: readable by the server';

  @override
  String get chatPrivacyTitle => 'Who can read what?';

  @override
  String get chatPrivacyContent =>
      'The content of your messages and pictures is stored encrypted. Whoever runs the server or is an admin cannot read it from the database or backups, not even with a reset login password. This depends on your passphrase: it must be long and known to nobody else. Exception: if someone reports a message, the admins receive its text.';

  @override
  String get chatPrivacyVisible =>
      'Still visible: who writes to whom and when, who is in which group, which message someone replies to, the group name, and the size of messages and files.';

  @override
  String get chatPrivacyApp =>
      'In the browser, the program itself comes from the server. Whoever changes the server could read along there after the next load. For confidential matters this installed app is therefore the stronger way.';

  @override
  String get chatPrivacyCompare =>
      'Compare your safety numbers once. Only then will you notice if the server slips in a wrong key.';

  @override
  String get chatPrivacyLost =>
      'A forgotten passphrase means old messages are lost. Nobody can restore them. You can create a new key in the browser under My account → Chat key.';

  @override
  String get passphraseRules =>
      'At least 14 characters, no well-known phrase and not your name. Do not use your login password: the server sees that at every sign-in, but never the passphrase. Write it down and keep it safe.';

  @override
  String get passphraseSuggest => 'Suggest a passphrase';

  @override
  String get passphraseShow => 'Show passphrase';

  @override
  String get passphraseHide => 'Hide passphrase';

  @override
  String get passphraseTooShort =>
      'The passphrase needs at least 14 characters.';

  @override
  String get passphraseHasName => 'Please do not use your name or user name.';

  @override
  String get passphraseCommon =>
      'This passphrase is too easy to guess. Use several unrelated words or a suggestion.';

  @override
  String get passphraseChange => 'Change passphrase';

  @override
  String get passphraseChangeHint =>
      'Your key stays the same and old messages remain readable. Your colleagues will not notice.';

  @override
  String get passphraseOld => 'Current passphrase';

  @override
  String get passphraseNew => 'New passphrase';

  @override
  String get passphraseLoginPassword => 'Login password';

  @override
  String get passphraseLoginPasswordHint =>
      'So that nobody can change the passphrase on your unlocked phone.';

  @override
  String get passphraseChangeMissing => 'Please fill in all fields.';

  @override
  String get passphraseChanging => 'Changing …';

  @override
  String get passphraseChanged =>
      'Passphrase changed. Old messages remain readable.';

  @override
  String get passphraseChangeConflict =>
      'Your chat key was just changed elsewhere. Nothing was saved from here. Please try again.';

  @override
  String get keyVerifyTitle => 'Verify keys';

  @override
  String get keyVerifyExplanation =>
      'Compare the safety numbers in person, by phone or by scanning a QR code. Matching numbers mean the key is genuine. The number and QR code are the same in the app and the browser.';

  @override
  String get keyVerifyOwnKey => 'Your key';

  @override
  String get keyVerifyOwnTag => '(you)';

  @override
  String get keyVerifyVerifiedTag => 'verified';

  @override
  String get keyVerifyScanAction => 'Verify by scan';

  @override
  String get keyVerifyScanTitle => 'Scan safety number';

  @override
  String keyVerifyMatch(Object name) {
    return 'Safety number matches $name.';
  }

  @override
  String get keyVerifyNoMatch => 'No member with this safety number found.';

  @override
  String get keyVerifyCopied => 'Safety number copied.';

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
      other: '$count server-reported safety numbers disagree with the key',
      one: '$count server-reported safety number disagrees with the key',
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
  String get noticeKindChatSecurity => 'Chat security';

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
      'Report new messages and notices on this device, without the message content. Delivered via Google or Apple, can be turned off at any time.';

  @override
  String get pushBlockedTitle => 'Notifications are blocked';

  @override
  String get pushBlockedMessage =>
      'Your device does not allow notifications for Staffeta. Allow them in the device settings, and Staffeta will register the next time you open the app.';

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

  @override
  String get chatPendingWaiting => 'Waiting for connection';

  @override
  String get chatPendingSending => 'Sending …';

  @override
  String get chatPendingSent => 'Sent';

  @override
  String get chatPendingCheck =>
      'Not sent. Check the notice above the messages first, then send again.';

  @override
  String get chatPendingFailed => 'Not sent';

  @override
  String get chatPendingRetry => 'Send again';

  @override
  String get chatPendingRetryPlain => 'Send without quote';

  @override
  String get chatPendingDiscard => 'Discard';

  @override
  String get chatBiometricsInvalid =>
      'Your fingerprint or face is no longer valid here. Unlock the chat with your passphrase.';

  @override
  String get chatBiometricsFailed =>
      'Fingerprint or face did not work. Use your passphrase.';

  @override
  String get chatListTitle => 'Chats';

  @override
  String get chatListSubtitle => 'Station, groups and direct chats';

  @override
  String get chatListLocked =>
      'Locked. Open the chat and enter your passphrase.';

  @override
  String get chatListBlocked => 'Blocked';

  @override
  String chatListUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unread messages',
      one: '1 unread message',
    );
    return '$_temp0';
  }

  @override
  String get chatListGone => 'This conversation no longer exists.';

  @override
  String get chatToday => 'Today';

  @override
  String get chatYesterday => 'Yesterday';

  @override
  String get chatOlder => 'Load older messages';

  @override
  String get chatToNewest => 'Go to the newest messages';

  @override
  String get chatReply => 'Reply';

  @override
  String chatReplyTo(String name) {
    return 'Reply to $name';
  }

  @override
  String get chatReplyToSelf => 'Reply to your message';

  @override
  String get chatReplyCancel => 'Cancel reply';

  @override
  String get chatQuoteOlder => 'Older message. Tap to load it.';

  @override
  String get chatQuoteGone => 'Message no longer available';

  @override
  String get chatActions => 'Message';

  @override
  String get chatCopy => 'Copy text';

  @override
  String get chatCopied => 'Text copied';

  @override
  String get chatDelete => 'Delete';

  @override
  String get chatDeleteTitle => 'Delete message for everyone?';

  @override
  String get chatDeleteMessage =>
      'It disappears for everyone, including any file. People who have read it will still know what it said.';

  @override
  String get chatReport => 'Report';

  @override
  String get chatReportTitle => 'Report message';

  @override
  String get chatReportSent =>
      'This will be submitted: the text below, who wrote the message and when, your reason and your name. No other message and no file.';

  @override
  String get chatReportReaders =>
      'The admins of your station and whoever runs the server can read it. For them the text is then no longer encrypted.';

  @override
  String get chatReportUnproven =>
      'The text counts as your statement, not as proof. The server deletes closed reports after 30 days and all reports after 180 days.';

  @override
  String get chatReportText => 'This text will be submitted';

  @override
  String get chatReportNoText =>
      'No text. Only the other details will be submitted.';

  @override
  String get chatReportReason => 'Why are you reporting it?';

  @override
  String get chatReportPrivacy => 'Patient, incident or private data';

  @override
  String get chatReportHarassment => 'Insult or threat';

  @override
  String get chatReportInappropriate => 'Inappropriate content';

  @override
  String get chatReportOther => 'Something else';

  @override
  String get chatReportAction => 'Submit report';

  @override
  String get chatReported =>
      'Reported. The admins of your station can see the report.';

  @override
  String get chatSettings => 'Chat settings';

  @override
  String get chatBiometrics => 'Unlock with fingerprint or face';

  @override
  String get chatBiometricsHint =>
      'Your chat key is then kept in the key store of this device. Your passphrase stays valid. Remember it: if the enrolled fingerprints or face change, you will need it again.';

  @override
  String get chatBiometricsUnavailable =>
      'No secure biometrics are set up on this device.';

  @override
  String get chatBackground => 'Background';

  @override
  String get chatBackgroundHint => 'Applies to this device only.';

  @override
  String get chatBackgroundNone => 'None';

  @override
  String get chatBackgroundNebel => 'Mist';

  @override
  String get chatBackgroundPapier => 'Paper';

  @override
  String get chatBackgroundHoehenlinien => 'Contour lines';

  @override
  String get chatBackgroundWasser => 'Water';

  @override
  String get chatBackgroundBlaetter => 'Leaves';

  @override
  String get chatBackgroundDuenen => 'Dunes';

  @override
  String chatBlock(String name) {
    return 'Block $name';
  }

  @override
  String get chatBlockAction => 'Block';

  @override
  String chatBlockTitle(String name) {
    return 'Block $name?';
  }

  @override
  String chatBlockMessage(String name) {
    return 'Neither of you can then write in this direct chat. Existing messages stay. $name is not notified, but their messages will no longer be delivered. You still see each other in the station chat and in groups.';
  }

  @override
  String chatBlocked(String name) {
    return 'You have blocked $name. You cannot write to each other here.';
  }

  @override
  String get chatUnblock => 'Unblock';

  @override
  String get tasksTitle => 'Tasks';

  @override
  String get tasksSubtitle => 'Tick off today, week and month';

  @override
  String get tasksViewDay => 'Today';

  @override
  String get tasksViewWeek => 'Week';

  @override
  String get tasksViewMonth => 'Month';

  @override
  String tasksDoneOf(int done, int total) {
    return '$done of $total done';
  }

  @override
  String tasksPreviousOpenCount(int count) {
    return '$count not done from the day before';
  }

  @override
  String get tasksNoneToday => 'No tasks today';

  @override
  String get tasksPreviousOpenTitle => 'Not done from the day before';

  @override
  String get tasksOpenTitle => 'Open';

  @override
  String get tasksMissedTitle => 'Not done';

  @override
  String get tasksDoneTitle => 'Done';

  @override
  String tasksBeforeStart(String day, String time) {
    return 'This is still the task day $day. The new one starts at $time.';
  }

  @override
  String tasksListOf(String day) {
    return 'List for $day';
  }

  @override
  String tasksOutdated(String day) {
    return 'As of $day. Please reload.';
  }

  @override
  String get taskStatusDone => 'done';

  @override
  String get taskStatusMissed => 'not done';

  @override
  String get taskStatusLate => 'added later';

  @override
  String taskDueDate(String date) {
    return 'Due $date';
  }

  @override
  String tasksWeekNumber(int week) {
    return 'Week $week';
  }

  @override
  String get tasksPreviousWeek => 'Previous week';

  @override
  String get tasksNextWeek => 'Next week';

  @override
  String get tasksThisWeek => 'This week';

  @override
  String get tasksPreviousMonth => 'Previous month';

  @override
  String get tasksNextMonth => 'Next month';

  @override
  String get tasksThisMonth => 'This month';

  @override
  String tasksDaySemantics(String day, int done, int total) {
    return '$day, $done of $total done';
  }

  @override
  String get tasksEmptyTitle => 'No tasks';

  @override
  String get tasksEmptyDay => 'Nothing is planned for this day.';

  @override
  String get tasksEmptyMonth =>
      'There are no monthly or one-off tasks this month.';

  @override
  String get tasksMonthHint => 'Daily and weekly tasks are under “Week”.';

  @override
  String taskMarkedDone(String title) {
    return '“$title” done';
  }

  @override
  String taskMarkedOpen(String title) {
    return '“$title” reopened';
  }

  @override
  String get taskUndo => 'Undo';

  @override
  String taskSaveOffline(String title) {
    return 'No connection: “$title” was not saved.';
  }

  @override
  String taskSaveFailed(String title, String message) {
    return '“$title” was not saved: $message';
  }

  @override
  String taskSaveGone(String title) {
    return '“$title” no longer exists or does not apply to this day.';
  }

  @override
  String taskDoneOtherDay(String title) {
    return '“$title” was ticked on another day and can only be reopened there.';
  }

  @override
  String get taskOffline => 'You cannot tick tasks without a connection.';

  @override
  String get tasksSignInAgainTitle => 'Sign in again';

  @override
  String get tasksSignInAgain => 'Please sign in once again to see the tasks.';

  @override
  String get tasksUnavailable => 'Not available right now';
}
