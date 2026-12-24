import 'package:flutter/material.dart';

import '../theme/design_tokens.dart';

/// Beschriftung für Chips: bricht um, statt am Rand abgeschnitten zu werden.
///
/// Haken und Seitenrand gehören hier zur Beschriftung, denn ein Chip rechnet
/// beides beim Umbruch nicht ein und schneidet sonst die letzte Zeile ab.
class PillLabel extends StatelessWidget {
  const PillLabel(this.text, {super.key, this.selected = false});

  final String text;
  final bool selected;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: WachbuchTokens.space4),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (selected) ...[
          Icon(
            Icons.check,
            size: 20,
            color: DefaultTextStyle.of(context).style.color,
          ),
          const SizedBox(width: WachbuchTokens.space1),
        ],
        Flexible(
          child: Text(
            text,
            textAlign: TextAlign.center,
            softWrap: true,
            maxLines: 6,
            overflow: TextOverflow.visible,
          ),
        ),
      ],
    ),
  );
}

/// Beschriftung für den schwebenden Knopf: höchstens so breit, dass er mit
/// Symbol und Innenabstand auf den Bildschirm passt; längerer Text bricht um.
class FabLabel extends StatelessWidget {
  const FabLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxWidth: MediaQuery.sizeOf(context).width - 120,
    ),
    child: Text(text, textAlign: TextAlign.center),
  );
}

/// Genau eine Antwort aus wenigen, als runde Knöpfe mit Abstand.
///
/// Statt `SegmentedButton`: Dessen Felder sind gleich breit und schneiden
/// lange Wörter bei großer Schrift ab.
class ChoicePills<T> extends StatelessWidget {
  const ChoicePills({
    super.key,
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelected,
    this.itemKey,
  });

  final Iterable<T> values;
  final T? selected;
  final String Function(T value) label;

  /// `null` sperrt die ganze Gruppe.
  final ValueChanged<T>? onSelected;
  final Key Function(T value)? itemKey;

  @override
  Widget build(BuildContext context) {
    final select = onSelected;
    return Wrap(
      spacing: WachbuchTokens.targetGap,
      runSpacing: WachbuchTokens.targetGap,
      children: [
        for (final value in values)
          ChoiceChip(
            key: itemKey?.call(value),
            label: PillLabel(label(value), selected: value == selected),
            selected: value == selected,
            onSelected: select == null ? null : (_) => select(value),
          ),
      ],
    );
  }
}
