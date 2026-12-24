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
import 'package:wachbuch_mobile/ui/chat_privacy_info.dart';
import 'package:wachbuch_mobile/ui/chat_widgets.dart';
import 'package:wachbuch_mobile/ui/date_time_text.dart';
import 'package:wachbuch_mobile/ui/empty_state.dart';
import 'package:wachbuch_mobile/ui/error_banner.dart';
import 'package:wachbuch_mobile/ui/foreground_polling.dart';
import 'package:wachbuch_mobile/ui/layout.dart';
import 'package:wachbuch_mobile/ui/passphrase_field.dart';

/// Übersicht der eigenen Einzelchats.
class PrivateChatsScreen extends StatefulWidget {
  PrivateChatsScreen({
    super.key,
    required this.api,
    this.openConversationId,
    CryptoSession? session,
  }) : session = session ?? CryptoSession.instance;

  final WachbuchApi api;

  /// Diesen Chat nach dem Laden öffnen (angetippte Push-Meldung).
  final int? openConversationId;
  final CryptoSession session;

  @override
  State<PrivateChatsScreen> createState() => _PrivateChatsScreenState();
}

class _PrivateChatsScreenState extends State<PrivateChatsScreen> {
  PrivateHome? _home;
  String? _error;
  bool _starting = false;

  @override
  void initState() {
    super.initState();
    _reload().then((_) => _openRequested());
  }

  void _openRequested() {
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
    for (final chat in _home?.conversations ?? const <ChatConversation>[]) {
      if (chat.id == widget.openConversationId) {
        _open(chat.id, chat.otherId, chat.otherName);
        return;
      }
    }
  }

  Future<void> _reload() async {
    try {
      final home = await widget.api.privateConversations();
      if (!mounted) return;
      setState(() {
        _home = home;
        _error = null;
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  Future<void> _startChat() async {
    final colleague = await showModalBottomSheet<ChatMemberKey>(
      context: context,
      builder: (_) => _ColleagueSheet(colleagues: _home!.colleagues),
    );
    if (colleague == null || !mounted) return;
    setState(() {
      _starting = true;
      _error = null;
    });
    try {
      final id = await widget.api.startPrivateConversation(colleague.userId);
      if (!mounted) return;
      setState(() => _starting = false);
      await _open(id, colleague.userId, colleague.label);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _starting = false;
        _error = error.message;
      });
    }
  }

  Future<void> _open(int id, int otherId, String name) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => PrivateThreadScreen(
        api: widget.api,
        conversationId: id,
        otherId: otherId,
        title: name,
        session: widget.session,
      ),
    ));
    if (mounted) await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final width = MediaQuery.sizeOf(context).width;
    return Scaffold(
      appBar: AppBar(title: Text(l.privateChatsTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _home == null || _starting ? null : _startChat,
        icon: const Icon(Icons.add_comment_outlined),
        label: Text(l.privateChatNew),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: AppLayout.contentMaxWidth(width)),
          child: _body(context, l),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, AppLocalizations l) {
    final home = _home;
    if (home == null && _error == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        // Unten Platz für den Knopf „Neuer Chat“.
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
        children: [
          if (_error != null) ...[
            ErrorBanner(message: _error!),
            const SizedBox(height: 12),
          ],
          if (home != null && home.conversations.isEmpty)
            EmptyState(
              icon: Icons.chat_bubble_outline,
              title: l.privateChatsEmpty,
              message: l.privateChatsEmptyHint,
            ),
          for (final chat in home?.conversations ?? const <ChatConversation>[])
            Card(
              child: ListTile(
                leading: const Icon(Icons.person_outline),
                title: Text(chat.otherName),
                subtitle: chat.updatedAt == null
                    ? null
                    : Text(l.privateChatLastActivity(
                        formatDateTimeShort(context, chat.updatedAt!),
                      )),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _open(chat.id, chat.otherId, chat.otherName),
              ),
            ),
          const ChatPrivacyInfo(),
        ],
      ),
    );
  }
}

/// Auswahl der Person für einen neuen Einzelchat. Ohne gültigen Schlüssel
/// lässt sich niemand anschreiben; der Grund steht dabei.
class _ColleagueSheet extends StatelessWidget {
  const _ColleagueSheet({required this.colleagues});

  final List<ChatMemberKey> colleagues;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    // Alles in einer Liste: Bei großer Schrift passt sonst schon der Titel nicht.
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              l.privateChatPick,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          if (colleagues.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              child: Text(l.privateChatNoColleagues),
            ),
          for (final colleague in colleagues) _tile(context, l, colleague),
        ],
      ),
    );
  }

  Widget _tile(BuildContext context, AppLocalizations l, ChatMemberKey colleague) {
    final reason = !colleague.hasKeys
        ? l.privateChatPickNoKey
        : validatedKeyFingerprint(colleague.publicJwk) == null
            ? l.privateChatPickInvalidKey
            : null;
    return ListTile(
      enabled: reason == null,
      leading: const Icon(Icons.person_outline),
      title: Text(colleague.label),
      subtitle: reason == null ? null : Text(reason),
      onTap: () => Navigator.of(context).pop(colleague),
    );
  }
}

enum _Phase { loading, needsSetup, locked, ready, error }

/// Ein Einzelchat: entsperren, lesen, schreiben.
class PrivateThreadScreen extends StatefulWidget {
  PrivateThreadScreen({
    super.key,
    required this.api,
    required this.conversationId,
    required this.otherId,
    required this.title,
    this.mediaDevice,
    CryptoSession? session,
  }) : session = session ?? CryptoSession.instance;

  final WachbuchApi api;
  final int conversationId;

  /// Die Person, die in der Übersicht gewählt wurde. Nur an sie (und an einen
  /// selbst) wird verschlüsselt.
  final int otherId;
  final String title;
  final CryptoSession session;

  /// Nur für Tests: Ersatz für Kamera, Mediathek und Video-Kodierer.
  final ChatMediaDevice? mediaDevice;

  @override
  State<PrivateThreadScreen> createState() => _PrivateThreadScreenState();
}

class _PrivateThreadScreenState extends State<PrivateThreadScreen>
    with WidgetsBindingObserver, ForegroundPolling {
  _Phase _phase = _Phase.loading;
  String? _error;

  /// Letztes Laden fehlgeschlagen; verschwindet mit dem nächsten Erfolg.
  String? _loadError;
  bool _busy = false;
  Map<String, dynamic>? _bundle;

  /// Fingerabdruck des eigenen Schlüssels, lokal aus dem privaten berechnet.
  String? _ownFingerprint;
  PrivateThreadData? _thread;
  late final _recipientChecker = RecipientChecker(
    widget.api,
    session: widget.session,
  );
  late final _media = ChatMediaService(
    api: widget.api,
    scope: 'private:${widget.conversationId}',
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
    if (_phase == _Phase.needsSetup || _phase == _Phase.locked) return;
    _composeController.clear();
    setState(() {
      _messages = const [];
      _thread = null;
      _keyCheck = null;
      _ownFingerprint = null;
      _error = null;
      _loadError = null;
      _phase = _Phase.locked;
    });
  }

  Future<void> _load() async {
    setState(() {
      _phase = _Phase.loading;
      _error = null;
      _loadError = null;
    });
    try {
      if (widget.session.isUnlocked) {
        await exclusively(_fetchThread);
        return;
      }
      final identity = await widget.api.chatIdentity();
      _ownKeyChanged = await _recipientChecker.ownKeyDiffers(identity);
      if (!mounted) return;
      _bundle = identity;
      setState(() => _phase = identity['configured'] == true
          ? _Phase.locked
          : _Phase.needsSetup);
    } on ApiException catch (error) {
      _showLoadError(error);
    }
  }

  void _showLoadError(ApiException error) {
    if (!mounted) return;
    setState(() {
      _loadError = error.message;
      if (_phase == _Phase.loading ||
          (_thread == null && widget.session.isUnlocked)) {
        _phase = _Phase.error;
      }
    });
  }

  Future<void> _fetchThread() async {
    if (!widget.session.isUnlocked) return;
    final thread = await widget.api.privateThread(widget.conversationId);
    RecipientCheck? check;
    try {
      check = await _recipientChecker.check(thread.peerKeys);
    } on Object {
      // Stört das Lesen nicht; vor dem Senden wird immer erneut geprüft.
    }
    // Währenddessen verlassen oder gesperrt: nichts mehr entschlüsseln.
    final privateJwk = widget.session.privateJwk;
    if (!mounted || privateJwk == null) return;
    setState(() {
      _ownFingerprint ??= ownFingerprintFromPrivate(privateJwk);
      _thread = thread;
      _keyCheck = check;
      _loadError = null;
      _messages =
          ChatDisplayMessage.decryptAll(thread.messages, privateJwk, _messages);
      _phase = _Phase.ready;
    });
  }

  Future<void> _refresh() async {
    setState(() => _error = null);
    try {
      await exclusively(_fetchThread);
    } on ApiException catch (error) {
      _showLoadError(error);
    }
  }

  @override
  String get conversationPath => '/chat/privat/${widget.conversationId}/';

  @override
  bool get canPoll =>
      _phase == _Phase.ready && !_busy && widget.session.isUnlocked;

  @override
  Future<void> poll() => _fetchThread();

  @override
  void onPollDenied(ApiException error) =>
      setState(() => _loadError = error.message);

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
    final passphrase = _passphraseController.text;
    if (_busy) return;
    final names = await _recipientChecker.ownNames();
    if (!mounted || _busy) return;
    final problem = passphraseProblemText(_l, passphrase, names);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    await _withKey(() async {
      final identity = await E2ee.generateIdentityInBackground(passphrase);
      if (!mounted) return null;
      await widget.api.registerChatIdentity(
        publicJwk: identity.publicJwk,
        wrappedPrivateJwk: identity.wrappedPrivateJwk,
        kdfSalt: identity.kdfSalt,
        kdfIterations: identity.kdfIterations,
      );
      return identity.privateJwk;
    });
  }

  Future<void> _unlock() async {
    final passphrase = _passphraseController.text;
    if (_busy || passphrase.isEmpty) return;
    await _withKey(() async {
      final bundle = _bundle ??= await widget.api.chatIdentity();
      if (bundle['configured'] != true) {
        if (mounted) setState(() => _phase = _Phase.needsSetup);
        return null;
      }
      return E2ee.unlockIdentityInBackground(
        wrappedPrivateJwk: bundle['wrapped_private_jwk'] as String,
        kdfSalt: bundle['kdf_salt'] as String,
        kdfIterations: (bundle['kdf_iterations'] as num).toInt(),
        passphrase: passphrase,
      );
    });
  }

  /// Entsperrt die Sitzung mit dem Schlüssel aus [obtain] und lädt den Verlauf.
  Future<void> _withKey(Future<Map<String, dynamic>?> Function() obtain) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final privateJwk = await obtain();
      // Während der Ableitung verlassen oder abgemeldet: nichts entsperren.
      if (!mounted || privateJwk == null) return;
      widget.session.unlockWith(
        privateJwk,
        weakPassphrase: passphraseProblem(_passphraseController.text) != null,
      );
      _passphraseController.clear();
      await _refresh();
    } on E2eeException {
      if (!mounted) return;
      setState(() => _error = AppLocalizations.of(context)!.chatWrongPassphrase);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Grund, warum in [thread] nichts gesendet werden darf, sonst `null`.
  ///
  /// Der Server liefert die Schlüssel. Deshalb müssen es genau die gewählte
  /// Person und man selbst sein, und der eigene Schlüssel muss zum
  /// entsperrten privaten Schlüssel passen.
  String? _blocker(PrivateThreadData thread, AppLocalizations l) {
    final other = thread.peerKeys.where((key) => key.userId == widget.otherId);
    final own = thread.peerKeys.where((key) => key.userId != widget.otherId);
    if (thread.otherId != widget.otherId || other.length != 1 || own.length != 1) {
      return l.privateChatParticipantsInvalid;
    }
    if (!other.single.hasKeys) return l.privateChatNoKey(widget.title);
    final fingerprint = _ownFingerprint;
    if (fingerprint == null ||
        validatedKeyFingerprint(own.single.publicJwk) != fingerprint) {
      return l.privateChatOwnKeyMismatch;
    }
    return null;
  }

  Future<void> _send() => _deliver(_composeController.text.trim());

  Future<void> _attach() async {
    // Der Grund steht bereits über dem Verlauf.
    if (_thread == null || _blocker(_thread!, _l) != null) return;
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
    final l = _l;
    final thread = _thread;
    if (_busy || text.isEmpty || thread == null || !widget.session.isUnlocked) {
      return false;
    }
    setState(() => _error = null);
    // Der Grund steht bereits über dem Verlauf.
    if (_blocker(thread, l) != null) return false;
    var sent = false;
    setState(() => _busy = true);
    try {
      final Map<String, dynamic> payload;
      try {
        payload = await _recipientChecker.encrypt(text, thread.peerKeys);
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
      // Ein ungültiger Schlüssel wird beim Verschlüsseln übersprungen. Hier
      // müssen aber beide Beteiligten die Nachricht lesen können.
      final wraps = (payload['key_wraps'] as Map).keys.toSet();
      final expected = {for (final key in thread.peerKeys) '${key.userId}'};
      if (wraps.length != expected.length || !wraps.containsAll(expected)) {
        setState(() => _error = l.chatSendFailed);
        return false;
      }
      await widget.api.sendPrivateMessage(widget.conversationId, {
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
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          if (_phase == _Phase.ready)
            IconButton(
              onPressed: _openKeyVerification,
              tooltip: l.keyVerifyTitle,
              icon: const Icon(Icons.verified_user_outlined),
            ),
        ],
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: AppLayout.contentMaxWidth(width)),
          child: _body(l),
        ),
      ),
    );
  }

  Widget _body(AppLocalizations l) {
    switch (_phase) {
      case _Phase.loading:
        return const Center(child: CircularProgressIndicator());
      case _Phase.error:
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ErrorBanner(message: _loadError ?? l.chatLoadError),
            const SizedBox(height: 12),
            FilledButton(onPressed: _load, child: Text(l.commonRetry)),
          ],
        );
      case _Phase.needsSetup:
      case _Phase.locked:
        final setup = _phase == _Phase.needsSetup;
        return ChatPassphrasePane(
          setup: setup,
          controller: _passphraseController,
          busy: _busy,
          error: _error,
          ownKeyChanged: _ownKeyChanged,
          onSubmit: setup ? _setup : _unlock,
        );
      case _Phase.ready:
        return Column(
          children: [
            ChatNotices(
              error: _error ?? _loadError ?? _blocker(_thread!, l),
              keyCheck: _keyCheck,
              checker: _recipientChecker,
              members: _thread!.peerKeys,
              onDecided: _refresh,
              nameUncompared: true,
            ),
            Expanded(
              child: ChatMessageList(
                messages: _messages,
                media: _media,
                onRefresh: _refresh,
              ),
            ),
            ChatRecipientLine(keyCheck: _keyCheck),
            ChatComposeBar(
              controller: _composeController,
              hint: l.privateChatComposeHint,
              onSend: _busy ? null : _send,
              showAttach: widget.api.chatMediaEnabled,
              onAttach: _busy ? null : _attach,
            ),
          ],
        );
    }
  }
}
