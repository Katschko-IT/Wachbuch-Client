/// Mitgelieferte Hintergrundbilder für den Verlauf (ADR-0005, Punkt 8). Die
/// Auswahl bleibt auf dem Gerät, „Ohne“ ist der Standard.
library;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wachbuch_mobile/l10n/generated/app_localizations.dart';

/// Neues Bild: `<name>-hell.webp` und `<name>-dunkel.webp` nach `assets/chat/`
/// legen, hier eine Zeile und den Namen in den Übersetzungen ergänzen.
final chatBackgrounds = <ChatBackground>[
  ChatBackground('nebel', (l) => l.chatBackgroundNebel),
  ChatBackground('papier', (l) => l.chatBackgroundPapier),
  ChatBackground('hoehenlinien', (l) => l.chatBackgroundHoehenlinien),
  ChatBackground('wasser', (l) => l.chatBackgroundWasser),
  ChatBackground('blaetter', (l) => l.chatBackgroundBlaetter),
  ChatBackground('duenen', (l) => l.chatBackgroundDuenen),
];

class ChatBackground {
  const ChatBackground(this.name, this.label);

  final String name;
  final String Function(AppLocalizations l) label;

  String asset(Brightness brightness) =>
      'assets/chat/$name-${brightness == Brightness.dark ? 'dunkel' : 'hell'}.webp';
}

abstract final class ChatBackgroundChoice {
  static const _key = 'staffeta_chat_background';

  /// Nur für Tests änderbar.
  static List<ChatBackground> available = chatBackgrounds;

  /// `null` heißt „Ohne“.
  static final selected = ValueNotifier<ChatBackground?>(null);

  static Future<void> load() async {
    final name = (await SharedPreferences.getInstance()).getString(_key);
    // Ein entferntes Bild zählt wie „Ohne“.
    selected.value =
        available.where((background) => background.name == name).firstOrNull;
  }

  static Future<void> choose(ChatBackground? background) async {
    selected.value = background;
    final preferences = await SharedPreferences.getInstance();
    if (background == null) {
      await preferences.remove(_key);
    } else {
      await preferences.setString(_key, background.name);
    }
  }
}

/// Legt das gewählte Bild hinter [child]. Schrift darin braucht eine deckende
/// Fläche.
class ChatBackgroundView extends StatelessWidget {
  const ChatBackgroundView({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: ChatBackgroundChoice.selected,
        child: child,
        builder: (context, background, child) => Stack(
          fit: StackFit.expand,
          children: [
            if (background != null)
              RepaintBoundary(child: ChatBackgroundImage(background)),
            child!,
          ],
        ),
      );
}

class ChatBackgroundImage extends StatelessWidget {
  const ChatBackgroundImage(this.background, {super.key});

  final ChatBackground background;

  @override
  Widget build(BuildContext context) => Image.asset(
        background.asset(Theme.of(context).brightness),
        fit: BoxFit.cover,
        excludeFromSemantics: true,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      );
}
