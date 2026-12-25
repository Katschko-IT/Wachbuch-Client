/// Aktionen zu einer Nachricht: Auswahl, Rückfragen und Meldung.
library;

import 'package:flutter/material.dart';
import 'package:wachbuch_mobile/l10n/generated/app_localizations.dart';
import 'package:wachbuch_mobile/theme/design_tokens.dart';
import 'package:wachbuch_mobile/ui/pills.dart';

enum ChatMessageAction { reply, copy, delete, report }

Future<ChatMessageAction?> chooseChatMessageAction(
  BuildContext context,
  List<ChatMessageAction> actions,
) =>
    showModalBottomSheet<ChatMessageAction>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) {
        final l = AppLocalizations.of(context)!;
        return SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final action in actions)
                  ListTile(
                    minTileHeight: WachbuchTokens.mainTarget,
                    leading: Icon(switch (action) {
                      ChatMessageAction.reply => Icons.reply,
                      ChatMessageAction.copy => Icons.copy_outlined,
                      ChatMessageAction.delete => Icons.delete_outline,
                      ChatMessageAction.report => Icons.flag_outlined,
                    }),
                    title: Text(switch (action) {
                      ChatMessageAction.reply => l.chatReply,
                      ChatMessageAction.copy => l.chatCopy,
                      ChatMessageAction.delete => l.chatDelete,
                      ChatMessageAction.report => l.chatReport,
                    }),
                    onTap: () => Navigator.of(context).pop(action),
                  ),
              ],
            ),
          ),
        );
      },
    );

/// Rückfrage vor Löschen und Blockieren.
Future<bool> confirmChatAction(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        actionsOverflowButtonSpacing: WachbuchTokens.targetGap,
        scrollable: true,
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(AppLocalizations.of(context)!.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

/// So viele Zeichen nimmt der Server an; er zählt wie [String.runes]. Nullzeichen
/// und halbe Zeichen lehnt er ab: Sie würden eine Nachricht sonst unmeldbar machen.
String chatReportText(String text) => String.fromCharCodes([
      for (final rune in text.runes.take(2000))
        rune == 0 || (rune >= 0xD800 && rune <= 0xDFFF) ? 0xFFFD : rune,
    ]);

/// Zeigt vor dem Absenden im Klartext, was übermittelt wird und wer es liest.
/// Liefert den Grund für den Server oder `null`.
class ChatReportSheet extends StatefulWidget {
  const ChatReportSheet({super.key, required this.text});

  /// Genau dieser Text wird übermittelt.
  final String text;

  @override
  State<ChatReportSheet> createState() => _ChatReportSheetState();
}

class _ChatReportSheetState extends State<ChatReportSheet> {
  String? _reason;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = WachbuchColors.of(context);
    final text = Theme.of(context).textTheme;
    final reason = _reason;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: WachbuchTokens.space3,
          children: [
            Text(l.chatReportTitle, style: text.titleLarge),
            Text(l.chatReportSent),
            Text(l.chatReportReaders),
            Text(l.chatReportUnproven),
            Text(l.chatReportText, style: text.titleSmall),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: c.surfaceSoft,
                border: Border.all(color: c.line),
              ),
              child: Text(widget.text.isEmpty ? l.chatReportNoText : widget.text),
            ),
            Text(l.chatReportReason, style: text.titleSmall),
            ChoicePills<String>(
              values: const ['privacy', 'harassment', 'inappropriate', 'other'],
              selected: reason,
              label: (value) => switch (value) {
                'privacy' => l.chatReportPrivacy,
                'harassment' => l.chatReportHarassment,
                'inappropriate' => l.chatReportInappropriate,
                _ => l.chatReportOther,
              },
              onSelected: (value) => setState(() => _reason = value),
            ),
            FilledButton(
              onPressed:
                  reason == null ? null : () => Navigator.of(context).pop(reason),
              child: Text(l.chatReportAction),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l.commonCancel),
            ),
          ],
        ),
      ),
    );
  }
}
