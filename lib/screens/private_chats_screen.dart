import 'package:flutter/material.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/crypto/e2ee.dart';
import 'package:wachbuch_mobile/l10n/generated/app_localizations.dart';
import 'package:wachbuch_mobile/models/chat.dart';
import 'package:wachbuch_mobile/screens/chat_thread_page.dart';
import 'package:wachbuch_mobile/services/chat_media_device.dart';
import 'package:wachbuch_mobile/state/chat_room.dart';
import 'package:wachbuch_mobile/state/crypto_session.dart';
import 'package:wachbuch_mobile/ui/chat_privacy_info.dart';
import 'package:wachbuch_mobile/ui/date_time_text.dart';
import 'package:wachbuch_mobile/ui/empty_state.dart';
import 'package:wachbuch_mobile/ui/error_banner.dart';
import 'package:wachbuch_mobile/ui/layout.dart';

/// Übersicht der eigenen Einzelchats.
class PrivateChatsScreen extends StatefulWidget {
  PrivateChatsScreen({
    super.key,
    required this.api,
    this.openConversationId,
    CryptoSession? session,
  }) : session = session ?? CryptoSession.instance;

  final WachbuchApi api;

  /// Diesen Chat nach dem Laden öffnen (angetippte Push-Meldung).
  final int? openConversationId;
  final CryptoSession session;

  @override
  State<PrivateChatsScreen> createState() => _PrivateChatsScreenState();
}

class _PrivateChatsScreenState extends State<PrivateChatsScreen> {
  PrivateHome? _home;
  String? _error;
  bool _starting = false;

  @override
  void initState() {
    super.initState();
    _reload().then((_) => _openRequested());
  }

  void _openRequested() {
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
    for (final chat in _home?.conversations ?? const <ChatConversation>[]) {
      if (chat.id == widget.openConversationId) {
        _open(chat.id, chat.otherId, chat.otherName);
        return;
      }
    }
  }

  Future<void> _reload() async {
    try {
      final home = await widget.api.privateConversations();
      if (!mounted) return;
      setState(() {
        _home = home;
        _error = null;
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  Future<void> _startChat() async {
    final colleague = await showModalBottomSheet<ChatMemberKey>(
      context: context,
      builder: (_) => ChatColleagueSheet(colleagues: _home!.colleagues),
    );
    if (colleague == null || !mounted) return;
    setState(() {
      _starting = true;
      _error = null;
    });
    try {
      final id = await widget.api.startPrivateConversation(colleague.userId);
      if (!mounted) return;
      setState(() => _starting = false);
      await _open(id, colleague.userId, colleague.label);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _starting = false;
        _error = error.message;
      });
    }
  }

  Future<void> _open(int id, int otherId, String name) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => PrivateThreadScreen(
        api: widget.api,
        conversationId: id,
        otherId: otherId,
        title: name,
        session: widget.session,
      ),
    ));
    if (mounted) await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final width = MediaQuery.sizeOf(context).width;
    return Scaffold(
      appBar: AppBar(title: Text(l.privateChatsTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _home == null || _starting ? null : _startChat,
        icon: const Icon(Icons.add_comment_outlined),
        label: Text(l.privateChatNew),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: AppLayout.contentMaxWidth(width)),
          child: _body(context, l),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, AppLocalizations l) {
    final home = _home;
    if (home == null && _error == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        // Unten Platz für den Knopf „Neuer Chat“.
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
        children: [
          if (_error != null) ...[
            ErrorBanner(message: _error!),
            const SizedBox(height: 12),
          ],
          if (home != null && home.conversations.isEmpty)
            EmptyState(
              icon: Icons.chat_bubble_outline,
              title: l.privateChatsEmpty,
              message: l.privateChatsEmptyHint,
            ),
          for (final chat in home?.conversations ?? const <ChatConversation>[])
            Card(
              child: ListTile(
                leading: const Icon(Icons.person_outline),
                title: Text(chat.otherName),
                subtitle: chat.updatedAt == null
                    ? null
                    : Text(l.privateChatLastActivity(
                        formatDateTimeShort(context, chat.updatedAt!),
                      )),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _open(chat.id, chat.otherId, chat.otherName),
              ),
            ),
          const ChatPrivacyInfo(),
        ],
      ),
    );
  }
}

/// Auswahl der Person für einen neuen Einzelchat. Ohne gültigen Schlüssel
/// lässt sich niemand anschreiben; der Grund steht dabei.
class ChatColleagueSheet extends StatelessWidget {
  const ChatColleagueSheet({
    super.key,
    required this.colleagues,
    this.onCreateGroup,
  });

  final List<ChatMemberKey> colleagues;

  /// Bietet oben zusätzlich eine neue Gruppe an.
  final VoidCallback? onCreateGroup;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    // Alles in einer Liste: Bei großer Schrift passt sonst schon der Titel nicht.
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              l.privateChatPick,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          if (onCreateGroup != null)
            ListTile(
              leading: const Icon(Icons.group_add_outlined),
              title: Text(l.groupsCreate),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.of(context).pop();
                onCreateGroup!();
              },
            ),
          if (colleagues.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              child: Text(l.privateChatNoColleagues),
            ),
          for (final colleague in colleagues) _tile(context, l, colleague),
        ],
      ),
    );
  }

  Widget _tile(BuildContext context, AppLocalizations l, ChatMemberKey colleague) {
    final reason = !colleague.hasKeys
        ? l.privateChatPickNoKey
        : validatedKeyFingerprint(colleague.publicJwk) == null
            ? l.privateChatPickInvalidKey
            : null;
    return ListTile(
      enabled: reason == null,
      leading: const Icon(Icons.person_outline),
      title: Text(colleague.label),
      subtitle: reason == null ? null : Text(reason),
      onTap: () => Navigator.of(context).pop(colleague),
    );
  }
}

/// Ein Einzelchat: entsperren, lesen, schreiben.
class PrivateThreadScreen extends StatelessWidget {
  PrivateThreadScreen({
    super.key,
    required this.api,
    required this.conversationId,
    required this.otherId,
    required this.title,
    this.blocked = false,
    this.mediaDevice,
    CryptoSession? session,
  }) : session = session ?? CryptoSession.instance;

  final WachbuchApi api;
  final int conversationId;

  /// Die Person, die in der Übersicht gewählt wurde. Nur an sie (und an einen
  /// selbst) wird verschlüsselt.
  final int otherId;
  final String title;

  /// Man hat die andere Person selbst blockiert.
  final bool blocked;
  final CryptoSession session;

  /// Nur für Tests: Ersatz für Kamera, Mediathek und Video-Kodierer.
  final ChatMediaDevice? mediaDevice;

  @override
  Widget build(BuildContext context) => ChatThreadPage(
        api: api,
        session: session,
        room: ChatRoom.private(conversationId, otherId: otherId),
        title: title,
        blocked: blocked,
        mediaDevice: mediaDevice,
      );
}
