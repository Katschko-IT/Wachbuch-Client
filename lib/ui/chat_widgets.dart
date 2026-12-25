/// Gemeinsame Bausteine für Wachenchat, Gruppen und Einzelchats.
library;

import 'package:flutter/material.dart';
import 'package:wachbuch_mobile/crypto/chat_media.dart';
import 'package:wachbuch_mobile/crypto/e2ee.dart';
import 'package:wachbuch_mobile/crypto/recipient_check.dart';
import 'package:wachbuch_mobile/l10n/generated/app_localizations.dart';
import 'package:wachbuch_mobile/models/chat.dart';
import 'package:wachbuch_mobile/services/chat_media_service.dart';
import 'package:wachbuch_mobile/theme/design_tokens.dart';
import 'package:wachbuch_mobile/ui/chat_media_view.dart';
import 'package:wachbuch_mobile/ui/chat_privacy_info.dart';
import 'package:wachbuch_mobile/ui/error_banner.dart';
import 'package:wachbuch_mobile/ui/passphrase_field.dart';

/// Lokal entschlüsselte Nachricht; [content] ist `null`, wenn sie nicht lesbar
/// ist. Lebt nur im Speicher der geöffneten Seite.
class ChatDisplayMessage {
  const ChatDisplayMessage._(this.item, this.content);

  final ChatFeedItem item;
  final ChatContent? content;

  /// Entschlüsselt [items]. Unveränderte Nachrichten aus [previous] werden
  /// übernommen, damit die regelmäßige Aktualisierung nicht jedes Mal den
  /// ganzen Verlauf neu entschlüsselt.
  static List<ChatDisplayMessage> decryptAll(
    List<ChatFeedItem> items,
    Map<String, dynamic> privateJwk,
    List<ChatDisplayMessage> previous,
  ) {
    final known = {for (final message in previous) message.item.id: message};
    return [
      for (final item in items)
        ChatDisplayMessage._(
          item,
          _sameEnvelope(known[item.id]?.item, item)
              ? known[item.id]!.content
              : _decrypt(item, privateJwk),
        ),
    ];
  }

  static bool _sameEnvelope(ChatFeedItem? a, ChatFeedItem b) =>
      a != null &&
      a.isEncrypted == b.isEncrypted &&
      a.ciphertext == b.ciphertext &&
      a.nonce == b.nonce &&
      a.legacyBody == b.legacyBody &&
      (a.wrap == null) == (b.wrap == null);

  static ChatContent? _decrypt(ChatFeedItem item, Map<String, dynamic> privateJwk) {
    if (!item.readable) return null;
    try {
      final plain = E2ee.decryptEnvelope(item.toEnvelope(), privateJwk);
      // Dateien nur aus verschlüsselten Nachrichten: Unverschlüsseltes könnte
      // auch der Server geschrieben haben.
      return item.isEncrypted ? ChatContent.parse(plain) : ChatContent(plain);
    } on Object {
      return null;
    }
  }
}

/// Verlauf, der bei der neuesten Nachricht beginnt. Wer unten steht, sieht neue
/// Nachrichten sofort; wer zurückgeblättert hat, behält seine Stelle.
class ChatMessageList extends StatefulWidget {
  const ChatMessageList({
    super.key,
    required this.messages,
    required this.media,
    required this.onRefresh,
  });

  final List<ChatDisplayMessage> messages;
  final ChatMediaService media;
  final Future<void> Function() onRefresh;

  @override
  State<ChatMessageList> createState() => _ChatMessageListState();
}

class _ChatMessageListState extends State<ChatMessageList> {
  final _controller = ScrollController();

  @override
  void didUpdateWidget(ChatMessageList oldWidget) {
    super.didUpdateWidget(oldWidget);
    final newest = widget.messages.lastOrNull?.item;
    if (newest == null || !newest.isOwn) return;
    if (newest.id == oldWidget.messages.lastOrNull?.item.id) return;
    // Eigene neue Nachricht: ans Ende springen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_controller.hasClients) _controller.jumpTo(0);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      child: widget.messages.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 64),
                  child: Center(child: Text(l.chatEmpty)),
                ),
              ],
            )
          // Ein einziges Kind statt `ListView.builder`: Die Höhe ist dann exakt
          // bekannt. Der Server liefert höchstens 80 Nachrichten.
          : ListView(
              controller: _controller,
              reverse: true,
              physics: const _KeepPlacePhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              padding: const EdgeInsets.all(12),
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final message in widget.messages)
                      _MessageBubble(
                        key: ValueKey(message.item.id),
                        message: message,
                        media: widget.media,
                      ),
                  ],
                ),
              ],
            ),
    );
  }
}

/// Gleicht in der umgekehrten Liste die Höhe neuer Nachrichten aus, solange
/// man nicht am Ende steht.
class _KeepPlacePhysics extends ScrollPhysics {
  const _KeepPlacePhysics({super.parent});

  @override
  _KeepPlacePhysics applyTo(ScrollPhysics? ancestor) =>
      _KeepPlacePhysics(parent: buildParent(ancestor));

  @override
  double adjustPositionForNewDimensions({
    required ScrollMetrics oldPosition,
    required ScrollMetrics newPosition,
    required bool isScrolling,
    required double velocity,
  }) {
    final grown = newPosition.maxScrollExtent - oldPosition.maxScrollExtent;
    if (oldPosition.pixels > 0 &&
        grown > 0 &&
        oldPosition.viewportDimension == newPosition.viewportDimension) {
      return newPosition.pixels + grown;
    }
    return super.adjustPositionForNewDimensions(
      oldPosition: oldPosition,
      newPosition: newPosition,
      isScrolling: isScrolling,
      velocity: velocity,
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({super.key, required this.message, required this.media});

  final ChatDisplayMessage message;
  final ChatMediaService media;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final isOwn = message.item.isOwn;
    final content = message.content;
    final mediaItem = content?.media;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: isOwn ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Text(
            isOwn ? l.chatMe : message.item.authorName,
            style: Theme.of(context).textTheme.labelSmall,
          ),
          if (!message.item.isEncrypted)
            Text(
              l.chatReadableByServer,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: scheme.error,
                  ),
            ),
          const SizedBox(height: 2),
          Container(
            constraints: const BoxConstraints(maxWidth: 320),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: isOwn ? scheme.primaryContainer : scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(WachbuchTokens.radiusLg),
            ),
            child: content != null
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (mediaItem != null)
                        ChatMediaView(item: mediaItem, service: media)
                      else if (content.invalidMedia)
                        ChatMediaNotice(message: l.chatMediaInvalid),
                      if (content.text.isNotEmpty) ...[
                        if (mediaItem != null || content.invalidMedia)
                          const SizedBox(height: 6),
                        Text(
                          content.text,
                          style: TextStyle(
                            color:
                                isOwn ? scheme.onPrimaryContainer : scheme.onSurface,
                          ),
                        ),
                      ],
                    ],
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.lock_outline, size: 14, color: scheme.onSurfaceVariant),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          l.chatUnreadable,
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

/// Fehler und Schlüsselhinweise über dem Verlauf, mit den Entscheidungen dazu.
class ChatNotices extends StatelessWidget {
  const ChatNotices({
    super.key,
    required this.error,
    required this.keyCheck,
    required this.checker,
    required this.members,
    required this.onDecided,
    this.nameUncompared = false,
  });

  /// Im Einzelchat: nennen, dass die Nummer noch nicht verglichen ist. Der
  /// erste Schlüssel gilt sonst stillschweigend als echt.
  final bool nameUncompared;
  final String? error;
  final RecipientCheck? keyCheck;
  final RecipientChecker checker;
  final List<ChatMemberKey> members;

  /// Nach einer Entscheidung neu laden.
  final Future<void> Function() onDecided;

  Future<void> _decide(Future<void> Function() action) async {
    await action();
    await onDecided();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final check = keyCheck;
    final messages = [
      ?error,
      if (checker.session.weakPassphrase) l.chatPassphraseWeak,
      if (check != null) ...[
        if (check.ownMismatch) l.privateChatOwnKeyMismatch,
        if (check.skipped.isNotEmpty) l.chatKeySkipped(check.skipped.join(', ')),
      ],
    ];
    if (messages.isEmpty && check == null) return const SizedBox.shrink();
    return Flexible(
      child: SingleChildScrollView(
        child: Column(
          children: [
            for (final message in messages.toSet())
              Padding(
                padding: const EdgeInsets.all(12),
                child: ErrorBanner(message: message),
              ),
            for (final key in check?.changed ?? const <ChangedKey>[])
              _KeyDecision(
                text: key.wasConfirmed
                    ? l.chatKeyChanged(key.member.label)
                    : l.chatKeyChangedSeen(key.member.label),
                number: key.fingerprint,
                actions: {
                  l.chatKeyCompared: () => _decide(() => checker.confirm(key)),
                  if (!key.wasConfirmed)
                    l.chatKeyUseAnyway: () => _decide(() => checker.accept(key)),
                },
              ),
            if (check != null && check.added.isNotEmpty)
              _KeyDecision(
                text: l.chatNewPeople(
                  check.added.map((member) => member.label).join(', '),
                ),
                actions: {
                  l.chatNewPeopleSeen: () =>
                      _decide(() => checker.welcome(members)),
                },
              ),
            if (nameUncompared &&
                check != null &&
                !check.blocked &&
                check.uncompared.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                child: Text(
                  l.chatKeyNotCompared(check.uncompared.join(', ')),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            if (check != null && check.replaced.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                child: Text(
                  l.chatKeyReplaced(check.replaced.join(', ')),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _KeyDecision extends StatelessWidget {
  const _KeyDecision({required this.text, required this.actions, this.number});

  final String text;
  final String? number;
  final Map<String, VoidCallback> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.all(12),
      color: theme.colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              liveRegion: true,
              child: Text(
                text,
                style: TextStyle(color: theme.colorScheme.onErrorContainer),
              ),
            ),
            if (number != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: SelectableText(
                  number!,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    color: theme.colorScheme.onErrorContainer,
                  ),
                ),
              ),
            const SizedBox(height: 8),
            for (final action in actions.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: WachbuchTokens.targetGap),
                child: FilledButton.tonal(
                  onPressed: action.value,
                  child: Text(action.key, textAlign: TextAlign.center),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Wer die nächste Nachricht lesen kann, sichtbar vor dem Senden.
class ChatRecipientLine extends StatelessWidget {
  const ChatRecipientLine({super.key, required this.keyCheck, this.limit});

  final RecipientCheck? keyCheck;

  /// Nur im Wachenchat: höchstens so viele Namen, der Rest als Zahl.
  final int? limit;

  @override
  Widget build(BuildContext context) {
    final names = keyCheck?.names;
    if (names == null) return const SizedBox.shrink();
    final l = AppLocalizations.of(context)!;
    final shown = limit == null ? names : names.take(limit!).toList();
    final list = shown.join(', ');
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          names.isEmpty
              ? l.chatRecipientsNone
              : shown.length == names.length
                  ? l.chatRecipients(list)
                  : l.chatRecipientsMore(list, names.length - shown.length),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
    );
  }
}

/// Eingabefeld mit Senden-Knopf.
class ChatComposeBar extends StatelessWidget {
  const ChatComposeBar({
    super.key,
    required this.controller,
    required this.hint,
    required this.onSend,
    this.showAttach = false,
    this.onAttach,
  });

  final TextEditingController controller;
  final String hint;

  /// `null`, solange gesendet wird.
  final VoidCallback? onSend;

  /// Bilder und Videos sind auf dieser Wache eingeschaltet.
  final bool showAttach;
  final VoidCallback? onAttach;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
        child: Row(
          children: [
            if (showAttach)
              IconButton(
                onPressed: onAttach,
                icon: const Icon(Icons.add_photo_alternate_outlined),
                tooltip: AppLocalizations.of(context)!.chatAttach,
              ),
            if (showAttach) const SizedBox(width: WachbuchTokens.targetGap),
            Expanded(
              child: TextField(
                controller: controller,
                maxLength: 500,
                minLines: 1,
                maxLines: 3,
                decoration: InputDecoration(hintText: hint, counterText: ''),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              style: IconButton.styleFrom(
                minimumSize: const Size.square(WachbuchTokens.mainTarget),
              ),
              onPressed: onSend,
              icon: const Icon(Icons.send),
              tooltip: AppLocalizations.of(context)!.chatSend,
            ),
          ],
        ),
      ),
    );
  }
}

/// Passphrase zum Einrichten ([setup]) oder Entsperren des Chat-Schlüssels.
class ChatPassphrasePane extends StatelessWidget {
  const ChatPassphrasePane({
    super.key,
    required this.setup,
    required this.controller,
    required this.busy,
    required this.error,
    required this.onSubmit,
    this.ownKeyChanged = false,
  });

  final bool setup;
  final TextEditingController controller;
  final bool busy;
  final String? error;
  final VoidCallback onSubmit;

  /// Auf dem Server liegt nicht mehr der zuletzt hier benutzte Schlüssel.
  final bool ownKeyChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(setup ? l.chatSetupTitle : l.chatUnlockTitle, style: text.titleLarge),
        const SizedBox(height: 8),
        Text(setup ? l.chatSetupHint : l.chatUnlockHint, style: text.bodyMedium),
        const SizedBox(height: 16),
        if (ownKeyChanged) ...[
          ErrorBanner(message: l.chatOwnKeyChanged),
          const SizedBox(height: 12),
        ],
        if (error != null) ...[
          ErrorBanner(message: error!),
          const SizedBox(height: 12),
        ],
        PassphraseField(
          controller: controller,
          label: l.chatPassphrase,
          suggest: setup,
          onSubmitted: onSubmit,
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: busy ? null : onSubmit,
          child: busy
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(setup ? l.chatSetupAction : l.chatUnlockAction),
        ),
        const SizedBox(height: 16),
        const ChatPrivacyInfo(),
      ],
    );
  }
}
