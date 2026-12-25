import 'dart:async';

import 'package:flutter/material.dart';
import 'package:wachbuch_mobile/l10n/generated/app_localizations.dart';
import 'package:wachbuch_mobile/screens/chat_message_actions.dart';
import 'package:wachbuch_mobile/security/chat_biometrics.dart';
import 'package:wachbuch_mobile/state/chat_thread_controller.dart';
import 'package:wachbuch_mobile/theme/design_tokens.dart';
import 'package:wachbuch_mobile/ui/chat_background.dart';
import 'package:wachbuch_mobile/ui/chat_widgets.dart';
import 'package:wachbuch_mobile/ui/error_banner.dart';
import 'package:wachbuch_mobile/ui/pills.dart';

ChatBiometricPrompt chatBiometricPrompt(AppLocalizations l) =>
    ChatBiometricPrompt(title: l.chatUnlockTitle, cancel: l.commonCancel);

/// Entsperren per Biometrie, Hintergrundbild und, im Einzelchat, Blockieren.
class ChatSettingsSheet extends StatefulWidget {
  const ChatSettingsSheet({
    super.key,
    required this.chat,
    required this.title,
    required this.canBlock,
  });

  final ChatThreadController chat;

  /// Name der anderen Person im Einzelchat.
  final String title;
  final bool canBlock;

  @override
  State<ChatSettingsSheet> createState() => _ChatSettingsSheetState();
}

class _ChatSettingsSheetState extends State<ChatSettingsSheet> {
  /// `null`, solange das Gerät noch nicht geantwortet hat.
  bool? _available;

  @override
  void initState() {
    super.initState();
    unawaited(widget.chat.checkBiometrics().then((available) {
      if (mounted) setState(() => _available = available);
    }));
  }

  Future<void> _switchBiometrics(bool on) async {
    if (on) {
      await widget.chat.enableBiometrics(
        chatBiometricPrompt(AppLocalizations.of(context)!),
      );
    } else {
      await widget.chat.disableBiometrics();
    }
  }

  Future<void> _toggleBlock() async {
    final l = AppLocalizations.of(context)!;
    final block = !widget.chat.blocked;
    if (block &&
        !await confirmChatAction(
          context,
          title: l.chatBlockTitle(widget.title),
          message: l.chatBlockMessage(widget.title),
          action: l.chatBlockAction,
        )) {
      return;
    }
    if (await widget.chat.setBlocked(blocked: block) && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final text = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable:
          Listenable.merge([widget.chat, ChatBackgroundChoice.selected]),
      builder: (context, _) {
        final chat = widget.chat;
        final issue = chatIssueText(l, chat.issue);
        final background = ChatBackgroundChoice.selected.value;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: WachbuchTokens.space3,
              children: [
                Text(l.chatSettings, style: text.titleLarge),
                if (issue != null) ErrorBanner(message: issue),
                SwitchListTile(
                  key: const Key('chat-biometrics'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.chatBiometrics),
                  subtitle: Text(
                    _available == false
                        ? l.chatBiometricsUnavailable
                        : l.chatBiometricsHint,
                  ),
                  value: chat.biometricsEnabled,
                  // Ausschalten geht immer.
                  onChanged: chat.busy ||
                          (_available != true && !chat.biometricsEnabled)
                      ? null
                      : _switchBiometrics,
                ),
                Text(l.chatBackground, style: text.titleMedium),
                Text(l.chatBackgroundHint, style: text.bodySmall),
                ChoicePills<ChatBackground?>(
                  values: [null, ...ChatBackgroundChoice.available],
                  selected: background,
                  label: (value) => value?.label(l) ?? l.chatBackgroundNone,
                  onSelected: ChatBackgroundChoice.choose,
                ),
                if (background != null)
                  SizedBox(height: 120, child: ChatBackgroundImage(background)),
                if (widget.canBlock) ...[
                  const Divider(),
                  if (chat.blocked) Text(l.chatBlocked(widget.title)),
                  OutlinedButton(
                    onPressed: chat.busy ? null : _toggleBlock,
                    child: Text(
                      chat.blocked ? l.chatUnblock : l.chatBlock(widget.title),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
