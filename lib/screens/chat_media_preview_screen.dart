import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/crypto/chat_media.dart';
import 'package:wachbuch_mobile/l10n/generated/app_localizations.dart';
import 'package:wachbuch_mobile/services/chat_media_device.dart';
import 'package:wachbuch_mobile/services/chat_media_service.dart';
import 'package:wachbuch_mobile/state/chat_media_store.dart';
import 'package:wachbuch_mobile/ui/chat_media_view.dart';
import 'package:wachbuch_mobile/ui/error_banner.dart';
import '../theme/design_tokens.dart';

/// Verschlüsselt und sendet die Nachricht; liefert die Fehlermeldung oder
/// `null`, wenn sie gesendet wurde.
typedef ChatMediaDeliver = Future<String?> Function(
  String plaintext,
  List<String> mediaIds,
);

String _problemText(AppLocalizations l, ChatMediaProblem problem) => switch (problem) {
      ChatMediaProblem.unavailable => l.chatMediaErrorUnavailable,
      ChatMediaProblem.unsupported => l.chatMediaErrorUnsupported,
      ChatMediaProblem.tooLarge => l.chatMediaErrorTooLarge,
      ChatMediaProblem.failed => l.chatMediaErrorFailed,
    };

/// Ganzer Ablauf hinter dem Knopf „Bild oder Video senden“: Hinweis, Auswahl,
/// Vorschau, Senden. Liefert eine Fehlermeldung für die Chat-Seite oder `null`.
Future<String?> sendChatMedia(
  BuildContext context, {
  required ChatMediaService service,
  required ChatMediaDeliver deliver,
}) async {
  final l = AppLocalizations.of(context)!;
  final store = service.store;
  final epoch = store.epoch;
  if (!await store.hintSeen()) {
    if (!context.mounted) return null;
    if (await _showHint(context) != true) return null;
    if (epoch != store.epoch) return null;
    await store.markHintSeen();
  }
  if (!context.mounted) return null;
  final source = await _chooseSource(context);
  if (source == null) return null;
  final File? picked;
  try {
    picked = await service.device.pick(source);
  } on ChatMediaDeviceException catch (error) {
    return _problemText(l, error.problem);
  }
  if (picked == null) return null;
  // Während Kamera oder Mediathek offen waren, verlassen oder abgemeldet.
  if (!context.mounted || epoch != store.epoch) {
    discardPicked(picked);
    return null;
  }
  await Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => ChatMediaPreviewScreen(
      service: service,
      original: picked!,
      deliver: deliver,
    ),
  ));
  return null;
}

Future<bool?> _showHint(BuildContext context) => showDialog<bool>(
      context: context,
      builder: (context) {
        final l = AppLocalizations.of(context)!;
        return AlertDialog(
          actionsOverflowButtonSpacing: WachbuchTokens.targetGap,
          title: Text(l.chatMediaHintTitle),
          content: SingleChildScrollView(child: Text(l.chatMediaHintBody)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l.commonCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l.chatMediaHintAccept),
            ),
          ],
        );
      },
    );

Future<ChatMediaSource?> _chooseSource(BuildContext context) =>
    showModalBottomSheet<ChatMediaSource>(
      context: context,
      builder: (context) {
        final l = AppLocalizations.of(context)!;
        return SafeArea(
          // Querformat und große Schrift: blättern statt abschneiden.
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (source, icon, label) in [
                  (
                    ChatMediaSource.takePhoto,
                    Icons.photo_camera_outlined,
                    l.chatMediaTakePhoto,
                  ),
                  (
                    ChatMediaSource.recordVideo,
                    Icons.videocam_outlined,
                    l.chatMediaRecordVideo,
                  ),
                  (
                    ChatMediaSource.library,
                    Icons.photo_library_outlined,
                    l.chatMediaLibrary,
                  ),
                ])
                  ListTile(
                    leading: Icon(icon),
                    title: Text(label),
                    onTap: () => Navigator.of(context).pop(source),
                  ),
              ],
            ),
          ),
        );
      },
    );

/// Verkleinert die gewählte Datei, zeigt sie mit Größe und sendet sie.
class ChatMediaPreviewScreen extends StatefulWidget {
  const ChatMediaPreviewScreen({
    super.key,
    required this.service,
    required this.original,
    required this.deliver,
  });

  final ChatMediaService service;
  final File original;
  final ChatMediaDeliver deliver;

  @override
  State<ChatMediaPreviewScreen> createState() => _ChatMediaPreviewScreenState();
}

class _ChatMediaPreviewScreenState extends State<ChatMediaPreviewScreen> {
  final _caption = TextEditingController();
  late final int _epoch = widget.service.store.epoch;
  PreparedChatMedia? _media;
  double? _progress;
  bool _sending = false;
  String? _error;

  /// Bereits hochgeladen; ein zweiter Versuch lädt nicht noch einmal hoch.
  ChatMediaItem? _uploaded;

  /// Seite geschlossen. `mounted` bleibt bis zum Ende der Animation wahr.
  bool _closed = false;

  bool get _active => mounted && !_closed && _epoch == widget.service.store.epoch;

  @override
  void initState() {
    super.initState();
    unawaited(_prepare());
  }

  @override
  void dispose() {
    _closed = true;
    _caption.dispose();
    if (_media == null && _error == null) unawaited(widget.service.device.cancel());
    _deleteFile(_media);
    super.dispose();
  }

  void _deleteFile(PreparedChatMedia? media) {
    final file = media?.file;
    if (file != null) ChatMediaStore.deleteFile(file);
  }

  Future<void> _prepare() async {
    try {
      final media = await widget.service.device.prepare(
        widget.original,
        onProgress: (value) {
          if (mounted) setState(() => _progress = value);
        },
      );
      if (!_active) return _deleteFile(media);
      setState(() => _media = media);
    } on ChatMediaDeviceException catch (error) {
      if (!mounted) return;
      setState(() => _error = _problemText(AppLocalizations.of(context)!, error.problem));
    }
  }

  Future<void> _send() async {
    final media = _media;
    if (media == null || _sending || !_active) return;
    final l = AppLocalizations.of(context)!;
    setState(() {
      _sending = true;
      _error = null;
    });
    String? error;
    try {
      final item = _uploaded ??= await widget.service.upload(media);
      // Nach dem Schließen nichts mehr senden. Der Server verwirft Blöcke ohne
      // Nachricht nach 24 Stunden.
      if (!_active) return;
      error = await widget.deliver(
        ChatContent.encode(_caption.text.trim(), item),
        [item.id],
      );
    } on ApiException catch (e) {
      error = e.message;
    } on Object {
      error = l.chatSendFailed;
    }
    if (!mounted || _closed) return;
    if (error == null) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _sending = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final media = _media;
    return PopScope(
      onPopInvokedWithResult: (didPop, _) => _closed = _closed || didPop,
      child: Scaffold(
        appBar: AppBar(title: Text(l.chatMediaPreviewTitle)),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (media != null)
                ..._preview(l, media)
              else if (_error != null)
                ErrorBanner(message: _error!)
              else ...[
                const SizedBox(height: 48),
                Center(child: CircularProgressIndicator(value: _progress)),
                const SizedBox(height: 16),
                Text(l.chatMediaPreparing, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                Center(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l.commonCancel),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _preview(AppLocalizations l, PreparedChatMedia media) {
    final file = media.file;
    final size = _sizeLabel(media.bytes.length);
    final duration = media.durationMs;
    return [
      ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.5),
        child: Center(
          child: file == null
              ? Image.memory(media.bytes, semanticLabel: l.chatMediaImage)
              : widget.service.device.videoView(file),
        ),
      ),
      const SizedBox(height: 12),
      Text(
        [
          l.chatMediaSize(size),
          if (duration != null) chatMediaDuration(duration),
        ].join(' · '),
        style: Theme.of(context).textTheme.bodySmall,
      ),
      if (media.shortened) Text(l.chatMediaShortened),
      const SizedBox(height: 12),
      TextField(
        controller: _caption,
        enabled: !_sending,
        maxLength: 500,
        minLines: 1,
        maxLines: 3,
        decoration: InputDecoration(labelText: l.chatMediaCaption, counterText: ''),
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          const Icon(Icons.privacy_tip_outlined, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text(l.chatMediaHintTitle)),
        ],
      ),
      const SizedBox(height: 16),
      // Neben dem Knopf, damit der Fehler ohne Blättern auffällt.
      if (_error != null) ...[
        ErrorBanner(message: _error!),
        const SizedBox(height: 12),
      ],
      if (_sending) ...[
        const LinearProgressIndicator(),
        const SizedBox(height: 8),
        Text(l.chatMediaSending, textAlign: TextAlign.center),
      ] else
        FilledButton.icon(
          onPressed: _send,
          icon: const Icon(Icons.send),
          label: Text(l.chatSend),
        ),
    ];
  }

  String _sizeLabel(int bytes) {
    final kib = bytes / 1024;
    if (kib < 1024) return '${kib.ceil()} KB';
    final decimal = Localizations.localeOf(context).languageCode == 'de' ? ',' : '.';
    return '${(kib / 1024).toStringAsFixed(1).replaceAll('.', decimal)} MB';
  }
}
