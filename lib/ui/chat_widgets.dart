/// Gemeinsame Bausteine für Wachenchat, Gruppen und Einzelchats.
library;

import 'package:flutter/material.dart';
import 'package:wachbuch_mobile/crypto/recipient_check.dart';
import 'package:wachbuch_mobile/l10n/generated/app_localizations.dart';
import 'package:wachbuch_mobile/models/chat.dart';
import 'package:wachbuch_mobile/state/chat_thread_controller.dart';
import 'package:wachbuch_mobile/theme/design_tokens.dart';
import 'package:wachbuch_mobile/ui/chat_message_list.dart';
import 'package:wachbuch_mobile/ui/chat_privacy_info.dart';
import 'package:wachbuch_mobile/ui/error_banner.dart';
import 'package:wachbuch_mobile/ui/passphrase_field.dart';

String? chatIssueText(AppLocalizations l, ChatIssue? issue) =>
    switch (issue?.problem) {
      null => null,
      ChatProblem.wrongPassphrase => l.chatWrongPassphrase,
      ChatProblem.updateApp => l.chatUpdateApp,
      ChatProblem.checkFirst => l.chatCheckFirst,
      ChatProblem.sendFailed => l.chatSendFailed,
      ChatProblem.biometricsInvalid => l.chatBiometricsInvalid,
      ChatProblem.biometricsFailed => l.chatBiometricsFailed,
      ChatProblem.server => issue!.message,
    };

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

/// Eingabefeld mit Senden-Knopf, darüber die Nachricht, auf die man antwortet.
class ChatComposeBar extends StatelessWidget {
  const ChatComposeBar({
    super.key,
    required this.controller,
    required this.hint,
    required this.onSend,
    this.showAttach = false,
    this.onAttach,
    this.maxLength = 500,
    this.focusNode,
    this.replyName,
    this.replyText,
    this.onReplyCancel,
  });

  final FocusNode? focusNode;

  /// Überschrift und Wortlaut des Zitats; ohne [replyText] keine Antwort.
  final String? replyName;
  final String? replyText;
  final VoidCallback? onReplyCancel;

  /// Server ab 0.30 nehmen 2.000 Zeichen an, ältere 500.
  final int maxLength;
  final TextEditingController controller;
  final String hint;

  /// `null`, solange gesendet wird.
  final VoidCallback? onSend;

  /// Bilder und Videos sind auf dieser Wache eingeschaltet.
  final bool showAttach;
  final VoidCallback? onAttach;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final replyText = this.replyText;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (replyText != null)
              Padding(
                padding: const EdgeInsets.only(bottom: WachbuchTokens.targetGap),
                child: Row(
                  children: [
                    Expanded(
                      child: ChatQuote(name: replyName ?? '', text: replyText),
                    ),
                    const SizedBox(width: WachbuchTokens.targetGap),
                    IconButton(
                      onPressed: onReplyCancel,
                      icon: const Icon(Icons.close),
                      tooltip: l.chatReplyCancel,
                    ),
                  ],
                ),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (showAttach) ...[
                  IconButton(
                    onPressed: onAttach,
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    tooltip: l.chatAttach,
                  ),
                  const SizedBox(width: WachbuchTokens.targetGap),
                ],
                Expanded(
                  child: TextField(
                    controller: controller,
                    focusNode: focusNode,
                    maxLength: maxLength,
                    minLines: 1,
                    maxLines: 5,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(hintText: hint),
                    // Erst kurz vor der Grenze: Vorher stört der Zähler nur.
                    buildCounter: (
                      context, {
                      required currentLength,
                      required isFocused,
                      required maxLength,
                    }) =>
                        maxLength != null && currentLength > maxLength - 100
                            ? Text('$currentLength/$maxLength')
                            : null,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  style: IconButton.styleFrom(
                    minimumSize: const Size.square(WachbuchTokens.mainTarget),
                  ),
                  onPressed: onSend,
                  icon: const Icon(Icons.send),
                  tooltip: l.chatSend,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Steht im gesperrten Einzelchat anstelle des Eingabefelds.
class ChatBlockedBar extends StatelessWidget {
  const ChatBlockedBar({super.key, required this.name, required this.onUnblock});

  final String name;

  /// `null`, solange eine Eingabe läuft.
  final VoidCallback? onUnblock;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.chatBlocked(name), textAlign: TextAlign.center),
            const SizedBox(height: WachbuchTokens.targetGap),
            OutlinedButton(onPressed: onUnblock, child: Text(l.chatUnblock)),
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
    this.onBiometrics,
  });

  /// Nur wenn das Entsperren per Biometrie eingeschaltet ist.
  final VoidCallback? onBiometrics;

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
        if (onBiometrics != null) ...[
          const SizedBox(height: WachbuchTokens.targetGap),
          OutlinedButton.icon(
            onPressed: busy ? null : onBiometrics,
            icon: const Icon(Icons.fingerprint),
            label: Text(l.chatBiometrics),
          ),
        ],
        const SizedBox(height: 16),
        const ChatPrivacyInfo(),
      ],
    );
  }
}
