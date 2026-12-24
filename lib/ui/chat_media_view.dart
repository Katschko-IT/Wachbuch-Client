/// Bild oder Video in einer Chat-Nachricht.
library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/crypto/chat_media.dart';
import 'package:wachbuch_mobile/l10n/generated/app_localizations.dart';
import 'package:wachbuch_mobile/services/chat_media_service.dart';
import 'package:wachbuch_mobile/state/chat_media_store.dart';
import 'package:wachbuch_mobile/theme/design_tokens.dart';

String chatMediaDuration(int milliseconds) {
  final seconds = (milliseconds / 1000).round();
  return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}

/// Kurzer Hinweis anstelle einer Datei.
class ChatMediaNotice extends StatelessWidget {
  const ChatMediaNotice({super.key, required this.message, this.onTap});

  final String message;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    if (onTap != null) {
      return OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.square(WachbuchTokens.touchTarget),
        ),
        onPressed: onTap,
        icon: const Icon(Icons.refresh, size: 18),
        label: Text(message),
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.hide_image_outlined, size: 18, color: color),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            message,
            style: TextStyle(color: color, fontStyle: FontStyle.italic),
          ),
        ),
      ],
    );
  }
}

class ChatMediaView extends StatefulWidget {
  const ChatMediaView({super.key, required this.item, required this.service});

  final ChatMediaItem item;
  final ChatMediaService service;

  @override
  State<ChatMediaView> createState() => _ChatMediaViewState();
}

class _ChatMediaViewState extends State<ChatMediaView> {
  Uint8List? _image;
  bool _busy = false;
  double? _progress;
  String Function(AppLocalizations l)? _failure;

  /// `false`, wenn ein neuer Versuch nichts ändern kann.
  bool _canRetry = true;

  /// Nur Bilder in Reichweite des sichtbaren Bereichs laden und halten.
  bool _near = false;
  ScrollPosition? _position;

  bool get _isImage => widget.item.kind == ChatMediaKind.image;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isImage) return;
    final position = Scrollable.maybeOf(context)?.position;
    if (position != _position) {
      _position?.removeListener(_checkNear);
      _position = position?..addListener(_checkNear);
    }
    _checkNearAfterLayout();
  }

  @override
  void didUpdateWidget(ChatMediaView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_isImage) _checkNearAfterLayout();
  }

  @override
  void dispose() {
    _position?.removeListener(_checkNear);
    super.dispose();
  }

  void _checkNearAfterLayout() =>
      WidgetsBinding.instance.addPostFrameCallback((_) => _checkNear());

  void _checkNear() {
    if (!mounted) return;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    final screen = MediaQuery.sizeOf(context).height;
    final top = box.localToGlobal(Offset.zero).dy;
    final near = top < screen * 2 && top + box.size.height > -screen;
    if (near == _near) return;
    _near = near;
    if (near) {
      if (_failure == null) unawaited(_loadImage());
    } else if (_image != null) {
      setState(() => _image = null);
    }
  }

  Future<void> _guard(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _progress = null;
      _failure = null;
    });
    try {
      await action();
    } on ApiException catch (error) {
      _canRetry = error.statusCode != 410 && error.statusCode != 404;
      _failure = switch (error.statusCode) {
        410 => (l) => l.chatMediaExpired,
        404 => (l) => l.chatMediaUnavailable,
        _ => (l) => l.chatMediaLoadFailed,
      };
    } on ChatMediaException {
      _canRetry = false;
      _failure = (l) => l.chatMediaInvalid;
    } on Object {
      _canRetry = true;
      _failure = (l) => l.chatMediaLoadFailed;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _loadImage() => _guard(() async {
        final bytes = await widget.service.loadImage(widget.item);
        if (mounted && _near) setState(() => _image = bytes);
      });

  Future<void> _playVideo() => _guard(() async {
        final epoch = widget.service.store.epoch;
        final file = await widget.service.loadVideo(
          widget.item,
          onProgress: (value) {
            if (mounted) setState(() => _progress = value);
          },
        );
        // Inzwischen weitergegangen oder abgemeldet: nichts zeigen.
        if (!mounted ||
            epoch != widget.service.store.epoch ||
            ModalRoute.of(context)?.isCurrent == false) {
          ChatMediaStore.deleteFile(file);
          return;
        }
        unawaited(Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => _ChatVideoPage(
            file: file,
            child: widget.service.device.videoView(file),
          ),
        )));
      });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final failure = _failure;
    if (failure != null) {
      return ChatMediaNotice(
        message: failure(l),
        onTap: _canRetry ? (_isImage ? _loadImage : _playVideo) : null,
      );
    }
    final ratio = (widget.item.width / widget.item.height).clamp(0.4, 3.0);
    return ClipRect(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: ratio < 1 ? 300 * ratio : 296),
        child: AspectRatio(
          aspectRatio: ratio,
          child: ColoredBox(
            color: Colors.black,
            child: _isImage ? _imageContent(context, l) : _videoContent(l),
          ),
        ),
      ),
    );
  }

  Widget _imageContent(BuildContext context, AppLocalizations l) {
    final bytes = _image;
    if (bytes == null) {
      return _busy ? const Center(child: CircularProgressIndicator()) : const SizedBox();
    }
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => _ChatImagePage(bytes: bytes),
        )),
        child: Image.memory(
          bytes,
          semanticLabel: l.chatMediaImage,
          fit: BoxFit.contain,
          cacheWidth: (296 * MediaQuery.devicePixelRatioOf(context)).round(),
          errorBuilder: (_, _, _) => Center(
            child: Text(l.chatMediaInvalid, style: const TextStyle(color: Colors.white)),
          ),
        ),
      ),
    );
  }

  Widget _videoContent(AppLocalizations l) {
    if (_busy) return Center(child: CircularProgressIndicator(value: _progress));
    final duration = chatMediaDuration(widget.item.durationMs ?? 0);
    return Semantics(
      button: true,
      label: l.chatMediaPlay(duration),
      excludeSemantics: true,
      child: InkWell(
        onTap: _playVideo,
        // Die Kachel hat eine feste Größe: bei großer Schrift verkleinern.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            children: [
              const Icon(Icons.play_circle_outline, size: 48, color: Colors.white),
              Text(
                '${l.chatMediaVideo} · $duration',
                style: const TextStyle(color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChatImagePage extends StatelessWidget {
  const _ChatImagePage({required this.bytes});

  final Uint8List bytes;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(title: Text(l.chatMediaImage)),
      body: InteractiveViewer(
        maxScale: 5,
        child: Center(child: Image.memory(bytes, semanticLabel: l.chatMediaImage)),
      ),
    );
  }
}

/// Spielt ein entschlüsseltes Video ab und löscht die Datei beim Verlassen.
class _ChatVideoPage extends StatefulWidget {
  const _ChatVideoPage({required this.file, required this.child});

  final File file;
  final Widget child;

  @override
  State<_ChatVideoPage> createState() => _ChatVideoPageState();
}

class _ChatVideoPageState extends State<_ChatVideoPage> {
  @override
  void dispose() {
    ChatMediaStore.deleteFile(widget.file);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(title: Text(AppLocalizations.of(context)!.chatMediaVideo)),
        body: SafeArea(child: Center(child: widget.child)),
      );
}

/// Abspielfläche für eine lokale Videodatei.
class ChatVideoView extends StatefulWidget {
  const ChatVideoView({super.key, required this.file});

  final File file;

  @override
  State<ChatVideoView> createState() => _ChatVideoViewState();
}

class _ChatVideoViewState extends State<ChatVideoView> {
  late final _controller = VideoPlayerController.file(widget.file);
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _controller.initialize().then((_) {
      if (mounted) setState(() {});
    }, onError: (_) {
      if (mounted) setState(() => _failed = true);
    });
  }

  @override
  void dispose() {
    unawaited(_controller.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return ValueListenableBuilder(
      valueListenable: _controller,
      builder: (context, value, _) {
        if (_failed || value.hasError) {
          return ColoredBox(
            color: Colors.black,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                l.chatMediaPlayFailed,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          );
        }
        if (!value.isInitialized) {
          return const Center(child: CircularProgressIndicator());
        }
        return AspectRatio(
          aspectRatio: value.aspectRatio,
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              VideoPlayer(_controller),
              Positioned.fill(
                child: Semantics(
                  button: true,
                  label: value.isPlaying
                      ? l.chatMediaPause
                      : l.chatMediaPlay(chatMediaDuration(value.duration.inMilliseconds)),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: value.isPlaying ? _controller.pause : _controller.play,
                    child: value.isPlaying
                        ? const SizedBox()
                        : const Icon(
                            Icons.play_circle_outline,
                            size: 64,
                            color: Colors.white,
                          ),
                  ),
                ),
              ),
              VideoProgressIndicator(_controller, allowScrubbing: true),
            ],
          ),
        );
      },
    );
  }
}
