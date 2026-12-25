import 'package:flutter/material.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/l10n/generated/app_localizations.dart';
import 'package:wachbuch_mobile/models/chat.dart';
import 'package:wachbuch_mobile/state/chat_room.dart';
import 'package:wachbuch_mobile/state/crypto_session.dart';
import 'package:wachbuch_mobile/ui/chat_privacy_info.dart';
import 'package:wachbuch_mobile/ui/error_banner.dart';
import 'package:wachbuch_mobile/ui/layout.dart';
import 'package:wachbuch_mobile/screens/chat_thread_page.dart';
import 'package:wachbuch_mobile/screens/key_verification_sheet.dart';
import 'package:wachbuch_mobile/services/chat_media_device.dart';
import '../ui/pills.dart';

/// List of group chats plus a create action.
class GroupsScreen extends StatefulWidget {
  GroupsScreen({
    super.key,
    required this.api,
    this.openGroupId,
    CryptoSession? session,
  }) : session = session ?? CryptoSession.instance;

  final WachbuchApi api;

  /// Diese Gruppe nach dem Laden öffnen (angetippte Push-Meldung).
  final int? openGroupId;
  final CryptoSession session;

  @override
  State<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends State<GroupsScreen> {
  List<ChatGroupSummary> _groups = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _reload().then((_) => _openRequested());
  }

  void _openRequested() {
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
    for (final group in _groups) {
      if (group.id == widget.openGroupId) {
        _openGroup(group);
        return;
      }
    }
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final groups = await widget.api.chatGroups();
      if (!mounted) return;
      setState(() {
        _groups = groups;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  Future<void> _openCreate() async {
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => GroupCreateSheet(api: widget.api),
    );
    if (created == true) await _reload();
  }

  void _openGroup(ChatGroupSummary group) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => GroupThreadScreen(
        api: widget.api,
        groupId: group.id,
        title: group.name,
        session: widget.session,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final width = MediaQuery.sizeOf(context).width;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.groupsTitle),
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
        onPressed: _openCreate,
        icon: const Icon(Icons.group_add_outlined),
        label: FabLabel(l.groupsCreate),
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
    if (_loading && _groups.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        // Unten Platz für den Knopf „Gruppe erstellen“.
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
        children: [
          if (_error != null) ...[
            ErrorBanner(message: _error!),
            const SizedBox(height: 12),
          ],
          if (_groups.isEmpty && _error == null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 64),
              child: Center(child: Text(l.groupsEmpty)),
            )
          else
            for (final group in _groups)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.groups_outlined),
                  title: Text(group.name),
                  subtitle: Text('${group.memberCount} ${l.groupMembers}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _openGroup(group),
                ),
              ),
          const ChatPrivacyInfo(),
        ],
      ),
    );
  }
}

/// Legt eine Gruppe an; liefert `true`, wenn sie besteht.
class GroupCreateSheet extends StatefulWidget {
  const GroupCreateSheet({super.key, required this.api});
  final WachbuchApi api;

  @override
  State<GroupCreateSheet> createState() => _GroupCreateSheetState();
}

class _GroupCreateSheetState extends State<GroupCreateSheet> {
  final _nameController = TextEditingController();
  final Set<int> _selected = {};
  List<ChatMemberKey> _colleagues = const [];
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadColleagues();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _loadColleagues() async {
    try {
      final keys = await widget.api.chatMemberKeys();
      if (!mounted) return;
      setState(() {
        _colleagues = keys.where((k) => k.hasKeys).toList(growable: false);
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.api.createChatGroup(name: name, memberIds: _selected.toList());
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final insets = MediaQuery.viewInsetsOf(context);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + insets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.groupsCreate, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          if (_error != null) ...[
            ErrorBanner(message: _error!),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: _nameController,
            maxLength: 120,
            decoration: InputDecoration(labelText: l.groupName),
          ),
          const SizedBox(height: 8),
          Text(l.groupSelectMembers, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 4),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_colleagues.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(l.groupNoColleagues),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 240),
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final colleague in _colleagues)
                    CheckboxListTile(
                      value: _selected.contains(colleague.userId),
                      title: Text(colleague.label),
                      onChanged: _saving
                          ? null
                          : (checked) => setState(() {
                                if (checked == true) {
                                  _selected.add(colleague.userId);
                                } else {
                                  _selected.remove(colleague.userId);
                                }
                              }),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _saving ? null : _submit,
            child: _saving
                ? const SizedBox(
                    height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : Text(l.groupCreateAction),
          ),
        ],
      ),
    );
  }
}

/// A single group's message thread with E2EE unlock, display and compose.
class GroupThreadScreen extends StatelessWidget {
  GroupThreadScreen({
    super.key,
    required this.api,
    required this.groupId,
    required this.title,
    this.mediaDevice,
    CryptoSession? session,
  }) : session = session ?? CryptoSession.instance;

  final WachbuchApi api;
  final int groupId;
  final String title;
  final CryptoSession session;

  /// Nur für Tests: Ersatz für Kamera, Mediathek und Video-Kodierer.
  final ChatMediaDevice? mediaDevice;

  @override
  Widget build(BuildContext context) => ChatThreadPage(
        api: api,
        session: session,
        room: ChatRoom.group(groupId),
        title: title,
        mediaDevice: mediaDevice,
      );
}
