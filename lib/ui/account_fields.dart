import 'package:flutter/material.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/l10n/generated/app_localizations.dart';
import 'package:wachbuch_mobile/theme/design_tokens.dart';

/// Feldmeldungen des Servers (`fields`), je Feld zu einem Text verbunden.
Map<String, String> accountFieldErrors(ApiException error) => {
      for (final MapEntry(:key, :value) in error.fields.entries)
        key: value is List ? value.join(' ') : '$value',
    };

/// Meldung für einen Fehler, der zu keinem sichtbaren Feld gehört.
String accountErrorText(AppLocalizations l, ApiException error) {
  if (error.statusCode == 0) return l.accountNoConnection;
  return [error.message, ...accountFieldErrors(error).values].join(' ');
}

/// Passwortfeld mit Anzeigen/Verbergen; schlägt nichts vor und lernt nichts.
class AccountPasswordField extends StatefulWidget {
  const AccountPasswordField({
    super.key,
    required this.controller,
    required this.label,
    this.helper,
    this.error,
    this.enabled = true,
    this.autofillHints = const [AutofillHints.password],
    this.textInputAction = TextInputAction.done,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final String? helper;
  final String? error;
  final bool enabled;
  final Iterable<String> autofillHints;
  final TextInputAction textInputAction;
  final VoidCallback? onSubmitted;

  @override
  State<AccountPasswordField> createState() => _AccountPasswordFieldState();
}

class _AccountPasswordFieldState extends State<AccountPasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final onSubmitted = widget.onSubmitted;
    return TextField(
      controller: widget.controller,
      enabled: widget.enabled,
      obscureText: _obscure,
      autocorrect: false,
      enableSuggestions: false,
      enableIMEPersonalizedLearning: false,
      autofillHints: widget.autofillHints,
      textInputAction: widget.textInputAction,
      onSubmitted: onSubmitted == null ? null : (_) => onSubmitted(),
      decoration: InputDecoration(
        labelText: widget.label,
        helperText: widget.helper,
        helperMaxLines: 6,
        errorText: widget.error,
        errorMaxLines: 8,
        suffixIcon: Padding(
          padding: const EdgeInsets.only(right: WachbuchTokens.space1),
          child: IconButton(
            tooltip: _obscure ? l.loginShow : l.loginHide,
            onPressed: () => setState(() => _obscure = !_obscure),
            icon: Icon(
              _obscure
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
            ),
          ),
        ),
      ),
    );
  }
}

/// Hinweis, warum etwas gerade nicht geht (kein Fehler der Eingabe).
class AccountNotice extends StatelessWidget {
  const AccountNotice({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = WachbuchColors.of(context);
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(WachbuchTokens.space4),
        decoration: BoxDecoration(
          color: c.surfaceSoft,
          border: Border.all(color: c.line),
          borderRadius: BorderRadius.circular(WachbuchTokens.radiusMd),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline, color: c.brand),
            const SizedBox(width: WachbuchTokens.space3),
            Expanded(child: Text(text)),
          ],
        ),
      ),
    );
  }
}

/// Knopftext, der beim Warten zum Fortschrittskreis wird.
class AccountButtonLabel extends StatelessWidget {
  const AccountButtonLabel({super.key, required this.text, required this.busy});

  final String text;
  final bool busy;

  @override
  Widget build(BuildContext context) => busy
      ? SizedBox.square(
          dimension: 22,
          child: CircularProgressIndicator(strokeWidth: 2, semanticsLabel: text),
        )
      : Text(text, textAlign: TextAlign.center);
}
