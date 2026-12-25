/// Verlauf einer Unterhaltung mit Tageslinien, Zitaten und wartenden Nachrichten.
library;

import 'dart:async';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:wachbuch_mobile/crypto/chat_media.dart';
import 'package:wachbuch_mobile/l10n/generated/app_localizations.dart';
import 'package:wachbuch_mobile/services/chat_media_service.dart';
import 'package:wachbuch_mobile/state/chat_display_message.dart';
import 'package:wachbuch_mobile/state/chat_outbox.dart';
import 'package:wachbuch_mobile/state/chat_thread_controller.dart';
import 'package:wachbuch_mobile/theme/design_tokens.dart';
import 'package:wachbuch_mobile/ui/chat_media_view.dart';
import 'package:wachbuch_mobile/ui/date_time_text.dart';
import 'package:wachbuch_mobile/ui/info_stamp.dart';

/// Kurzer Wortlaut für Zitat und Übersicht.
String chatPreviewText(AppLocalizations l, ChatContent? content) {
  if (content == null) return l.chatUnreadable;
  if (content.text.isNotEmpty) return content.text;
  return switch (content.media?.kind) {
    ChatMediaKind.image => l.chatMediaImage,
    ChatMediaKind.video => l.chatMediaVideo,
    null => content.invalidMedia ? l.chatMediaInvalid : '',
  };
}

String chatAuthorName(AppLocalizations l, ChatDisplayMessage message) =>
    message.item.isOwn ? l.chatMe : message.item.authorName;

/// Eine Zeile des Verlaufs: entweder [message] oder [pending].
class _Entry {
  _Entry({this.message, this.pending, this.day, this.showName = false});

  final ChatDisplayMessage? message;
  final PendingDisplay? pending;

  /// Erste Nachricht dieses Tages: Darüber steht das Datum.
  final DateTime? day;
  final bool showName;

  late final Key key =
      ValueKey<Object>(message?.item.id ?? pending!.message.clientId);

  int? get replyTo => message?.item.replyTo ?? pending?.message.replyTo;
}

/// Verlauf, der bei der neuesten Nachricht beginnt. Wer unten steht, sieht neue
/// Nachrichten sofort; wer zurückgeblättert hat, behält seine Stelle.
///
/// Gebaut wird nur, was in der Nähe des sichtbaren Bereichs liegt. Die Höhe des
/// Ganzen ist deshalb unbekannt; feste Stelle ist stattdessen ein Anker, von dem
/// aus Älteres nach oben und Neueres nach unten wächst.
class ChatMessageList extends StatefulWidget {
  const ChatMessageList({
    super.key,
    required this.messages,
    required this.media,
    required this.onRefresh,
    this.pending = const [],
    this.sends = 0,
    this.hasMore = false,
    this.loadingOlder = false,
    this.onLoadOlder,
    this.onFind,
    this.onActions,
    this.onRetry,
    this.onDiscard,
    this.onCopy,
  });

  /// Älteste zuerst.
  final List<ChatDisplayMessage> messages;

  /// Noch nicht im Verlauf; steht unter den neuesten Nachrichten.
  final List<PendingDisplay> pending;

  /// Steigt, wenn man hier etwas sendet: Dann springt der Verlauf ans Ende.
  final int sends;
  final ChatMediaService media;
  final Future<void> Function() onRefresh;

  /// Es gibt ältere Nachrichten für [onLoadOlder].
  final bool hasMore;
  final bool loadingOlder;
  final VoidCallback? onLoadOlder;

  /// Lädt nach, bis eine ältere Nachricht im Verlauf steht.
  final Future<bool> Function(int messageId)? onFind;

  /// Langes Drücken auf eine Nachricht.
  final void Function(ChatDisplayMessage message)? onActions;
  final void Function(PendingChatMessage message)? onRetry;
  final void Function(PendingChatMessage message)? onDiscard;

  /// Text einer angehaltenen Nachricht kopieren.
  final void Function(String text)? onCopy;

  @override
  State<ChatMessageList> createState() => _ChatMessageListState();
}

class _ChatMessageListState extends State<ChatMessageList> {
  static const _anchorKey = ValueKey('chat-anchor');

  final _controller = ScrollController();
  final _viewportKey = GlobalKey();

  /// Gerade gebaute Nachrichten, zum Messen und Hinspringen.
  final _rows = <int, BuildContext>{};
  late List<_Entry> _entries;
  late Map<Key, int> _positions;
  late Map<int, ChatDisplayMessage> _byId;

  /// Neuere Nachrichten als diese liegen unterhalb des Nullpunkts. `null`: Der
  /// Nullpunkt ist das Ende des Verlaufs.
  int? _anchorId;

  /// Bis hierhin gesehen; danach zählt [_unseen].
  int _seenId = 0;
  bool _awayFromEnd = false;

  /// Nach einem Fehler nur noch auf Knopfdruck weiterladen.
  bool _olderFailed = false;
  bool _finding = false;
  int? _highlightId;
  Timer? _highlightTimer;

  @override
  void initState() {
    super.initState();
    _buildEntries();
    _seenId = _newestId;
    _controller.addListener(_scrolled);
  }

  int get _newestId => widget.messages.lastOrNull?.item.id ?? 0;

  void _buildEntries() {
    DateTime? previousDate;
    Object? previousAuthor;
    _Entry entry(DateTime? date, Object? author, {ChatDisplayMessage? message, PendingDisplay? pending}) {
      final newDay = date != null && !DateUtils.isSameDay(date, previousDate);
      final result = _Entry(
        message: message,
        pending: pending,
        day: newDay ? date : null,
        showName: newDay || author != previousAuthor,
      );
      previousDate = date ?? previousDate;
      previousAuthor = author;
      return result;
    }

    _entries = [
      for (final message in widget.messages)
        entry(
          message.item.createdAt,
          message.item.isOwn
              ? true
              : (message.item.authorId, message.item.authorName),
          message: message,
        ),
      for (final pending in widget.pending)
        entry(pending.message.createdAt, true, pending: pending),
    ];
    _positions = {for (final (index, entry) in _entries.indexed) entry.key: index};
    _byId = {for (final message in widget.messages) message.item.id: message};
  }

  bool get _atEnd {
    if (!_controller.hasClients) return true;
    final position = _controller.position;
    return !position.hasContentDimensions ||
        position.pixels <= position.minScrollExtent + 48;
  }

  @override
  void didUpdateWidget(ChatMessageList oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldEntries = _entries;
    _buildEntries();
    if (widget.messages.firstOrNull?.item.id !=
        oldWidget.messages.firstOrNull?.item.id) {
      _olderFailed = false;
    } else if (oldWidget.loadingOlder && !widget.loadingOlder) {
      _olderFailed = true;
    }
    final sent = widget.sends != oldWidget.sends;
    if (!sent && !_atEnd) return _holdPlace(oldWidget, oldEntries);
    _seenId = _newestId;
    if (!sent && _entries.lastOrNull?.key == oldEntries.lastOrNull?.key) return;
    _anchorId = null;
    if (_controller.hasClients) _controller.position.correctPixels(0);
    if (!sent) return;
    // Läuft das Blättern noch nach, beendet das erst ein echter Sprung.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_controller.hasClients) _controller.jumpTo(0);
    });
  }

  /// Erste Zeile unterhalb des Nullpunkts.
  int _splitOf(List<_Entry> entries) {
    final anchorId = _anchorId;
    if (anchorId == null) return entries.length;
    final found = entries.indexWhere(
      (entry) => entry.message == null || entry.message!.item.id > anchorId,
    );
    return found < 0 ? entries.length : found;
  }

  /// Zeilen zwischen der Nachricht [id] und dem Nullpunkt: Ändern sie sich,
  /// verschiebt sich [id].
  List<Key> _toZero(List<_Entry> entries, int id) {
    final row = entries.indexWhere((entry) => entry.message?.item.id == id);
    final split = _splitOf(entries);
    final between =
        row < split ? entries.sublist(row, split) : entries.sublist(split, row);
    return [for (final entry in between) entry.key];
  }

  /// Sorgt dafür, dass sich im sichtbaren Bereich nichts bewegt.
  void _holdPlace(ChatMessageList oldWidget, List<_Entry> oldEntries) {
    final viewport = _viewportKey.currentContext?.findRenderObject();
    if (viewport is! RenderBox) return;
    // Maßstab ist die Nachricht am unteren Rand, die es noch gibt.
    final end = viewport.localToGlobal(Offset(0, viewport.size.height)).dy;
    int? id;
    double? distance;
    for (final MapEntry(:key, value: row) in _rows.entries) {
      final box = row.findRenderObject();
      if (box is! RenderBox || !box.attached || !_byId.containsKey(key)) continue;
      final below = box.localToGlobal(Offset(0, box.size.height)).dy - end;
      if (distance == null || below.abs() < distance.abs()) {
        id = key;
        distance = below;
      }
    }
    if (id == null) return;
    final before = _toZero(oldEntries, id);
    // Nur Neues am Ende: Es genügt, den Nullpunkt festzuhalten.
    if (_anchorId == null &&
        _entries.lastOrNull?.key != oldEntries.lastOrNull?.key) {
      _anchorId = oldWidget.messages.lastOrNull?.item.id;
    }
    if (listEquals(before, _toZero(_entries, id))) return;
    _anchorId = id;
    // Anders als `correctPixels` gilt das auch, wenn das Blättern nachläuft.
    final position = _controller.position;
    position.correctBy(distance! - position.pixels);
  }

  @override
  void dispose() {
    _highlightTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _scrolled() {
    final position = _controller.position;
    if (!position.hasContentDimensions) return;
    final away = position.pixels > position.minScrollExtent + 300;
    if (away != _awayFromEnd || (_atEnd && _seenId != _newestId)) {
      setState(() {
        _awayFromEnd = away;
        if (!away) _seenId = _newestId;
      });
    }
    if (position.maxScrollExtent - position.pixels < 1000) _loadOlder();
  }

  void _loadOlder() {
    if (widget.hasMore && !widget.loadingOlder && !_olderFailed && !_finding) {
      widget.onLoadOlder?.call();
    }
  }

  void _toEnd() {
    setState(() => _anchorId = null);
    _controller.jumpTo(0);
  }

  Future<void> _jumpTo(int messageId) async {
    if (_finding) return;
    if (!_byId.containsKey(messageId)) {
      setState(() => _finding = true);
      final found = await (widget.onFind?.call(messageId) ?? Future.value(false));
      // Erst danach stehen die neuen Nachrichten in [widget].
      if (mounted) await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      setState(() => _finding = false);
      if (!found || !_byId.containsKey(messageId)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.chatQuoteGone)),
        );
        return;
      }
    }
    final row = _rows[messageId];
    if (row != null && row.mounted) {
      unawaited(Scrollable.ensureVisible(
        row,
        alignment: 0.5,
        duration: WachbuchTokens.animNormal,
      ));
    } else {
      // Noch nicht gebaut: Der Verlauf wird von dort aus aufgebaut.
      setState(() => _anchorId = messageId);
      _controller.jumpTo(-_controller.position.viewportDimension * 0.4);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_controller.hasClients) return;
        final position = _controller.position;
        _controller.jumpTo(position.pixels
            .clamp(position.minScrollExtent, position.maxScrollExtent));
        // Der Anker verschiebt das Ende, auch wenn der Sprung nichts ändert.
        _scrolled();
      });
    }
    _highlightTimer?.cancel();
    setState(() => _highlightId = messageId);
    _highlightTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _highlightId = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    if (_entries.isEmpty) {
      return RefreshIndicator(
        onRefresh: widget.onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 64, horizontal: 12),
              child: Center(child: InfoStamp(label: l.chatEmpty)),
            ),
          ],
        ),
      );
    }
    final split = _splitOf(_entries);
    final unseen = widget.messages.reversed
        .takeWhile((message) => message.item.id > _seenId)
        .where((message) => !message.item.isOwn)
        .length;
    final toEnd = IconButton.filled(
      onPressed: _toEnd,
      icon: const Icon(Icons.arrow_downward),
      tooltip: l.chatToNewest,
    );
    return Stack(
      children: [
        RefreshIndicator(
          onRefresh: widget.onRefresh,
          child: CustomScrollView(
            key: _viewportKey,
            controller: _controller,
            reverse: true,
            center: _anchorKey,
            // Bilder in der Nähe laden, bevor man sie erreicht.
            scrollCacheExtent: const ScrollCacheExtent.pixels(1000),
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverList.builder(
                itemCount: _entries.length - split,
                findChildIndexCallback: (key) {
                  final index = _positions[key];
                  return index == null || index < split ? null : index - split;
                },
                itemBuilder: (context, index) => _row(l, _entries[split + index]),
              ),
              SliverList.builder(
                key: _anchorKey,
                itemCount: split + (widget.hasMore ? 1 : 0),
                findChildIndexCallback: (key) {
                  final index = _positions[key];
                  return index == null || index >= split ? null : split - 1 - index;
                },
                itemBuilder: (context, index) => index < split
                    ? _row(l, _entries[split - 1 - index])
                    : _olderRow(l),
              ),
            ],
          ),
        ),
        if (_awayFromEnd)
          PositionedDirectional(
            end: 12,
            bottom: 12,
            child: unseen == 0
                ? toEnd
                : Badge.count(count: unseen, child: toEnd),
          ),
      ],
    );
  }

  Widget _olderRow(AppLocalizations l) => Padding(
        key: const ValueKey('chat-older'),
        padding: const EdgeInsets.all(12),
        child: Center(
          child: widget.loadingOlder
              ? const SizedBox.square(
                  dimension: WachbuchTokens.touchTarget,
                  child: Padding(
                    padding: EdgeInsets.all(8),
                    child: CircularProgressIndicator(),
                  ),
                )
              : OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, WachbuchTokens.touchTarget),
                  ),
                  onPressed: widget.onLoadOlder,
                  child: Text(l.chatOlder),
                ),
        ),
      );

  Widget _row(AppLocalizations l, _Entry entry) {
    final message = entry.message;
    final day = entry.day;
    final replyTo = entry.replyTo;
    final quote = replyTo == null ? null : _quote(l, replyTo);
    final bubble = message != null
        ? _MessageBubble(
            message: message,
            media: widget.media,
            showName: entry.showName,
            quote: quote,
            highlighted: message.item.id == _highlightId,
            onActions:
                widget.onActions == null ? null : () => widget.onActions!(message),
          )
        : _PendingBubble(
            pending: entry.pending!,
            quote: quote,
            onRetry: widget.onRetry,
            onDiscard: widget.onDiscard,
            onCopy: widget.onCopy,
          );
    return _Row(
      key: entry.key,
      id: message?.item.id,
      rows: _rows,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: day == null
            ? bubble
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [_DayLine(day), bubble],
              ),
      ),
    );
  }

  Widget _quote(AppLocalizations l, int id) {
    final target = _byId[id];
    if (target != null) {
      return ChatQuote(
        name: chatAuthorName(l, target),
        text: chatPreviewText(l, target.content),
        onTap: () => _jumpTo(id),
      );
    }
    final oldest = widget.messages.firstOrNull?.item.id;
    final older = widget.hasMore && oldest != null && id < oldest;
    return ChatQuote(
      text: older ? l.chatQuoteOlder : l.chatQuoteGone,
      onTap: older ? () => _jumpTo(id) : null,
    );
  }
}

/// Meldet sich an, solange die Zeile gebaut ist.
class _Row extends StatefulWidget {
  const _Row({super.key, required this.id, required this.rows, required this.child});

  final int? id;
  final Map<int, BuildContext> rows;
  final Widget child;

  @override
  State<_Row> createState() => _RowState();
}

class _RowState extends State<_Row> {
  @override
  void initState() {
    super.initState();
    if (widget.id case final id?) widget.rows[id] = context;
  }

  @override
  void dispose() {
    // Beim Wechsel über den Anker ist die neue Zeile schon angemeldet.
    if (identical(widget.rows[widget.id], context)) widget.rows.remove(widget.id);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _DayLine extends StatelessWidget {
  const _DayLine(this.day);

  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final today = DateTime.now();
    final label = DateUtils.isSameDay(day, today)
        ? l.chatToday
        : DateUtils.isSameDay(day, DateTime(today.year, today.month, today.day - 1))
            ? l.chatYesterday
            : MaterialLocalizations.of(context).formatFullDate(day);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Center(
        child: Semantics(header: true, child: InfoStamp(label: label)),
      ),
    );
  }
}

/// Wortlaut der Nachricht, auf die sich eine andere bezieht.
class ChatQuote extends StatelessWidget {
  const ChatQuote({super.key, this.name, required this.text, this.onTap});

  final String? name;
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = WachbuchColors.of(context);
    final theme = Theme.of(context).textTheme;
    return Semantics(
      button: onTap != null,
      child: Material(
        color: c.surface,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: BoxConstraints(
              minHeight: onTap == null ? 0 : WachbuchTokens.touchTarget,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              border: BorderDirectional(start: BorderSide(color: c.brand, width: 3)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (name != null)
                  Text(
                    name!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.labelMedium,
                  ),
                Text(
                  text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Deckende Fläche einer Nachricht. Alles Lesbare steht darin, weil dahinter
/// ein Bild liegen kann.
class _Bubble extends StatelessWidget {
  const _Bubble({required this.own, required this.children, this.highlighted = false});

  final bool own;
  final bool highlighted;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = WachbuchColors.of(context);
    return Align(
      alignment:
          own ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: Container(
        margin: EdgeInsetsDirectional.only(start: own ? 24 : 0, end: own ? 0 : 24),
        constraints: const BoxConstraints(maxWidth: 480),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: own ? c.accentSoft : c.surface,
          border: Border.all(color: c.line),
          borderRadius: BorderRadius.circular(WachbuchTokens.radiusLg),
        ),
        foregroundDecoration: highlighted
            ? BoxDecoration(border: Border.all(color: c.focus, width: 3))
            : null,
        child: Column(
          crossAxisAlignment:
              own ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: children,
        ),
      ),
    );
  }
}

/// Uhrzeit und, bei eigenen Nachrichten, der Stand als Symbol.
class _Stamp extends StatelessWidget {
  const _Stamp({required this.time, this.icon, this.status});

  final DateTime? time;
  final IconData? icon;
  final String? status;

  @override
  Widget build(BuildContext context) {
    final c = WachbuchColors.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (time != null)
          Flexible(
            child: Text(
              formatTimeShort(context, time!),
              style:
                  Theme.of(context).textTheme.labelSmall?.copyWith(color: c.muted),
            ),
          ),
        if (icon != null) ...[
          const SizedBox(width: 4),
          Icon(icon, size: 16, color: c.muted, semanticLabel: status),
        ],
      ],
    );
  }
}

/// Text und Uhrzeit: nebeneinander, wenn beides in eine Zeile passt.
Widget _textWithStamp(BuildContext context, String text, _Stamp stamp) => Wrap(
      alignment: WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.end,
      spacing: 8,
      children: [
        if (text.isNotEmpty)
          Text(
            text,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.35),
          ),
        stamp,
      ],
    );

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.media,
    required this.showName,
    required this.quote,
    required this.highlighted,
    required this.onActions,
  });

  final ChatDisplayMessage message;
  final ChatMediaService media;
  final bool showName;
  final Widget? quote;
  final bool highlighted;
  final VoidCallback? onActions;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = WachbuchColors.of(context);
    final labels = Theme.of(context).textTheme;
    final item = message.item;
    final content = message.content;
    final mediaItem = content?.media;
    final stamp = _Stamp(
      time: item.createdAt,
      icon: item.isOwn ? Icons.check : null,
      status: l.chatPendingSent,
    );
    void open() {
      Feedback.forLongPress(context);
      onActions!();
    }

    return Semantics(
      container: true,
      label: showName && !item.isOwn ? null : chatAuthorName(l, message),
      child: GestureDetector(
        onLongPress: onActions == null ? null : open,
        onSecondaryTap: onActions,
        child: _Bubble(
          own: item.isOwn,
          highlighted: highlighted,
          children: [
            if (showName && !item.isOwn)
              Text(item.authorName, style: labels.labelMedium),
            if (!item.isEncrypted)
              Text(
                l.chatReadableByServer,
                style: labels.labelSmall?.copyWith(color: c.danger),
              ),
            ?quote,
            if (mediaItem != null)
              ChatMediaView(item: mediaItem, service: media)
            else if (content != null && content.invalidMedia)
              ChatMediaNotice(message: l.chatMediaInvalid),
            if (content != null)
              _textWithStamp(context, content.text, stamp)
            else ...[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.lock_outline, size: 16, color: c.muted),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      l.chatUnreadable,
                      style: TextStyle(color: c.muted, fontStyle: FontStyle.italic),
                    ),
                  ),
                ],
              ),
              stamp,
            ],
          ],
        ),
      ),
    );
  }
}

/// Eigene Nachricht, die noch wartet oder nicht gesendet wurde.
class _PendingBubble extends StatelessWidget {
  const _PendingBubble({
    required this.pending,
    required this.quote,
    required this.onRetry,
    required this.onDiscard,
    required this.onCopy,
  });

  final PendingDisplay pending;
  final Widget? quote;
  final void Function(PendingChatMessage message)? onRetry;
  final void Function(PendingChatMessage message)? onDiscard;
  final void Function(String text)? onCopy;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = WachbuchColors.of(context);
    final message = pending.message;
    final content = pending.content;
    final media = content?.media;
    final held = message.state == PendingState.needsCheck ||
        message.state == PendingState.failed;
    final sent = message.state == PendingState.sent;
    final waiting = message.delayed && !held && !sent;
    final status = switch (message.state) {
      PendingState.waiting => l.chatPendingWaiting,
      PendingState.sending => l.chatPendingSending,
      PendingState.sent => l.chatPendingSent,
      PendingState.needsCheck => l.chatPendingCheck,
      PendingState.failed => message.error ?? l.chatPendingFailed,
    };
    return Semantics(
      container: true,
      label: l.chatMe,
      child: _Bubble(
        own: true,
        children: [
          ?quote,
          if (media != null)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  media.kind == ChatMediaKind.video
                      ? Icons.videocam_outlined
                      : Icons.image_outlined,
                  color: c.muted,
                ),
                const SizedBox(width: 6),
                Flexible(child: Text(chatPreviewText(l, ChatContent('', media: media)))),
              ],
            ),
          _textWithStamp(
            context,
            content == null ? l.chatUnreadable : content.text,
            _Stamp(
              time: message.createdAt,
              icon: held
                  ? Icons.error_outline
                  : sent
                      ? Icons.check
                      : Icons.schedule,
              // Sonst steht der Stand als Text darunter.
              status: held || waiting ? null : status,
            ),
          ),
          if (held || waiting) ...[
            Semantics(
              liveRegion: held,
              child: Text(
                held ? status : l.chatPendingWaiting,
                textAlign: TextAlign.end,
                style: Theme.of(context)
                    .textTheme
                    .labelMedium
                    ?.copyWith(color: held ? c.danger : c.muted),
              ),
            ),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: WachbuchTokens.targetGap,
              runSpacing: WachbuchTokens.targetGap,
              children: [
                TextButton(
                  onPressed: onDiscard == null || message.state == PendingState.sending
                      ? null
                      : () => onDiscard!(message),
                  child: Text(l.chatPendingDiscard),
                ),
                if (held && content != null && content.text.isNotEmpty)
                  TextButton(
                    onPressed: onCopy == null ? null : () => onCopy!(content.text),
                    child: Text(l.chatCopy),
                  ),
                if (held)
                  FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, WachbuchTokens.mainTarget),
                    ),
                    onPressed: onRetry == null ? null : () => onRetry!(message),
                    child: Text(
                      message.replyRefused
                          ? l.chatPendingRetryPlain
                          : l.chatPendingRetry,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
