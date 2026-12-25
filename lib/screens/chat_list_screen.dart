import 'dart:async';

import 'package:flutter/material.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/l10n/generated/app_localizations.dart';
import 'package:wachbuch_mobile/models/chat.dart';
import 'package:wachbuch_mobile/screens/chat_screen.dart';
import 'package:wachbuch_mobile/screens/groups_screen.dart';
import 'package:wachbuch_mobile/screens/key_verification_sheet.dart';
import 'package:wachbuch_mobile/screens/private_chats_screen.dart';
import 'package:wachbuch_mobile/state/chat_display_message.dart';
import 'package:wachbuch_mobile/state/chat_history_store.dart';
import 'package:wachbuch_mobile/state/crypto_session.dart';
import 'package:wachbuch_mobile/theme/design_tokens.dart';
import 'package:wachbuch_mobile/ui/chat_message_list.dart';
import 'package:wachbuch_mobile/ui/chat_privacy_info.dart';
import 'package:wachbuch_mobile/ui/date_time_text.dart';
import 'package:wachbuch_mobile/ui/error_banner.dart';
import 'package:wachbuch_mobile/ui/foreground_polling.dart';
import 'package:wachbuch_mobile/ui/layout.dart';
import 'package:wachbuch_mobile/ui/pills.dart';

/// Wachenchat, Gruppen und Einzelchats in einer Liste (Server ab 0.30).
class ChatListScreen extends StatefulWidget {
  ChatListScreen({super.key, required this.api, this.openScope, CryptoSession? session})
      : session = session ?? CryptoSession.instance;

  final WachbuchApi api;

  /// Diese Unterhaltung gleich öffnen (angetippte Push-Meldung).
  final String? openScope;
  final CryptoSession session;

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen>
    with WidgetsBindingObserver, ForegroundPolling {
  /// Zuletzt geladene Liste dieser Anmeldung, nur im Arbeitsspeicher: Sie
  /// erscheint sofort und bleibt ohne Verbindung benutzbar.
  static (String, List<ChatOverviewItem>)? _last;

  List<ChatOverviewItem>? _items;

  /// Letzte Nachricht je Unterhaltung; entschlüsselt wird erst beim Anzeigen.
  Map<String, ChatDisplayMessage> _previews = const {};
  String? _error;
  bool _opening = false;

  /// Noch zu öffnen (angetippte Meldung), bis es klappt oder die Person selbst
  /// etwas wählt.
  late String? _wanted = widget.openScope;

  @override
  void initState() {
    super.initState();
    widget.session.addListener(_sessionChanged);
    final last = _last;
    if (last != null && last.$1 == chatStorageNamespace(widget.api)) {
      _items = last.$2;
      _decryptPreviews();
    }
    unawaited(_reload());
  }

  @override
  void dispose() {
    widget.session.removeListener(_sessionChanged);
    super.dispose();
  }

  void _sessionChanged() {
    if (mounted) setState(_decryptPreviews);
  }

  void _decryptPreviews() {
    final privateJwk = widget.session.privateJwk;
    _previews = privateJwk == null
        ? const {}
        : {
            for (final item in _items ?? const <ChatOverviewItem>[])
              if (item.lastMessage case final last?)
                item.scope: ChatDisplayMessage.decryptAll(
                  [last],
                  privateJwk,
                  [?_previews[item.scope]],
                ).single,
          };
  }

  @override
  String? get conversationPath => null;

  @override
  bool get canPoll => true;

  @override
  bool get canPollFast => false;

  @override
  Future<void> poll() async {
    final items = await widget.api.chatOverview();
    if (!mounted) return;
    final namespace = chatStorageNamespace(widget.api);
    if (namespace != null) _last = (namespace, items);
    setState(() {
      _items = items;
      _error = null;
      _decryptPreviews();
    });
    _openRequested(current: true);
  }

  @override
  void onPollDenied(ApiException error) => setState(() => _error = error.message);

  Future<void> _reload() async {
    try {
      await poll();
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
      _openRequested(current: false);
    }
  }

  /// [current]: Die Liste ist gerade geladen. Nur dann steht fest, dass es die
  /// gewünschte Unterhaltung nicht gibt.
  void _openRequested({required bool current}) {
    final scope = _wanted;
    if (scope == null || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
    for (final item in _items ?? const <ChatOverviewItem>[]) {
      if (item.scope == scope) {
        unawaited(_open(item));
        return;
      }
    }
    if (!current) return;
    _wanted = null;
    setState(() => _error = AppLocalizations.of(context)!.chatListGone);
  }

  Future<void> _open(ChatOverviewItem item) async {
    _wanted = null;
    final api = widget.api;
    final session = widget.session;
    final id = int.tryParse(item.scope.split(':').last) ?? 0;
    if (item.scope == 'station') {
      await _show(ChatScreen(api: api, session: session));
    } else if (item.scope.startsWith('group:')) {
      await _show(GroupThreadScreen(
        api: api,
        groupId: id,
        title: item.title,
        session: session,
      ));
    } else if (item.scope.startsWith('private:')) {
      final otherId = _otherIds[id] ?? await _loadOtherId(id);
      if (otherId == null || !mounted) return;
      await _show(PrivateThreadScreen(
        api: api,
        conversationId: id,
        otherId: otherId,
        title: item.title,
        blocked: item.blocked,
        session: session,
      ));
    }
  }

  /// Andere Person je Einzelchat; die Übersicht nennt nur den Namen.
  final _otherIds = <int, int>{};

  Future<int?> _loadOtherId(int conversationId) async {
    if (_opening) return null;
    setState(() => _opening = true);
    try {
      final home = await widget.api.privateConversations();
      for (final chat in home.conversations) {
        _otherIds[chat.id] = chat.otherId;
      }
      // Diese Liste endet nach 50 Unterhaltungen.
      return _otherIds[conversationId] ??=
          (await widget.api.privateThread(conversationId)).otherId;
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
      return null;
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  Future<void> _show(Widget screen) async {
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
    if (mounted) await _reload();
  }

  Future<void> _startChat() async {
    _wanted = null;
    setState(() {
      _opening = true;
      _error = null;
    });
    ChatMemberKey? colleague;
    int? id;
    try {
      final home = await widget.api.privateConversations();
      if (!mounted) return;
      colleague = await showModalBottomSheet<ChatMemberKey>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => ChatColleagueSheet(
          colleagues: home.colleagues,
          onCreateGroup: _createGroup,
        ),
      );
      if (colleague != null) {
        id = await widget.api.startPrivateConversation(colleague.userId);
        _otherIds[id] = colleague.userId;
        await poll();
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _opening = false);
    }
    if (id == null || !mounted) return;
    final scope = 'private:$id';
    // Die Übersicht kennt eine bestehende Sperre.
    await _open(
      _items?.where((item) => item.scope == scope).firstOrNull ??
          ChatOverviewItem(
            scope: scope,
            title: colleague!.label,
            unread: 0,
            blocked: false,
          ),
    );
  }

  Future<void> _createGroup() async {
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => GroupCreateSheet(api: widget.api),
    );
    if (created == true && mounted) await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final width = MediaQuery.sizeOf(context).width;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.chatListTitle),
        actions: [
          IconButton(
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              builder: (_) => KeyVerificationSheet(
                api: widget.api,
                session: widget.session,
              ),
            ),
            tooltip: l.keyVerifyTitle,
            icon: const Icon(Icons.verified_user_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _opening ? null : _startChat,
        icon: const Icon(Icons.add_comment_outlined),
        label: FabLabel(l.privateChatNew),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: AppLayout.contentMaxWidth(width)),
          child: _body(l),
        ),
      ),
    );
  }

  Widget _body(AppLocalizations l) {
    final items = _items;
    if (items == null && _error == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        // Unten Platz für den Knopf „Neuer Chat“.
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
        itemCount: (items?.length ?? 0) + 2,
        itemBuilder: (context, index) {
          if (index == 0) {
            return _error == null
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: ErrorBanner(message: _error!),
                  );
          }
          if (index > (items?.length ?? 0)) return const ChatPrivacyInfo();
          final item = items![index - 1];
          return _ChatTile(
            key: ValueKey(item.scope),
            item: item,
            preview: _previewText(l, item),
            onTap: _opening ? null : () => _open(item),
          );
        },
      ),
    );
  }

  String _previewText(AppLocalizations l, ChatOverviewItem item) {
    if (item.lastMessage == null) return l.chatEmpty;
    final message = _previews[item.scope];
    if (message == null) return l.chatListLocked;
    final text = chatPreviewText(l, message.content).replaceAll(RegExp(r'\s+'), ' ');
    // Im Einzelchat steht der Name schon darüber.
    return item.scope.startsWith('private:') && !message.item.isOwn
        ? text
        : '${chatAuthorName(l, message)}: $text';
  }
}

class _ChatTile extends StatelessWidget {
  const _ChatTile({
    super.key,
    required this.item,
    required this.preview,
    required this.onTap,
  });

  final ChatOverviewItem item;
  final String preview;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final station = item.scope == 'station';
    final time = item.lastMessage?.createdAt;
    final unread = item.unread;
    return Card(
      child: ListTile(
        leading: Icon(
          station
              ? Icons.forum_outlined
              : item.scope.startsWith('group:')
                  ? Icons.groups_outlined
                  : Icons.person_outline,
        ),
        title: Text(
          station ? l.chatTitle : item.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: unread > 0 ? const TextStyle(fontWeight: FontWeight.w700) : null,
        ),
        subtitle: Text(
          [
            if (item.blocked) l.chatListBlocked,
            if (time != null)
              DateUtils.isSameDay(time, DateTime.now())
                  ? formatTimeShort(context, time)
                  : formatDateShort(context, time),
            preview,
          ].join(' · '),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (unread > 0) _UnreadCount(unread),
            const Icon(Icons.chevron_right),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}

/// Zahl der ungelesenen Nachrichten: eine Angabe, deshalb eckig.
class _UnreadCount extends StatelessWidget {
  const _UnreadCount(this.count);

  final int count;

  @override
  Widget build(BuildContext context) {
    final c = WachbuchColors.of(context);
    return Container(
      constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      color: c.brand,
      child: Text(
        // Der Server zählt nur bis 99.
        count >= 99 ? '99+' : '$count',
        semanticsLabel: AppLocalizations.of(context)!.chatListUnread(count),
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(color: c.onPrimary),
      ),
    );
  }
}
