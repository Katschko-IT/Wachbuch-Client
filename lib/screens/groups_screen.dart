import 'package:flutter/material.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/crypto/e2ee.dart';
import 'package:wachbuch_mobile/crypto/passphrase.dart';
import 'package:wachbuch_mobile/crypto/recipient_check.dart';
import 'package:wachbuch_mobile/l10n/generated/app_localizations.dart';
import 'package:wachbuch_mobile/models/chat.dart';
import 'package:wachbuch_mobile/state/crypto_session.dart';
import 'package:wachbuch_mobile/ui/chat_privacy_info.dart';
import 'package:wachbuch_mobile/ui/chat_widgets.dart';
import 'package:wachbuch_mobile/ui/error_banner.dart';
import 'package:wachbuch_mobile/ui/foreground_polling.dart';
import 'package:wachbuch_mobile/ui/layout.dart';
import 'package:wachbuch_mobile/ui/passphrase_field.dart';
import 'package:wachbuch_mobile/screens/chat_media_preview_screen.dart';
import 'package:wachbuch_mobile/screens/key_verification_sheet.dart';
import 'package:wachbuch_mobile/services/chat_media_device.dart';
import 'package:wachbuch_mobile/services/chat_media_service.dart';
import '../ui/pills.dart';

/// List of group chats plus a create action.
class GroupsScreen extends StatefulWidget {
  GroupsScreen({
    super.key,
    required this.api,
    this.openGroupId,
    CryptoSession? session,
  }) : session = session ?? CryptoSession.instance;

  final WachbuchApi api;

  /// Diese Gruppe nach dem Laden öffnen (angetippte Push-Meldung).
  final int? openGroupId;
  final CryptoSession session;

  @override
  State<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends State<GroupsScreen> {
  List<ChatGroupSummary> _groups = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _reload().then((_) => _openRequested());
  }

  void _openRequested() {
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
    for (final group in _groups) {
      if (group.id == widget.openGroupId) {
        _openGroup(group);
        return;
      }
    }
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final groups = await widget.api.chatGroups();
      if (!mounted) return;
      setState(() {
        _groups = groups;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  Future<void> _openCreate() async {
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _GroupCreateSheet(api: widget.api),
    );
    if (created == true) await _reload();
  }

  void _openGroup(ChatGroupSummary group) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => GroupThreadScreen(
        api: widget.api,
        groupId: group.id,
        title: group.name,
        session: widget.session,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final width = MediaQuery.sizeOf(context).width;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.groupsTitle),
        actions: [
          IconButton(
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              builder: (_) => KeyVerificationSheet(
                api: widget.api,
                session: widget.session,
              ),
            ),
            tooltip: l.keyVerifyTitle,
            icon: const Icon(Icons.verified_user_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreate,
        icon: const Icon(Icons.group_add_outlined),
        label: FabLabel(l.groupsCreate),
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
    if (_loading && _groups.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        // Unten Platz für den Knopf „Gruppe erstellen“.
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
        children: [
          if (_error != null) ...[
            ErrorBanner(message: _error!),
            const SizedBox(height: 12),
          ],
          if (_groups.isEmpty && _error == null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 64),
              child: Center(child: Text(l.groupsEmpty)),
            )
          else
            for (final group in _groups)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.groups_outlined),
                  title: Text(group.name),
                  subtitle: Text('${group.memberCount} ${l.groupMembers}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _openGroup(group),
                ),
              ),
          const ChatPrivacyInfo(),
        ],
      ),
    );
  }
}

class _GroupCreateSheet extends StatefulWidget {
  const _GroupCreateSheet({required this.api});
  final WachbuchApi api;

  @override
  State<_GroupCreateSheet> createState() => _GroupCreateSheetState();
}

class _GroupCreateSheetState extends State<_GroupCreateSheet> {
  final _nameController = TextEditingController();
  final Set<int> _selected = {};
  List<ChatMemberKey> _colleagues = const [];
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadColleagues();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _loadColleagues() async {
    try {
      final keys = await widget.api.chatMemberKeys();
      if (!mounted) return;
      setState(() {
        _colleagues = keys.where((k) => k.hasKeys).toList(growable: false);
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.api.createChatGroup(name: name, memberIds: _selected.toList());
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final insets = MediaQuery.viewInsetsOf(context);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + insets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.groupsCreate, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          if (_error != null) ...[
            ErrorBanner(message: _error!),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: _nameController,
            maxLength: 120,
            decoration: InputDecoration(labelText: l.groupName),
          ),
          const SizedBox(height: 8),
          Text(l.groupSelectMembers, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 4),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_colleagues.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(l.groupNoColleagues),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 240),
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final colleague in _colleagues)
                    CheckboxListTile(
                      value: _selected.contains(colleague.userId),
                      title: Text(colleague.label),
                      onChanged: _saving
                          ? null
                          : (checked) => setState(() {
                                if (checked == true) {
                                  _selected.add(colleague.userId);
                                } else {
                                  _selected.remove(colleague.userId);
                                }
                              }),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _saving ? null : _submit,
            child: _saving
                ? const SizedBox(
                    height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : Text(l.groupCreateAction),
          ),
        ],
      ),
    );
  }
}

/// A single group's message thread with E2EE unlock, display and compose.
class GroupThreadScreen extends StatefulWidget {
  GroupThreadScreen({
    super.key,
    required this.api,
    required this.groupId,
    required this.title,
    this.mediaDevice,
    CryptoSession? session,
  }) : session = session ?? CryptoSession.instance;

  final WachbuchApi api;
  final int groupId;
  final String title;
  final CryptoSession session;

  /// Nur für Tests: Ersatz für Kamera, Mediathek und Video-Kodierer.
  final ChatMediaDevice? mediaDevice;

  @override
  State<GroupThreadScreen> createState() => _GroupThreadScreenState();
}

class _GroupThreadScreenState extends State<GroupThreadScreen>
    with WidgetsBindingObserver, ForegroundPolling {
  bool _loading = true;
  bool _needsUnlock = false;
  bool _busy = false;
  String? _error;

  /// Letztes Laden fehlgeschlagen; verschwindet mit dem nächsten Erfolg.
  String? _loadError;

  /// Noch kein Chat-Schlüssel: hier gleich einrichten statt entsperren.
  bool _needsSetup = false;
  Map<String, dynamic>? _bundle;
  List<ChatMemberKey> _members = const [];
  late final _recipientChecker = RecipientChecker(
    widget.api,
    session: widget.session,
    room: 'group:${widget.groupId}',
  );
  late final _media = ChatMediaService(
    api: widget.api,
    scope: 'group:${widget.groupId}',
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
    if (!mounted || widget.session.isUnlocked || _needsUnlock) return;
    _composeController.clear();
    setState(() {
      _messages = const [];
      _members = const [];
      _keyCheck = null;
      _error = null;
      _loadError = null;
      _loading = false;
      _needsUnlock = true;
    });
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (!widget.session.isUnlocked) {
        final identity = await widget.api.chatIdentity();
        _ownKeyChanged = await _recipientChecker.ownKeyDiffers(identity);
        if (!mounted) return;
        final configured = identity['configured'] == true;
        if (configured) _bundle = identity;
        setState(() {
          _loading = false;
          _needsUnlock = true;
          _needsSetup = !configured;
        });
        return;
      }
      await _loadThread();
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = error.message;
      });
    }
  }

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

  Future<void> _unlock() async {
    if (_busy) return;
    final passphrase = _passphraseController.text;
    if (passphrase.isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // Nach einem Sperren bei geöffneter Seite fehlt das Schlüsselpaket noch.
      final bundle = _bundle ?? await widget.api.chatIdentity();
      if (!mounted) return;
      if (bundle['configured'] != true) {
        setState(() => _needsSetup = true);
        return;
      }
      _bundle = bundle;
      final privateJwk = await E2ee.unlockIdentityInBackground(
        wrappedPrivateJwk: bundle['wrapped_private_jwk'] as String,
        kdfSalt: bundle['kdf_salt'] as String,
        kdfIterations: (bundle['kdf_iterations'] as num).toInt(),
        passphrase: passphrase,
      );
      // Während der Ableitung verlassen oder abgemeldet: nichts entsperren.
      if (!mounted) return;
      await _unlocked(privateJwk);
    } on E2eeException {
      if (!mounted) return;
      setState(() => _error = AppLocalizations.of(context)!.chatWrongPassphrase);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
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
      _needsSetup = false;
      await _unlocked(identity.privateJwk);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _unlocked(Map<String, dynamic> privateJwk) async {
    widget.session.unlockWith(
      privateJwk,
      weakPassphrase: passphraseProblem(_passphraseController.text) != null,
    );
    _passphraseController.clear();
    setState(() {
      _needsUnlock = false;
      _loading = true;
    });
    await _refresh();
  }

  Future<void> _loadThread() async {
    try {
      await exclusively(_fetchThread);
    } finally {
      if (mounted && _loading) setState(() => _loading = false);
    }
  }

  Future<void> _fetchThread() async {
    if (!widget.session.isUnlocked) return;
    final thread = await widget.api.groupThread(widget.groupId);
    final keyCheck = await _checkKeys(thread.members);
    // Währenddessen verlassen oder gesperrt: nichts mehr entschlüsseln.
    final privateJwk = widget.session.privateJwk;
    if (!mounted || privateJwk == null) return;
    setState(() {
      _members = thread.members;
      _keyCheck = keyCheck;
      _loadError = null;
      _messages =
          ChatDisplayMessage.decryptAll(thread.messages, privateJwk, _messages);
    });
  }

  Future<void> _refresh() async {
    setState(() => _error = null);
    try {
      await _loadThread();
    } on ApiException catch (error) {
      if (mounted) setState(() => _loadError = error.message);
    }
  }

  @override
  String get conversationPath => '/chat/gruppe/${widget.groupId}/';

  @override
  bool get canPoll =>
      !_loading && !_needsUnlock && !_busy && widget.session.isUnlocked;

  @override
  Future<void> poll() => _fetchThread();

  @override
  void onPollDenied(ApiException error) =>
      setState(() => _loadError = error.message);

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
    if (!_members.any((key) => key.hasKeys)) return false;
    setState(() {
      _busy = true;
      _error = null;
    });
    final l = _l;
    var sent = false;
    try {
      final Map<String, dynamic> payload;
      try {
        payload = await _recipientChecker.encrypt(text, _members);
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
      await widget.api.sendGroupMessage(widget.groupId, {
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
          if (!_loading && !_needsUnlock)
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
          child: _body(context, l),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, AppLocalizations l) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_needsUnlock) {
      return ChatPassphrasePane(
        setup: _needsSetup,
        controller: _passphraseController,
        busy: _busy,
        error: _error ?? _loadError,
        ownKeyChanged: _ownKeyChanged,
        onSubmit: _needsSetup ? _setup : _unlock,
      );
    }
    return Column(
      children: [
        ChatNotices(
          error: _error ?? _loadError,
          keyCheck: _keyCheck,
          checker: _recipientChecker,
          members: _members,
          onDecided: _refresh,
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
          hint: l.chatComposeHint,
          onSend: _busy ? null : _send,
          showAttach: widget.api.chatMediaEnabled,
          onAttach: _busy ? null : _attach,
        ),
      ],
    );
  }
}
