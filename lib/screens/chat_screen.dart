import 'package:flutter/material.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/crypto/e2ee.dart';
import 'package:wachbuch_mobile/crypto/passphrase.dart';
import 'package:wachbuch_mobile/crypto/recipient_check.dart';
import 'package:wachbuch_mobile/l10n/generated/app_localizations.dart';
import 'package:wachbuch_mobile/models/chat.dart';
import 'package:wachbuch_mobile/screens/chat_media_preview_screen.dart';
import 'package:wachbuch_mobile/screens/key_verification_sheet.dart';
import 'package:wachbuch_mobile/services/chat_media_device.dart';
import 'package:wachbuch_mobile/services/chat_media_service.dart';
import 'package:wachbuch_mobile/state/crypto_session.dart';
import 'package:wachbuch_mobile/ui/chat_widgets.dart';
import 'package:wachbuch_mobile/ui/error_banner.dart';
import 'package:wachbuch_mobile/ui/foreground_polling.dart';
import 'package:wachbuch_mobile/ui/layout.dart';
import 'package:wachbuch_mobile/ui/passphrase_field.dart';

enum _ChatPhase { loading, needsSetup, locked, ready, error }

/// Station chat (Wachenchat) with end-to-end encryption handled locally.
class ChatScreen extends StatefulWidget {
  ChatScreen({super.key, required this.api, this.mediaDevice, CryptoSession? session})
      : session = session ?? CryptoSession.instance;

  final WachbuchApi api;
  final CryptoSession session;

  /// Nur für Tests: Ersatz für Kamera, Mediathek und Video-Kodierer.
  final ChatMediaDevice? mediaDevice;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen>
    with WidgetsBindingObserver, ForegroundPolling {
  _ChatPhase _phase = _ChatPhase.loading;
  String? _error;

  /// Letztes Laden fehlgeschlagen; verschwindet mit dem nächsten Erfolg.
  String? _loadError;
  bool _busy = false;

  Map<String, dynamic>? _bundle;
  List<ChatMemberKey> _memberKeys = const [];
  late final _recipientChecker = RecipientChecker(
    widget.api,
    session: widget.session,
    room: 'station',
  );
  late final _media = ChatMediaService(
    api: widget.api,
    scope: 'station',
    device: widget.mediaDevice,
  );
  RecipientCheck? _keyCheck;
  bool _ownKeyChanged = false;
  List<ChatDisplayMessage> _messages = const [];

  final _passphraseController = TextEditingController();
  final _composeController = TextEditingController();

  @override
  void initState() {
    super.initState();
    widget.session.addListener(_sessionChanged);
    _load();
  }

  @override
  void dispose() {
    widget.session.removeListener(_sessionChanged);
    _passphraseController.dispose();
    _composeController.dispose();
    super.dispose();
  }

  /// Gesperrt (z. B. abgemeldet): Entschlüsseltes sofort verwerfen.
  void _sessionChanged() {
    if (!mounted || widget.session.isUnlocked) return;
    if (_phase == _ChatPhase.needsSetup || _phase == _ChatPhase.locked) return;
    _composeController.clear();
    setState(() {
      _messages = const [];
      _memberKeys = const [];
      _keyCheck = null;
      _error = null;
      _loadError = null;
      _phase = _ChatPhase.locked;
    });
  }

  Future<void> _load() async {
    setState(() {
      _phase = _ChatPhase.loading;
      _error = null;
    });
    try {
      final identity = await widget.api.chatIdentity();
      _ownKeyChanged = await _recipientChecker.ownKeyDiffers(identity);
      if (!mounted) return;
      if (identity['configured'] != true) {
        setState(() => _phase = _ChatPhase.needsSetup);
        return;
      }
      _bundle = identity;
      if (widget.session.isUnlocked) {
        await _loadFeed();
      } else {
        setState(() => _phase = _ChatPhase.locked);
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _phase = _ChatPhase.error;
        _error = error.message.isNotEmpty ? error.message : null;
      });
    }
  }

  Future<void> _loadFeed() => exclusively(_fetchFeed);

  Future<void> _fetchFeed() async {
    if (!widget.session.isUnlocked) return;
    final memberKeys = await widget.api.chatMemberKeys();
    final keyCheck = await _checkKeys(memberKeys);
    final feed = await widget.api.stationChat();
    // Währenddessen verlassen oder gesperrt: nichts mehr entschlüsseln.
    final privateJwk = widget.session.privateJwk;
    if (!mounted || privateJwk == null) return;
    setState(() {
      _memberKeys = memberKeys;
      _keyCheck = keyCheck;
      _loadError = null;
      _messages = ChatDisplayMessage.decryptAll(feed, privateJwk, _messages);
      _phase = _ChatPhase.ready;
    });
  }

  Future<void> _refresh() async {
    setState(() => _error = null);
    try {
      await _loadFeed();
    } on ApiException catch (error) {
      if (mounted) setState(() => _loadError = error.message);
    }
  }

  @override
  String get conversationPath => '/chat/';

  @override
  bool get canPoll =>
      _phase == _ChatPhase.ready && !_busy && widget.session.isUnlocked;

  @override
  Future<void> poll() => _fetchFeed();

  @override
  void onPollDenied(ApiException error) =>
      setState(() => _loadError = error.message);

  /// Prüfstand der Schlüssel für die Hinweise über dem Verlauf. Fehler stören
  /// das Lesen nicht; vor dem Senden wird immer erneut geprüft.
  Future<RecipientCheck?> _checkKeys(List<ChatMemberKey> members) async {
    try {
      return await _recipientChecker.check(members);
    } on Object {
      return null;
    }
  }

  Future<void> _openKeyVerification() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => KeyVerificationSheet(
        api: widget.api,
        session: widget.session,
      ),
    );
    if (mounted) await _refresh();
  }

  Future<void> _setup() async {
    if (_busy) return;
    final passphrase = _passphraseController.text;
    final names = await _recipientChecker.ownNames();
    if (!mounted || _busy) return;
    final problem = passphraseProblemText(_l, passphrase, names);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final identity = await E2ee.generateIdentityInBackground(passphrase);
      if (!mounted) return;
      await widget.api.registerChatIdentity(
        publicJwk: identity.publicJwk,
        wrappedPrivateJwk: identity.wrappedPrivateJwk,
        kdfSalt: identity.kdfSalt,
        kdfIterations: identity.kdfIterations,
      );
      if (!mounted) return;
      widget.session.unlockWith(identity.privateJwk);
      _passphraseController.clear();
      await _loadFeed();
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _unlock() async {
    if (_busy) return;
    final passphrase = _passphraseController.text;
    if (passphrase.isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // Nach dem Einrichten auf dieser Seite fehlt das Schlüsselpaket noch.
      final bundle = _bundle ??= await widget.api.chatIdentity();
      final privateJwk = await E2ee.unlockIdentityInBackground(
        wrappedPrivateJwk: bundle['wrapped_private_jwk'] as String,
        kdfSalt: bundle['kdf_salt'] as String,
        kdfIterations: (bundle['kdf_iterations'] as num).toInt(),
        passphrase: passphrase,
      );
      // Während der Ableitung verlassen oder abgemeldet: nichts entsperren.
      if (!mounted) return;
      widget.session.unlockWith(
        privateJwk,
        weakPassphrase: passphraseProblem(passphrase) != null,
      );
      _passphraseController.clear();
      await _loadFeed();
    } on E2eeException {
      if (!mounted) return;
      setState(() => _error = AppLocalizations.of(context)!.chatWrongPassphrase);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _send() => _deliver(_composeController.text.trim());

  Future<void> _attach() async {
    final error = await sendChatMedia(
      context,
      service: _media,
      deliver: (plaintext, mediaIds) async =>
          await _deliver(plaintext, mediaIds: mediaIds)
              ? null
              : _error ?? _l.chatSendFailed,
    );
    if (error != null && mounted) setState(() => _error = error);
  }

  AppLocalizations get _l => AppLocalizations.of(context)!;

  /// Verschlüsselt und sendet; `true`, sobald der Server angenommen hat.
  Future<bool> _deliver(String text, {List<String> mediaIds = const []}) async {
    if (_busy || text.isEmpty || !widget.session.isUnlocked) return false;
    if (!_memberKeys.any((key) => key.hasKeys)) return false;
    setState(() {
      _busy = true;
      _error = null;
    });
    final l = _l;
    var sent = false;
    try {
      final Map<String, dynamic> payload;
      try {
        payload = await _recipientChecker.encrypt(text, _memberKeys);
      } on ApiException {
        rethrow;
      } on RecipientCheckException {
        // Was zu prüfen ist, steht nach dem Neuladen über dem Verlauf.
        await _refresh();
        if (mounted) setState(() => _error = l.chatCheckFirst);
        return false;
      } on Object {
        if (mounted) setState(() => _error = l.chatSendFailed);
        return false;
      }
      if (!mounted || !widget.session.isUnlocked) return false;
      await widget.api.sendStationChat({
        ...payload,
        if (mediaIds.isNotEmpty) 'media_ids': mediaIds,
      });
      sent = true;
      if (!mounted) return true;
      if (mediaIds.isEmpty) _composeController.clear();
      await _refresh();
    } on ApiException catch (error) {
      // Etwa ein neues Mitglied: Der nächste Versuch braucht die neuen Schlüssel.
      if (mounted && error.statusCode == 422) await _refresh();
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    return sent;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final width = MediaQuery.sizeOf(context).width;
    final maxW = AppLayout.contentMaxWidth(width);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.chatTitle),
        actions: [
          if (_phase == _ChatPhase.ready)
            IconButton(
              onPressed: _openKeyVerification,
              tooltip: l.keyVerifyTitle,
              icon: const Icon(Icons.verified_user_outlined),
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(20),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              l.chatSubtitle,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxW),
          child: _body(context),
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    switch (_phase) {
      case _ChatPhase.loading:
        return const Center(child: CircularProgressIndicator());
      case _ChatPhase.error:
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ErrorBanner(message: _error ?? l.chatLoadError),
            const SizedBox(height: 12),
            FilledButton(onPressed: _load, child: Text(l.commonRetry)),
          ],
        );
      case _ChatPhase.needsSetup:
        return ChatPassphrasePane(
          setup: true,
          controller: _passphraseController,
          busy: _busy,
          error: _error,
          ownKeyChanged: _ownKeyChanged,
          onSubmit: _setup,
        );
      case _ChatPhase.locked:
        return ChatPassphrasePane(
          setup: false,
          controller: _passphraseController,
          busy: _busy,
          error: _error,
          ownKeyChanged: _ownKeyChanged,
          onSubmit: _unlock,
        );
      case _ChatPhase.ready:
        return _chatPane(context);
    }
  }

  Widget _chatPane(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Column(
      children: [
        ChatNotices(
          error: _error ?? _loadError,
          keyCheck: _keyCheck,
          checker: _recipientChecker,
          members: _memberKeys,
          onDecided: _refresh,
        ),
        Expanded(
          child: ChatMessageList(
            messages: _messages,
            media: _media,
            onRefresh: _refresh,
          ),
        ),
        ChatRecipientLine(keyCheck: _keyCheck, limit: 5),
        ChatComposeBar(
          controller: _composeController,
          hint: l.chatComposeHint,
          onSend: _busy ? null : _send,
          showAttach: widget.api.chatMediaEnabled,
          onAttach: _busy ? null : _attach,
        ),
      ],
    );
  }
}
