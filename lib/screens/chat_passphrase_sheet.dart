import 'package:flutter/material.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/crypto/e2ee.dart';
import 'package:wachbuch_mobile/crypto/recipient_check.dart';
import 'package:wachbuch_mobile/l10n/generated/app_localizations.dart';
import 'package:wachbuch_mobile/state/crypto_session.dart';
import 'package:wachbuch_mobile/ui/error_banner.dart';
import 'package:wachbuch_mobile/ui/passphrase_field.dart';

/// Passphrase ändern: Derselbe Schlüssel wird auf dem Gerät neu umschlossen,
/// alte Nachrichten bleiben lesbar.
class ChatPassphraseSheet extends StatefulWidget {
  const ChatPassphraseSheet({
    super.key,
    required this.api,
    required this.session,
  });

  final WachbuchApi api;
  final CryptoSession session;

  @override
  State<ChatPassphraseSheet> createState() => _ChatPassphraseSheetState();
}

class _ChatPassphraseSheetState extends State<ChatPassphraseSheet> {
  final _old = TextEditingController();
  final _next = TextEditingController();
  final _login = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _old.dispose();
    _next.dispose();
    _login.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final l = AppLocalizations.of(context)!;
    if (_old.text.isEmpty || _login.text.isEmpty) {
      setState(() => _error = l.passphraseChangeMissing);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    String? error;
    try {
      final names =
          await RecipientChecker(widget.api, session: widget.session).ownNames();
      error = passphraseProblemText(l, _next.text, names);
      if (error == null) {
        final bundle = await widget.api.chatIdentity();
        if (bundle['configured'] != true) {
          error = l.chatSetupTitle;
        } else {
          final wrapped = await E2ee.rewrapIdentityInBackground(
            bundle: bundle,
            oldPassphrase: _old.text,
            newPassphrase: _next.text,
          );
          await widget.api.registerChatIdentity(
            publicJwk: wrapped.publicJwk,
            wrappedPrivateJwk: wrapped.wrappedPrivateJwk,
            kdfSalt: wrapped.kdfSalt,
            kdfIterations: wrapped.kdfIterations,
            kdf: wrapped.kdf,
            rewrap: true,
            expectedSalt: bundle['kdf_salt'] as String,
            currentPassword: _login.text,
          );
          widget.session.weakPassphrase = false;
          if (!mounted) return;
          final messenger = ScaffoldMessenger.of(context);
          Navigator.of(context).pop();
          messenger.showSnackBar(SnackBar(content: Text(l.passphraseChanged)));
          return;
        }
      }
    } on E2eeUnsupportedKdfException {
      error = l.chatUpdateApp;
    } on E2eeException {
      error = l.chatWrongPassphrase;
    } on ApiException catch (failure) {
      error =
          failure.statusCode == 409 ? l.passphraseChangeConflict : failure.message;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.passphraseChange,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(l.passphraseChangeHint),
            const SizedBox(height: 16),
            if (_error != null) ...[
              ErrorBanner(message: _error!),
              const SizedBox(height: 12),
            ],
            PassphraseField(controller: _old, label: l.passphraseOld),
            const SizedBox(height: 16),
            PassphraseField(
              controller: _next,
              label: l.passphraseNew,
              suggest: true,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _login,
              obscureText: true,
              decoration: InputDecoration(
                labelText: l.passphraseLoginPassword,
                helperText: l.passphraseLoginPasswordHint,
                helperMaxLines: 3,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: Text(_busy ? l.passphraseChanging : l.passphraseChange),
            ),
          ],
        ),
      ),
    );
  }
}
