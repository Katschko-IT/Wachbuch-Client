import 'package:flutter/material.dart';
import 'package:wachbuch_mobile/l10n/generated/app_localizations.dart';
import 'package:wachbuch_mobile/models/station_asset.dart';
import 'package:wachbuch_mobile/theme/design_tokens.dart';
import 'package:wachbuch_mobile/ui/section_title.dart';

/// Compact vehicle/device status board for the overview and asset screens.
class AssetStatusBoard extends StatelessWidget {
  const AssetStatusBoard({
    super.key,
    required this.assets,
    this.onAssetTap,
    this.onReportDefect,
  });

  final List<StationAsset> assets;
  final ValueChanged<StationAsset>? onAssetTap;

  /// „Mangel melden“ mit vorgewähltem Bezug (nur Inhaltsrollen).
  final ValueChanged<StationAsset>? onReportDefect;

  @override
  Widget build(BuildContext context) {
    if (assets.isEmpty) return const SizedBox.shrink();
    final l = AppLocalizations.of(context)!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(
          icon: Icons.airport_shuttle_outlined,
          title: l.assetsBoardTitle,
        ),
        const SizedBox(height: WachbuchTokens.space3),
        LayoutBuilder(
          builder: (context, constraints) {
            // Große Schrift auf schmalem Gerät: eine Spalte, sonst brechen
            // Zustand und Knopf mitten im Wort um.
            final readable =
                constraints.maxWidth / MediaQuery.textScalerOf(context).scale(1);
            final columns = readable >= 600
                ? 4
                : readable < 220
                ? 1
                : 2;
            final width =
                (constraints.maxWidth - (WachbuchTokens.space2 * (columns - 1))) /
                columns;
            return Wrap(
              spacing: WachbuchTokens.space2,
              runSpacing: WachbuchTokens.space2,
              children: [
                for (final asset in assets)
                  SizedBox(
                    width: width,
                    child: _AssetCard(
                      asset: asset,
                      onTap: onAssetTap == null ? null : () => onAssetTap!(asset),
                      onReportDefect: onReportDefect == null
                          ? null
                          : () => onReportDefect!(asset),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _AssetCard extends StatelessWidget {
  const _AssetCard({required this.asset, this.onTap, this.onReportDefect});

  final StationAsset asset;
  final VoidCallback? onTap;
  final VoidCallback? onReportDefect;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final tone = WachbuchColors.of(context).tone(switch (asset.status) {
      'ready' => WachbuchTone.success,
      'limited' => WachbuchTone.warning,
      'disinfection' => WachbuchTone.info,
      'workshop' || 'oob' || 'out_of_service' => WachbuchTone.danger,
      _ => WachbuchTone.neutral,
    });
    final statusLabel = switch (asset.status) {
      'ready' => l.assetStatusReady,
      'limited' => l.assetStatusLimited,
      'disinfection' => l.assetStatusDisinfection,
      'workshop' => l.assetStatusWorkshop,
      'out_of_service' => l.assetStatusOutOfService,
      'oob' => l.assetStatusOob,
      _ => l.assetStatusUnknown,
    };

    final content = Padding(
      padding: const EdgeInsets.all(WachbuchTokens.space3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  asset.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (onTap != null) const Icon(Icons.chevron_right, size: 20),
            ],
          ),
          const SizedBox(height: WachbuchTokens.space2),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: WachbuchTokens.space2,
              vertical: WachbuchTokens.space1,
            ),
            decoration: BoxDecoration(
              color: tone.background,
              borderRadius: BorderRadius.circular(WachbuchTokens.radiusSm),
              border: Border.all(color: tone.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  color: tone.accent,
                ),
                const SizedBox(width: WachbuchTokens.space2),
                Flexible(
                  child: Text(
                    statusLabel,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: tone.foreground,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
              ],
            ),
          ),
          if (asset.note.isNotEmpty) ...[
            const SizedBox(height: WachbuchTokens.space2),
            Text(
              asset.note,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
            ),
          ],
        ],
      ),
    );

    final card = onTap == null
        ? content
        : Semantics(
            button: true,
            label: '${asset.label}: $statusLabel',
            child: InkWell(onTap: onTap, child: content),
          );
    return Card(
      clipBehavior: Clip.antiAlias,
      child: onReportDefect == null
          ? card
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                card,
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.all(WachbuchTokens.space2),
                  child: TextButton(
                    key: Key('asset-report-defect-${asset.id}'),
                    // Schmale Karte: weniger Rand und kein Symbol, damit der
                    // Text ganz lesbar bleibt.
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: WachbuchTokens.space3,
                        vertical: WachbuchTokens.space3,
                      ),
                    ),
                    onPressed: onReportDefect,
                    // Vorleser: „Mangel melden: RTW 1“ statt nur „Mangel
                    // melden“ an jeder Karte.
                    child: Text(
                      l.defectQuickTitle,
                      semanticsLabel: l.defectQuickForAsset(asset.label),
                      ),
                ),
                ),
              ],
            ),
    );
  }
}
