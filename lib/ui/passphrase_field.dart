import 'package:flutter/material.dart';
import 'package:wachbuch_mobile/crypto/passphrase.dart';
import 'package:wachbuch_mobile/l10n/generated/app_localizations.dart';
import '../theme/design_tokens.dart';

/// Text zum Problem einer neuen Passphrase; `null`, wenn sie taugt.
String? passphraseProblemText(
  AppLocalizations l,
  String passphrase,
  List<String> names,
) =>
    switch (passphraseProblem(passphrase, names)) {
      null => null,
      PassphraseProblem.tooShort => l.passphraseTooShort,
      PassphraseProblem.containsName => l.passphraseHasName,
      PassphraseProblem.common => l.passphraseCommon,
    };

/// Eingabe einer Passphrase, auf Wunsch sichtbar. Mit [suggest] schlägt ein
/// Knopf zufällige Wörter vor und zeigt sie gleich zum Aufschreiben an.
class PassphraseField extends StatefulWidget {
  const PassphraseField({
    super.key,
    required this.controller,
    required this.label,
    this.suggest = false,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final bool suggest;
  final VoidCallback? onSubmitted;

  @override
  State<PassphraseField> createState() => _PassphraseFieldState();
}

class _PassphraseFieldState extends State<PassphraseField> {
  bool _visible = false;

  void _suggest() {
    widget.controller.text = suggestPassphrase();
    setState(() => _visible = true);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: widget.controller,
          obscureText: !_visible,
          minLines: 1,
          maxLines: _visible ? 3 : 1,
          autocorrect: false,
          enableSuggestions: false,
          keyboardType: TextInputType.visiblePassword,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            labelText: widget.label,
            suffixIcon: Padding(
              padding: const EdgeInsets.only(right: WachbuchTokens.space1),
              child: IconButton(
                onPressed: () => setState(() => _visible = !_visible),
                tooltip: _visible ? l.passphraseHide : l.passphraseShow,
                icon: Icon(
                  _visible
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
              ),
            ),
          ),
          onSubmitted:
              widget.onSubmitted == null ? null : (_) => widget.onSubmitted!(),
        ),
        if (widget.suggest) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _suggest,
            icon: const Icon(Icons.casino_outlined),
            label: Text(l.passphraseSuggest),
          ),
          const SizedBox(height: 8),
          Text(l.passphraseRules, style: Theme.of(context).textTheme.bodySmall),
        ],
      ],
    );
  }
}
