import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart' show ImageSource;
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/l10n/generated/app_localizations.dart';
import 'package:wachbuch_mobile/models/own_account.dart';
import 'package:wachbuch_mobile/screens/account_password_screen.dart';
import 'package:wachbuch_mobile/services/account_photo.dart';
import 'package:wachbuch_mobile/services/chat_media_device.dart';
import 'package:wachbuch_mobile/services/connectivity_service.dart';
import 'package:wachbuch_mobile/state/account_state.dart';
import 'package:wachbuch_mobile/theme/design_tokens.dart';
import 'package:wachbuch_mobile/ui/account_fields.dart';
import 'package:wachbuch_mobile/ui/error_banner.dart';
import 'package:wachbuch_mobile/ui/layout.dart';
import 'package:wachbuch_mobile/ui/section_title.dart';
import 'package:wachbuch_mobile/ui/server_page.dart';

/// „Mein Konto“: eigene Angaben, Profilbild, Passwort und zweiter Faktor.
class AccountScreen extends StatefulWidget {
  const AccountScreen({
    super.key,
    required this.state,
    required this.onLogout,
    this.connectivity,
    this.photoPicker = pickAccountPhoto,
    this.openPage = openServerPageExternally,
  });

  final AccountState state;
  final Future<void> Function() onLogout;
  final ConnectivityService? connectivity;
  final AccountPhotoPicker photoPicker;
  final ServerPageOpener openPage;

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  late final AppLifecycleListener _lifecycle;
  late final Listenable _changes;

  /// Stand des Servers, aus dem die Felder zuletzt gefüllt wurden.
  OwnAccount? _shown;
  bool _saving = false;
  bool _pictureBusy = false;
  String? _saveError;
  String? _pictureError;
  Map<String, String> _fieldErrors = const {};

  AccountState get _state => widget.state;

  @override
  void initState() {
    super.initState();
    _changes = Listenable.merge([
      _state,
      ?widget.connectivity,
      _firstName,
      _lastName,
      _email,
    ]);
    _state.addListener(_fillUntouched);
    // Zurück aus dem Browser: Stand des zweiten Faktors neu lesen.
    _lifecycle = AppLifecycleListener(
      onResume: () => unawaited(_state.load()),
    );
    _fillUntouched();
    // Erst nach dem Aufbau: load() meldet sich sofort bei der Startseite.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_state.load());
    });
  }

  @override
  void dispose() {
    _state.removeListener(_fillUntouched);
    _lifecycle.dispose();
    _firstName.dispose();
    _lastName.dispose();
    _email.dispose();
    _password
      ..clear()
      ..dispose();
    super.dispose();
  }

  /// Übernimmt neu geladene Angaben, etwa nach einer Änderung im Browser, nur
  /// in unveränderte Felder. Sonst gälte der alte Wert als eigene Eingabe und
  /// „Speichern“ machte die Änderung rückgängig.
  void _fillUntouched() {
    final account = _state.account;
    final shown = _shown;
    if (account == null || identical(account, shown)) return;
    if (shown == null) return _fill(account);
    _shown = account;
    void update(TextEditingController field, String before, String now) {
      if (now != before && field.text.trim() == before.trim()) field.text = now;
    }

    update(_firstName, shown.firstName, account.firstName);
    update(_lastName, shown.lastName, account.lastName);
    update(_email, shown.email, account.email);
  }

  void _fill(OwnAccount account) {
    _shown = account;
    _firstName.text = account.firstName;
    _lastName.text = account.lastName;
    _email.text = account.email;
  }

  Map<String, String> _changedFields(OwnAccount account) => {
        if (_firstName.text.trim() != account.firstName)
          'first_name': _firstName.text.trim(),
        if (_lastName.text.trim() != account.lastName)
          'last_name': _lastName.text.trim(),
        if (_email.text.trim() != account.email) 'email': _email.text.trim(),
      };

  String get _language => Localizations.localeOf(context).languageCode;

  void _message(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _save(OwnAccount account) async {
    final l = AppLocalizations.of(context)!;
    final changes = _changedFields(account);
    final needsPassword = changes.containsKey('email');
    if (needsPassword && _password.text.isEmpty) {
      setState(() => _fieldErrors = {
            'current_password': l.accountPasswordCurrentRequired,
          });
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _saveError = null;
      _fieldErrors = const {};
    });
    try {
      await _state.saveProfile(
        changes,
        currentPassword: needsPassword ? _password.text : null,
        language: _language,
      );
      if (!mounted) return;
      _password.clear();
      _fill(_state.account!);
      _message(l.accountSaved);
    } on ApiException catch (error) {
      if (!mounted) return;
      _fieldErrors = accountFieldErrors(error);
      final shown = {
        'first_name',
        'last_name',
        'email',
        if (needsPassword) 'current_password',
      };
      if (!_fieldErrors.keys.any(shown.contains)) {
        _saveError = accountErrorText(l, error);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _changePicture(
    Future<bool> Function(String language) change,
    String success,
  ) async {
    final l = AppLocalizations.of(context)!;
    final language = _language;
    setState(() {
      _pictureBusy = true;
      _pictureError = null;
    });
    try {
      if (await change(language) && mounted) _message(success);
    } on ChatMediaDeviceException catch (error) {
      _pictureError = switch (error.problem) {
        ChatMediaProblem.unavailable => l.chatMediaErrorUnavailable,
        ChatMediaProblem.unsupported => l.accountPictureUnsupported,
        ChatMediaProblem.tooLarge => l.chatMediaErrorTooLarge,
        ChatMediaProblem.failed => l.chatMediaErrorFailed,
      };
    } on ApiException catch (error) {
      _pictureError = accountErrorText(l, error);
    } finally {
      if (mounted) setState(() => _pictureBusy = false);
    }
  }

  Future<void> _pickPicture(ImageSource source) => _changePicture(
        (language) async {
          final jpeg = await widget.photoPicker(source);
          // Seite inzwischen geschlossen, etwa durch Abmelden: nichts senden.
          if (jpeg == null || !mounted) return false;
          await _state.savePicture(jpeg, language: language);
          return true;
        },
        AppLocalizations.of(context)!.accountPictureSaved,
      );

  Future<void> _removePicture() async {
    final l = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        actionsOverflowButtonSpacing: WachbuchTokens.targetGap,
        content: Text(l.accountPictureRemoveConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.appUpdateCancel),
          ),
          TextButton(
            key: const Key('account-picture-remove-confirm'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.accountPictureRemove),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _changePicture((language) async {
      await _state.removePicture(language: language);
      return true;
    }, l.accountPictureRemoved);
  }

  Future<void> _openWeb(String path) async {
    final l = AppLocalizations.of(context)!;
    final uri = _state.api.webPage(path);
    final opened = uri != null && await widget.openPage(uri);
    if (!opened && mounted) _message(l.sopOpenFailed);
  }

  Future<void> _openPassword() => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => AccountPasswordScreen(
            state: _state,
            connectivity: widget.connectivity,
            onLogout: widget.onLogout,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final maxWidth = AppLayout.contentMaxWidth(MediaQuery.sizeOf(context).width);
    return Scaffold(
      appBar: AppBar(title: Text(l.accountMine)),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: ListenableBuilder(
              listenable: _changes,
              builder: (context, _) => _content(l),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(AppLocalizations l) {
    final account = _state.account;
    if (account == null) {
      if (_state.loading || _state.error == null) {
        return const Center(child: CircularProgressIndicator());
      }
      return ListView(
        padding: const EdgeInsets.all(WachbuchTokens.space4),
        children: [
          if (_state.unsupported) ...[
            AccountNotice(text: l.accountMineUnsupported),
            const SizedBox(height: WachbuchTokens.space4),
            _webAccountButton(l),
          ] else ...[
            ErrorBanner(
              message: _state.error!.statusCode == 0
                  ? l.accountMineOfflineBody
                  : '${l.accountMineLoadFailed} ${_state.error!.message}',
            ),
            const SizedBox(height: WachbuchTokens.space4),
            OutlinedButton(
              key: const Key('account-retry'),
              onPressed: () => unawaited(_state.load()),
              child: Text(l.offlineBannerRetry),
            ),
          ],
        ],
      );
    }

    final offline = widget.connectivity?.isOffline ?? false;
    final editable = account.canEdit && !offline;
    const gap = SizedBox(height: WachbuchTokens.space4);
    const sectionGap = SizedBox(height: WachbuchTokens.space6);
    // Kein ListView: Felder außerhalb des Sichtbereichs behalten Fokus und Text.
    return SingleChildScrollView(
      padding: const EdgeInsets.all(WachbuchTokens.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (offline) ...[AccountNotice(text: l.accountMineOfflineBody), gap],
          if (!account.canEdit) ...[
            AccountNotice(text: l.accountMineReadOnly),
            const SizedBox(height: WachbuchTokens.space2),
            _webAccountButton(l),
            gap,
          ],
          ..._pictureSection(l, account, editable),
          sectionGap,
          ..._detailsSection(l, account, editable),
          sectionGap,
          SectionTitle(icon: Icons.lock_outline, title: l.accountPassword),
          const SizedBox(height: WachbuchTokens.space2),
          Text(
            account.canChangePassword
                ? l.accountPasswordHint
                : l.accountPasswordUnavailable,
          ),
          if (account.canEdit && account.canChangePassword) ...[
            const SizedBox(height: WachbuchTokens.space3),
            OutlinedButton(
              key: const Key('account-password'),
              onPressed: editable ? _openPassword : null,
              child: Text(l.accountPasswordChange),
            ),
          ],
          sectionGap,
          ..._twoFactorSection(l, account.twoFactor, offline),
        ],
      ),
    );
  }

  Widget _webAccountButton(AppLocalizations l) => OutlinedButton.icon(
        key: const Key('account-open-web'),
        onPressed: () => _openWeb('/konto/'),
        icon: const Icon(Icons.open_in_new),
        label: Text(l.accountMineOpenWeb),
      );

  List<Widget> _pictureSection(
    AppLocalizations l,
    OwnAccount account,
    bool editable,
  ) {
    final enabled = editable && !_pictureBusy;
    return [
      Center(
        child: Stack(
          alignment: Alignment.center,
          children: [
            OwnAvatar(state: _state, radius: 48),
            if (_pictureBusy) const CircularProgressIndicator(),
          ],
        ),
      ),
      const SizedBox(height: WachbuchTokens.space2),
      Text(
        l.accountMineUsername(account.username),
        textAlign: TextAlign.center,
      ),
      if (account.canEdit) ...[
        const SizedBox(height: WachbuchTokens.space4),
        OutlinedButton.icon(
          key: const Key('account-picture-camera'),
          onPressed: enabled ? () => _pickPicture(ImageSource.camera) : null,
          icon: const Icon(Icons.photo_camera_outlined),
          label: Text(l.accountPictureTake),
        ),
        const SizedBox(height: WachbuchTokens.space2),
        OutlinedButton.icon(
          key: const Key('account-picture-gallery'),
          onPressed: enabled ? () => _pickPicture(ImageSource.gallery) : null,
          icon: const Icon(Icons.photo_library_outlined),
          label: Text(l.accountPictureChoose),
        ),
        if (account.picture.exists) ...[
          const SizedBox(height: WachbuchTokens.space2),
          TextButton.icon(
            key: const Key('account-picture-remove'),
            onPressed: enabled ? _removePicture : null,
            icon: const Icon(Icons.delete_outline),
            label: Text(l.accountPictureRemove),
          ),
        ],
        const SizedBox(height: WachbuchTokens.space2),
        Text(l.accountPictureHint, style: Theme.of(context).textTheme.bodySmall),
        if (_pictureError case final error?) ...[
          const SizedBox(height: WachbuchTokens.space3),
          ErrorBanner(message: error),
        ],
      ],
    ];
  }

  List<Widget> _detailsSection(
    AppLocalizations l,
    OwnAccount account,
    bool editable,
  ) {
    final enabled = editable && !_saving;
    final changes = _changedFields(account);
    Widget field(
      String name,
      TextEditingController controller,
      String label, {
      required int maxLength,
      String? helper,
      bool isEmail = false,
    }) =>
        TextField(
          key: Key('account-$name'),
          controller: controller,
          enabled: enabled,
          autocorrect: false,
          enableSuggestions: false,
          keyboardType: isEmail ? TextInputType.emailAddress : TextInputType.name,
          textCapitalization:
              isEmail ? TextCapitalization.none : TextCapitalization.words,
          inputFormatters: [LengthLimitingTextInputFormatter(maxLength)],
          decoration: InputDecoration(
            labelText: label,
            helperText: helper,
            helperMaxLines: 6,
            errorText: _fieldErrors[name],
            errorMaxLines: 6,
          ),
        );
    const gap = SizedBox(height: WachbuchTokens.space4);
    return [
      SectionTitle(icon: Icons.badge_outlined, title: l.accountDetails),
      gap,
      field('first_name', _firstName, l.accountFirstName, maxLength: 150),
      gap,
      field('last_name', _lastName, l.accountLastName, maxLength: 150),
      gap,
      field(
        'email',
        _email,
        l.accountEmail,
        maxLength: 254,
        helper: l.accountEmailHint,
        isEmail: true,
      ),
      if (account.canEdit && changes.containsKey('email')) ...[
        gap,
        AccountPasswordField(
          key: const Key('account-current_password'),
          controller: _password,
          label: l.accountPasswordCurrent,
          helper: l.accountEmailNeedsPassword,
          error: _fieldErrors['current_password'],
          enabled: enabled,
        ),
      ],
      if (_saveError case final error?) ...[gap, ErrorBanner(message: error)],
      if (account.canEdit) ...[
        gap,
        FilledButton(
          key: const Key('account-save'),
          onPressed: enabled && changes.isNotEmpty ? () => _save(account) : null,
          child: AccountButtonLabel(text: l.accountSave, busy: _saving),
        ),
      ],
    ];
  }

  List<Widget> _twoFactorSection(
    AppLocalizations l,
    TwoFactorState factor,
    bool offline,
  ) {
    const gap = SizedBox(height: WachbuchTokens.space2);
    final details = [
      if (factor.authenticator) l.accountTwoFactorApp,
      if (factor.passkeyCount > 0) l.accountTwoFactorPasskeys(factor.passkeyCount),
    ].join(', ');
    final status = !factor.available
        ? l.accountTwoFactorUnavailable
        : factor.enabled
            ? l.accountTwoFactorOn
            : l.accountTwoFactorOff;
    return [
      SectionTitle(icon: Icons.verified_user_outlined, title: l.accountTwoFactor),
      gap,
      Text(
        details.isEmpty || !factor.enabled ? status : '$status: $details',
        key: const Key('account-two-factor-state'),
        style: Theme.of(context).textTheme.titleSmall,
      ),
      if (factor.available) ...[
        if (factor.required) ...[gap, Text(l.accountTwoFactorRequired)],
        gap,
        Text(l.accountTwoFactorWhy),
        const SizedBox(height: WachbuchTokens.space3),
        OutlinedButton.icon(
          key: const Key('account-two-factor'),
          onPressed: offline ? null : () => _openWeb(factor.manageUrl),
          icon: const Icon(Icons.open_in_new),
          label: Text(l.accountTwoFactorManage),
        ),
      ],
    ];
  }
}

/// Eigenes Bild, sonst Initialen.
class OwnAvatar extends StatelessWidget {
  const OwnAvatar({super.key, required this.state, this.radius = 24});

  final AccountState state;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = WachbuchColors.of(context);
    final Uint8List? bytes = state.pictureBytes;
    final initials = _initials(state.account);
    return Semantics(
      image: true,
      label: bytes == null ? l.accountPictureNone : l.accountPicture,
      child: ExcludeSemantics(
        // Fotos sind Inhalt und deshalb eckig.
        child: Container(
          width: radius * 2,
          height: radius * 2,
          alignment: Alignment.center,
          color: c.accentSoft,
          foregroundDecoration: bytes == null
              ? null
              : BoxDecoration(
                  image: DecorationImage(
                    image: MemoryImage(bytes),
                    fit: BoxFit.cover,
                    // Unlesbares Bild: Die Initialen bleiben stehen.
                    onError: (_, _) {},
                  ),
                ),
          child: initials.isEmpty
              ? Icon(Icons.person_outline, size: radius, color: c.brandDeep)
              : Text(
                  initials,
                  // Das Bildfeld wächst bei großer Schrift nicht mit.
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(fontSize: radius * 0.7, color: c.brandDeep),
                ),
        ),
      ),
    );
  }

  static String _initials(OwnAccount? account) {
    if (account == null) return '';
    final name = '${account.firstName.characters.take(1)}'
        '${account.lastName.characters.take(1)}';
    return (name.isEmpty ? account.username.characters.take(2).toString() : name)
        .toUpperCase();
  }
}
