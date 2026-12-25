import 'package:flutter/material.dart';

import '../theme/design_tokens.dart';

/// Eckige Angabe (Zustand, Frist, Anzahl). Nie antippbar: Antworten und
/// Filter sind runde `ChoiceChip`/`FilterChip`.
class InfoStamp extends StatelessWidget {
  const InfoStamp({
    super.key,
    required this.label,
    this.icon,
    this.iconColor,
    this.foreground,
    this.background,
  });

  final String label;
  final IconData? icon;
  final Color? iconColor;
  final Color? foreground;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final c = WachbuchColors.of(context);
    final color = foreground ?? c.text;
    return Container(
      constraints: const BoxConstraints(minHeight: 36),
      padding: const EdgeInsets.symmetric(
        horizontal: WachbuchTokens.space3,
        vertical: WachbuchTokens.space1,
      ),
      decoration: BoxDecoration(
        color: background ?? c.surfaceSoft,
        border: Border.all(color: foreground ?? c.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: iconColor ?? color),
            const SizedBox(width: WachbuchTokens.space2),
          ],
          Flexible(
            child: Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.labelLarge?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
