import 'package:flutter/material.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/l10n/generated/app_localizations.dart';
import 'package:wachbuch_mobile/screens/chat_thread_page.dart';
import 'package:wachbuch_mobile/services/chat_media_device.dart';
import 'package:wachbuch_mobile/state/chat_room.dart';
import 'package:wachbuch_mobile/state/crypto_session.dart';

/// Station chat (Wachenchat) with end-to-end encryption handled locally.
class ChatScreen extends StatelessWidget {
  ChatScreen({super.key, required this.api, this.mediaDevice, CryptoSession? session})
      : session = session ?? CryptoSession.instance;

  final WachbuchApi api;
  final CryptoSession session;

  /// Nur für Tests: Ersatz für Kamera, Mediathek und Video-Kodierer.
  final ChatMediaDevice? mediaDevice;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return ChatThreadPage(
      api: api,
      session: session,
      room: const ChatRoom.station(),
      title: l.chatTitle,
      subtitle: l.chatSubtitle,
      mediaDevice: mediaDevice,
    );
  }
}
