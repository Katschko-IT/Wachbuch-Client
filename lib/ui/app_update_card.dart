import 'dart:async';

import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:wachbuch_mobile/l10n/generated/app_localizations.dart';
import 'package:wachbuch_mobile/services/app_update_service.dart';
import 'package:wachbuch_mobile/theme/design_tokens.dart';

/// Gemeinsame Anzeige des Update-Stands für Karte und Dialog.
class AppUpdateStatus extends StatelessWidget {
  const AppUpdateStatus({super.key, required this.service});

  final AppUpdateService service;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final release = service.available;
    final isError = service.phase == AppUpdatePhase.failed ||
        service.phase == AppUpdatePhase.checkFailed;
    final progress = service.progress;
    final text = switch (service.phase) {
      AppUpdatePhase.checking => l.appUpdateChecking,
      AppUpdatePhase.checkFailed => l.appUpdateCheckFailed,
      AppUpdatePhase.permissionNeeded => l.appUpdatePermission,
      AppUpdatePhase.downloading => progress == null
          ? l.appUpdateDownloadingUnknown
          : l.appUpdateDownloading((progress * 100).floor()),
      AppUpdatePhase.verifying => l.appUpdateVerifying,
      AppUpdatePhase.installing => l.appUpdateInstalling,
      AppUpdatePhase.failed => switch (service.error) {
          AppUpdateError.network => l.appUpdateErrorNetwork,
          AppUpdateError.verification => l.appUpdateErrorVerify,
          AppUpdateError.aborted => l.appUpdateErrorAborted,
          _ => l.appUpdateErrorInstall,
        },
      AppUpdatePhase.idle => release != null
          ? l.appUpdateAvailable(release.versionName)
          : service.checked
              ? l.appUpdateUpToDate
              : l.appUpdateNeverChecked,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          liveRegion: service.phase != AppUpdatePhase.downloading,
          child: Text(
            text,
            key: const Key('app-update-status'),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: isError ? theme.colorScheme.error : null,
            ),
          ),
        ),
        if (service.phase == AppUpdatePhase.downloading) ...[
          const SizedBox(height: WachbuchTokens.space2),
          LinearProgressIndicator(value: progress),
        ],
        if (release != null &&
            release.notes.isNotEmpty &&
            service.phase == AppUpdatePhase.idle) ...[
          const SizedBox(height: WachbuchTokens.space2),
          Text(release.notes, style: theme.textTheme.bodyMedium),
        ],
      ],
    );
  }
}

/// Nennt die Adresse zum Abtippen, wenn sich kein Browser öffnen lässt.
Future<void> _openDownloadPage(
  BuildContext context,
  AppUpdateService service,
) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final message = AppLocalizations.of(context)!.updateOpenFailedMessage;
  if (await service.openDownloadPage()) return;
  messenger?.showSnackBar(
    SnackBar(content: Text('$message ${AppUpdateService.downloadPage}')),
  );
}

/// Aktionen, die zum aktuellen Stand passen.
List<Widget> appUpdateActions(BuildContext context, AppUpdateService service) {
  final l = AppLocalizations.of(context)!;
  if (service.phase == AppUpdatePhase.permissionNeeded) {
    return [
      FilledButton(
        key: const Key('app-update-settings'),
        onPressed: () => unawaited(service.openInstallSettings()),
        child: Text(l.appUpdateOpenSettings),
      ),
    ];
  }
  if (service.phase == AppUpdatePhase.downloading ||
      service.phase == AppUpdatePhase.verifying ||
      service.phase == AppUpdatePhase.installing) {
    return [
      OutlinedButton(
        key: const Key('app-update-cancel'),
        onPressed: () => unawaited(service.cancel()),
        child: Text(l.appUpdateCancel),
      ),
    ];
  }
  return [
    if (service.available != null)
      FilledButton(
        key: const Key('app-update-install'),
        onPressed: service.busy ? null : () => unawaited(service.install()),
        child: Text(l.appUpdateInstall),
      ),
    if (service.phase == AppUpdatePhase.failed)
      TextButton(
        key: const Key('app-update-browser'),
        onPressed: () => unawaited(_openDownloadPage(context, service)),
        child: Text(l.appUpdateBrowser),
      ),
  ];
}

/// Karte „App-Update“ unter „Konto“, nur in der Variante „direct“.
class AppUpdateCard extends StatefulWidget {
  const AppUpdateCard({super.key, required this.service, this.installedVersion});

  final AppUpdateService service;

  /// Nur für Tests; sonst liest die Karte die Version selbst.
  final String? installedVersion;

  @override
  State<AppUpdateCard> createState() => _AppUpdateCardState();
}

class _AppUpdateCardState extends State<AppUpdateCard> {
  String? _version;
  bool _auto = true;

  @override
  void initState() {
    super.initState();
    _version = widget.installedVersion;
    unawaited(_load());
  }

  Future<void> _load() async {
    final auto = await widget.service.autoCheckEnabled();
    final version =
        _version ?? (await PackageInfo.fromPlatform()).version;
    if (!mounted) return;
    setState(() {
      _auto = auto;
      _version = version;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(WachbuchTokens.radiusMd),
      child: Padding(
        padding: const EdgeInsets.all(WachbuchTokens.space4),
        child: ListenableBuilder(
          listenable: widget.service,
          builder: (context, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.appUpdateTitle, style: theme.textTheme.titleMedium),
              Text(
                l.appUpdateInstalled(_version ?? '…'),
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: WachbuchTokens.space2),
              AppUpdateStatus(service: widget.service),
              const SizedBox(height: WachbuchTokens.space2),
              Wrap(
                spacing: WachbuchTokens.space2,
                runSpacing: WachbuchTokens.space2,
                children: [
                  ...appUpdateActions(context, widget.service),
                  OutlinedButton(
                    key: const Key('app-update-check'),
                    onPressed: widget.service.busy
                        ? null
                        : () => unawaited(widget.service.check()),
                    child: Text(l.appUpdateCheckNow),
                  ),
                ],
              ),
              SwitchListTile(
                key: const Key('app-update-auto'),
                contentPadding: EdgeInsets.zero,
                title: Text(l.appUpdateAuto),
                subtitle: Text(l.appUpdateAutoHint),
                value: _auto,
                onChanged: (value) {
                  setState(() => _auto = value);
                  unawaited(widget.service.setAutoCheck(value));
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pflicht-Hinweis, wenn der Wachen-Server eine neuere Version verlangt.
///
/// Der Server liefert dafür nur das Ob: Quelle und Installation bleiben allein
/// beim [AppUpdateService]. Schließen lässt sich der Dialog nur, solange dort
/// keine neuere Version bekannt ist, sonst könnte ein Server die App sperren.
class AppUpdateRequiredDialog extends StatelessWidget {
  const AppUpdateRequiredDialog({super.key, required this.service});

  final AppUpdateService service;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return ListenableBuilder(
      listenable: service,
      builder: (context, _) {
        final closable = service.available == null;
        return PopScope(
          canPop: closable,
          child: AlertDialog(
            actionsOverflowButtonSpacing: WachbuchTokens.targetGap,
            title: Text(l.updateTitleRequired),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(l.updateRequiredByServer),
                  const SizedBox(height: WachbuchTokens.space2),
                  AppUpdateStatus(service: service),
                ],
              ),
            ),
            actions: [
              if (closable) ...[
                TextButton(
                  key: const Key('app-update-required-close'),
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l.appUpdateClose),
                ),
                FilledButton(
                  key: const Key('app-update-required-check'),
                  onPressed:
                      service.busy ? null : () => unawaited(service.check()),
                  child: Text(l.appUpdateCheckNow),
                ),
              ],
              ...appUpdateActions(context, service),
            ],
          ),
        );
      },
    );
  }
}

/// Angebot beim App-Start, wenn eine neue Version bereitliegt.
class AppUpdateDialog extends StatelessWidget {
  const AppUpdateDialog({
    super.key,
    required this.service,
    required this.release,
  });

  final AppUpdateService service;
  final AppRelease release;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return ListenableBuilder(
      listenable: service,
      builder: (context, _) => AlertDialog(
        actionsOverflowButtonSpacing: WachbuchTokens.targetGap,
        title: Text(l.appUpdateTitle),
        content: SingleChildScrollView(child: AppUpdateStatus(service: service)),
        actions: [
          if (!service.busy)
            TextButton(
              key: const Key('app-update-later'),
              onPressed: () {
                unawaited(service.dismiss(release));
                Navigator.of(context).pop();
              },
              child: Text(l.appUpdateLater),
            ),
          ...appUpdateActions(context, service),
        ],
      ),
    );
  }
}
