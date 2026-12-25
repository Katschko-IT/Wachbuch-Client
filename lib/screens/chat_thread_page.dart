import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/l10n/generated/app_localizations.dart';
import 'package:wachbuch_mobile/screens/chat_media_preview_screen.dart';
import 'package:wachbuch_mobile/screens/chat_message_actions.dart';
import 'package:wachbuch_mobile/screens/chat_settings_sheet.dart';
import 'package:wachbuch_mobile/screens/key_verification_sheet.dart';
import 'package:wachbuch_mobile/services/chat_media_device.dart';
import 'package:wachbuch_mobile/services/chat_media_service.dart';
import 'package:wachbuch_mobile/state/chat_display_message.dart';
import 'package:wachbuch_mobile/state/chat_room.dart';
import 'package:wachbuch_mobile/state/chat_thread_controller.dart';
import 'package:wachbuch_mobile/state/crypto_session.dart';
import 'package:wachbuch_mobile/theme/design_tokens.dart';
import 'package:wachbuch_mobile/ui/chat_background.dart';
import 'package:wachbuch_mobile/ui/chat_message_list.dart';
import 'package:wachbuch_mobile/ui/chat_widgets.dart';
import 'package:wachbuch_mobile/ui/error_banner.dart';
import 'package:wachbuch_mobile/ui/foreground_polling.dart';
import 'package:wachbuch_mobile/ui/layout.dart';
import 'package:wachbuch_mobile/ui/passphrase_field.dart';

/// Seite einer Unterhaltung für Wachen-, Gruppen- und Einzelchat. Ablauf und
/// Zustand liegen im [ChatThreadController].
class ChatThreadPage extends StatefulWidget {
  const ChatThreadPage({
    super.key,
    required this.api,
    required this.session,
    required this.room,
    required this.title,
    this.subtitle,
    this.blocked = false,
    this.mediaDevice,
  });

  final WachbuchApi api;
  final CryptoSession session;
  final ChatRoom room;
  final String title;
  final String? subtitle;

  /// Einzelchat, den man laut Übersicht selbst gesperrt hat.
  final bool blocked;

  /// Nur für Tests: Ersatz für Kamera, Mediathek und Video-Kodierer.
  final ChatMediaDevice? mediaDevice;

  @override
  State<ChatThreadPage> createState() => _ChatThreadPageState();
}

class _ChatThreadPageState extends State<ChatThreadPage>
    with WidgetsBindingObserver, ForegroundPolling {
  late final _chat = ChatThreadController(
    api: widget.api,
    session: widget.session,
    room: widget.room,
    blocked: widget.blocked,
  );
  late final _media = ChatMediaService(
    api: widget.api,
    scope: widget.room.scope,
    device: widget.mediaDevice,
  );
  final _passphraseController = TextEditingController();
  final _composeController = TextEditingController();
  final _composeFocus = FocusNode();

  /// Nachricht, auf die der Entwurf antwortet.
  ChatDisplayMessage? _replyTo;

  /// Problem mit der neuen Passphrase, bevor etwas gesendet wird, oder ein
  /// Fehler beim Anhängen.
  String? _inputError;

  @override
  void initState() {
    super.initState();
    _chat
      ..addListener(_changed)
      ..open();
    unawaited(ChatBackgroundChoice.load());
  }

  @override
  void dispose() {
    _chat.dispose();
    _passphraseController.dispose();
    _composeController.dispose();
    _composeFocus.dispose();
    super.dispose();
  }

  void _changed() {
    if (!mounted) return;
    // Gesperrt (z. B. abgemeldet): auch den Entwurf verwerfen.
    if (!widget.session.isUnlocked) _composeController.clear();
    // Inzwischen gelöscht: Der Server nähme die Antwort nicht an.
    final replyTo = _replyTo?.item.id;
    if (replyTo != null &&
        !_chat.messages.any((message) => message.item.id == replyTo)) {
      _replyTo = null;
    }
    syncPolling();
    setState(() {});
  }

  @override
  String get conversationPath => widget.room.path;

  @override
  bool get canPoll => _chat.canPoll;

  @override
  bool get canPollFast => widget.api.chatPlusEnabled;

  @override
  Future<void> poll() => _chat.poll();

  @override
  void onPollDenied(ApiException error) => _chat.pollDenied(error);

  AppLocalizations get _l => AppLocalizations.of(context)!;

  String? _blockerText(AppLocalizations l) => switch (_chat.blocker) {
        null => null,
        ChatBlocker.participants => l.privateChatParticipantsInvalid,
        ChatBlocker.noKey => l.privateChatNoKey(widget.title),
        ChatBlocker.ownKey => l.privateChatOwnKeyMismatch,
      };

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

  Future<void> _refresh() {
    setState(() => _inputError = null);
    return _chat.refresh();
  }

  Future<void> _setup() async {
    if (_chat.busy) return;
    final passphrase = _passphraseController.text;
    final names = await _chat.ownNames();
    if (!mounted || _chat.busy) return;
    final problem = passphraseProblemText(_l, passphrase, names);
    setState(() => _inputError = problem);
    if (problem != null) return;
    if (await _chat.setup(passphrase) && mounted) _passphraseController.clear();
  }

  Future<void> _unlock() async {
    final passphrase = _passphraseController.text;
    if (_chat.busy || passphrase.isEmpty) return;
    setState(() => _inputError = null);
    if (await _chat.unlock(passphrase) && mounted) _passphraseController.clear();
  }

  Future<void> _unlockWithBiometrics() async {
    setState(() => _inputError = null);
    await _chat.unlockWithBiometrics(chatBiometricPrompt(_l));
  }

  Future<void> _openSettings() => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => ChatSettingsSheet(
          chat: _chat,
          title: widget.title,
          canBlock: widget.room.isPrivate && widget.api.chatPlusEnabled,
        ),
      );

  Future<void> _openActions(ChatDisplayMessage message) async {
    final text = message.content?.text ?? '';
    final plus = widget.api.chatPlusEnabled;
    final own = message.item.isOwn;
    final actions = [
      if (plus && !_chat.blocked) ChatMessageAction.reply,
      if (text.isNotEmpty) ChatMessageAction.copy,
      if (plus && own) ChatMessageAction.delete,
      if (plus && !own) ChatMessageAction.report,
    ];
    if (actions.isEmpty) return;
    final action = await chooseChatMessageAction(context, actions);
    // Inzwischen gesperrt oder abgemeldet: Der Text darf nirgends mehr hin.
    if (action == null || !mounted || !widget.session.isUnlocked) return;
    switch (action) {
      case ChatMessageAction.reply:
        setState(() => _replyTo = message);
        _composeFocus.requestFocus();
      case ChatMessageAction.copy:
        await _copy(text);
      case ChatMessageAction.delete:
        if (await confirmChatAction(
          context,
          title: _l.chatDeleteTitle,
          message: _l.chatDeleteMessage,
          action: _l.chatDelete,
        )) {
          await _chat.deleteMessage(message.item.id);
        }
      case ChatMessageAction.report:
        await _report(message.item.id, chatReportText(text));
    }
  }

  Future<void> _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) _say(_l.chatCopied);
  }

  Future<void> _report(int messageId, String text) async {
    final reason = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => ChatReportSheet(text: text),
    );
    if (reason == null || !mounted || !widget.session.isUnlocked) return;
    if (await _chat.reportMessage(messageId, reason: reason, text: text)) {
      _say(_l.chatReported);
    }
  }

  void _say(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _send() async {
    final draft = _composeController.text;
    final replyTo = _replyTo;
    setState(() => _inputError = null);
    final sent = await _chat.send(draft.trim(), replyTo: replyTo?.item.id);
    if (sent) _replied(replyTo);
    // Inzwischen Weitergeschriebenes bleibt stehen.
    if (sent && mounted && _composeController.text == draft) {
      _composeController.clear();
    }
  }

  void _replied(ChatDisplayMessage? replyTo) {
    if (mounted && replyTo != null && identical(_replyTo, replyTo)) {
      setState(() => _replyTo = null);
    }
  }

  Future<void> _attach() async {
    // Der Grund steht bereits über dem Verlauf.
    if (_chat.blocker != null) return;
    setState(() => _inputError = null);
    final l = _l;
    final replyTo = _replyTo;
    final error = await sendChatMedia(
      context,
      service: _media,
      deliver: (plaintext, mediaIds) async {
        final sent = await _chat.send(
          plaintext,
          mediaIds: mediaIds,
          replyTo: replyTo?.item.id,
        );
        if (!sent) return chatIssueText(l, _chat.issue) ?? l.chatSendFailed;
        _replied(replyTo);
        return null;
      },
    );
    if (error != null && mounted) setState(() => _inputError = error);
  }

  @override
  Widget build(BuildContext context) {
    final l = _l;
    final width = MediaQuery.sizeOf(context).width;
    final subtitle = widget.subtitle;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          if (_chat.phase == ChatPhase.ready) ...[
            IconButton(
              onPressed: _openKeyVerification,
              tooltip: l.keyVerifyTitle,
              icon: const Icon(Icons.verified_user_outlined),
            ),
            const SizedBox(width: WachbuchTokens.targetGap),
            IconButton(
              onPressed: _openSettings,
              tooltip: l.chatSettings,
              icon: const Icon(Icons.tune),
            ),
          ],
        ],
        bottom: subtitle == null
            ? null
            : PreferredSize(
                preferredSize: const Size.fromHeight(20),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ),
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
    final error = _inputError ?? chatIssueText(l, _chat.issue) ?? _chat.loadError;
    switch (_chat.phase) {
      case ChatPhase.loading:
        return const Center(child: CircularProgressIndicator());
      case ChatPhase.error:
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ErrorBanner(message: error ?? l.chatLoadError),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => unawaited(_chat.open()),
              child: Text(l.commonRetry),
            ),
          ],
        );
      case ChatPhase.needsSetup:
      case ChatPhase.locked:
        final setup = _chat.phase == ChatPhase.needsSetup;
        return ChatPassphrasePane(
          setup: setup,
          controller: _passphraseController,
          busy: _chat.busy,
          error: error,
          ownKeyChanged: _chat.ownKeyChanged,
          onSubmit: setup ? _setup : _unlock,
          onBiometrics: !setup && _chat.biometricsEnabled
              ? _unlockWithBiometrics
              : null,
        );
      case ChatPhase.ready:
        final replyTo = _replyTo;
        return Column(
          children: [
            ChatNotices(
              error: error ?? _blockerText(l),
              keyCheck: _chat.keyCheck,
              checker: _chat.checker,
              members: _chat.members,
              onDecided: _refresh,
              nameUncompared: widget.room.isPrivate,
            ),
            Expanded(
              child: ChatBackgroundView(
                child: ChatMessageList(
                  messages: _chat.messages,
                  pending: _chat.pending,
                  sends: _chat.sends,
                  media: _media,
                  onRefresh: _refresh,
                  hasMore: _chat.hasMore,
                  loadingOlder: _chat.loadingOlder,
                  onLoadOlder: () => unawaited(_chat.loadOlder()),
                  onFind: _chat.loadMessage,
                  onActions: _openActions,
                  onRetry: (message) => unawaited(_chat.retryPending(message)),
                  onDiscard: (message) =>
                      unawaited(_chat.discardPending(message)),
                  onCopy: (text) => unawaited(_copy(text)),
                ),
              ),
            ),
            if (_chat.blocked)
              ChatBlockedBar(
                name: widget.title,
                onUnblock: _chat.busy
                    ? null
                    : () => unawaited(_chat.setBlocked(blocked: false)),
              )
            else ...[
              ChatRecipientLine(
                keyCheck: _chat.keyCheck,
                limit: widget.room.scope == 'station' ? 5 : null,
              ),
              ChatComposeBar(
                controller: _composeController,
                focusNode: _composeFocus,
                maxLength: widget.api.chatPlusEnabled ? 2000 : 500,
                hint: widget.room.isPrivate
                    ? l.privateChatComposeHint
                    : l.chatComposeHint,
                replyName: replyTo == null
                    ? null
                    : replyTo.item.isOwn
                        ? l.chatReplyToSelf
                        : l.chatReplyTo(replyTo.item.authorName),
                replyText: replyTo == null
                    ? null
                    : chatPreviewText(l, replyTo.content),
                onReplyCancel: () => setState(() => _replyTo = null),
                onSend: _chat.busy ? null : _send,
                showAttach: widget.api.chatMediaEnabled,
                onAttach: _chat.busy ? null : _attach,
              ),
            ],
          ],
        );
    }
  }
}
