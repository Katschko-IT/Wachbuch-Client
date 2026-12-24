import 'package:flutter/material.dart';
import 'package:wachbuch_mobile/l10n/generated/app_localizations.dart';

/// Kurze Erklärung, was der Betreiber sehen kann und was nicht.
class ChatPrivacyInfo extends StatelessWidget {
  const ChatPrivacyInfo({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        leading: const Icon(Icons.info_outline),
        title: Text(l.chatPrivacyTitle),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final text in [
            l.chatPrivacyContent,
            l.chatPrivacyVisible,
            l.chatPrivacyApp,
            l.chatPrivacyCompare,
            l.chatPrivacyLost,
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(text),
            ),
        ],
      ),
    );
  }
}
