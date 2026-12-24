import 'package:flutter/material.dart';
import 'package:wachbuch_mobile/theme/design_tokens.dart';
import 'package:wachbuch_mobile/l10n/generated/app_localizations.dart';

/// Visible only when the app detects a connectivity loss so the user can
/// trigger a manual retry without leaving the current screen.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({
    super.key,
    required this.visible,
    required this.onRetry,
  });

  final bool visible;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (!visible) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    return Material(
      color: Theme.of(context).colorScheme.errorContainer,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        // Bei großer Schrift rutscht der Knopf unter den Text.
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: WachbuchTokens.targetGap,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.signal_wifi_off),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(l?.offlineBannerTitle ?? 'Keine Verbindung'),
                ),
              ],
            ),
            TextButton(
              onPressed: onRetry,
              child: Text(l?.offlineBannerRetry ?? 'Erneut'),
            ),
          ],
        ),
      ),
    );
  }
}
