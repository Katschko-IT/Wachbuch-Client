import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wachbuch_mobile/api/client.dart';
import 'package:wachbuch_mobile/l10n/generated/app_localizations.dart';
import 'package:wachbuch_mobile/services/connectivity_service.dart';
import 'package:wachbuch_mobile/state/account_state.dart';
import 'package:wachbuch_mobile/theme/design_tokens.dart';
import 'package:wachbuch_mobile/ui/account_fields.dart';
import 'package:wachbuch_mobile/ui/error_banner.dart';

/// Eigenes Passwort ändern. Die Felder leben nur, solange die Seite offen ist.
class AccountPasswordScreen extends StatefulWidget {
  const AccountPasswordScreen({
    super.key,
    required this.state,
    required this.onLogout,
    this.connectivity,
  });

  final AccountState state;
  final Future<void> Function() onLogout;
  final ConnectivityService? connectivity;

  @override
  State<AccountPasswordScreen> createState() => _AccountPasswordScreenState();
}

class _AccountPasswordScreenState extends State<AccountPasswordScreen> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _repeat = TextEditingController();
  bool _busy = false;
  String? _error;
  Map<String, String> _fieldErrors = const {};

  void _clear() {
    for (final controller in [_current, _next, _repeat]) {
      controller.clear();
    }
  }

  @override
  void dispose() {
    _clear();
    _current.dispose();
    _next.dispose();
    _repeat.dispose();
    super.dispose();
  }

  Map<String, String> _check(AppLocalizations l) => {
        if (_current.text.isEmpty)
          'current_password': l.accountPasswordCurrentRequired,
        if (_next.text.isEmpty)
          'new_password': l.accountPasswordNewRequired
        else if (_next.text != _repeat.text)
          'repeat': l.accountPasswordMismatch,
      };

  Future<void> _submit() async {
    if (_busy) return;
    final l = AppLocalizations.of(context)!;
    final problems = _check(l);
    setState(() {
      _error = null;
      _fieldErrors = problems;
      _busy = problems.isEmpty;
    });
    if (problems.isNotEmpty) return;
    FocusScope.of(context).unfocus();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      final kept = await widget.state.changePassword(
        current: _current.text,
        next: _next.text,
        language: Localizations.localeOf(context).languageCode,
      );
      // Auch wenn die Seite schon zu ist: Das Ergebnis muss ankommen.
      if (kept) {
        messenger.showSnackBar(
          SnackBar(content: Text(l.accountPasswordChanged)),
        );
      }
      if (!mounted) {
        if (!kept) await widget.onLogout();
        return;
      }
      TextInput.finishAutofillContext();
      _clear();
      if (kept) {
        navigator.pop();
      } else {
        setState(() => _busy = false);
        await _signInAgain(l);
      }
    } on ApiException catch (error) {
      // Ohne lesbare Antwort des Servers (Funkloch, Fehlerseite eines Proxys)
      // kann das neue Passwort schon gelten.
      final unclear = error.statusCode < 400 || error.statusCode >= 500;
      if (!mounted) {
        // Die Seite ist schon zu: Ein Fehlschlag darf nicht still bleiben. Eine
        // ungültige Sitzung erklärt bereits die Anmeldeseite.
        if (!error.isSessionInvalid) {
          messenger.showSnackBar(SnackBar(
            content: Text(
              unclear ? l.accountPasswordUnclear : accountErrorText(l, error),
            ),
          ));
        }
        return;
      }
      _fieldErrors = accountFieldErrors(error);
      const shown = {'current_password', 'new_password'};
      if (unclear) {
        _error = l.accountPasswordUnclear;
      } else if (!_fieldErrors.keys.any(shown.contains)) {
        _error = accountErrorText(l, error);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Der Server hat auch dieses Token beendet: erklären, dann abmelden.
  Future<void> _signInAgain(AppLocalizations l) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        actionsOverflowButtonSpacing: WachbuchTokens.targetGap,
        title: Text(l.accountPasswordSignInTitle),
        content: Text(l.accountPasswordSignInBody),
        scrollable: true,
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.accountPasswordSignIn),
          ),
        ],
      ),
    );
    await widget.onLogout();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    const gap = SizedBox(height: WachbuchTokens.space4);
    return Scaffold(
      appBar: AppBar(title: Text(l.accountPasswordChange)),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(WachbuchTokens.space4),
              child: AutofillGroup(
                // Abbrechen darf kein ungültiges Passwort zum Speichern anbieten.
                onDisposeAction: AutofillContextAction.cancel,
                child: ListenableBuilder(
                  listenable: Listenable.merge([widget.connectivity]),
                  builder: (context, _) {
                    final offline = widget.connectivity?.isOffline ?? false;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (offline) ...[
                          AccountNotice(text: l.accountMineOfflineBody),
                          gap,
                        ],
                        Text(l.accountPasswordHint),
                        gap,
                        AccountPasswordField(
                          key: const Key('password-current'),
                          controller: _current,
                          label: l.accountPasswordCurrent,
                          error: _fieldErrors['current_password'],
                          enabled: !_busy,
                          textInputAction: TextInputAction.next,
                        ),
                        gap,
                        AccountPasswordField(
                          key: const Key('password-new'),
                          controller: _next,
                          label: l.accountPasswordNew,
                          helper: l.accountPasswordRules,
                          error: _fieldErrors['new_password'],
                          enabled: !_busy,
                          autofillHints: const [AutofillHints.newPassword],
                          textInputAction: TextInputAction.next,
                        ),
                        gap,
                        AccountPasswordField(
                          key: const Key('password-repeat'),
                          controller: _repeat,
                          label: l.accountPasswordRepeat,
                          error: _fieldErrors['repeat'],
                          enabled: !_busy,
                          autofillHints: const [AutofillHints.newPassword],
                          onSubmitted: offline ? null : _submit,
                        ),
                        if (_error case final error?) ...[
                          gap,
                          ErrorBanner(message: error),
                        ],
                        const SizedBox(height: WachbuchTokens.space6),
                        FilledButton(
                          key: const Key('password-submit'),
                          onPressed: _busy || offline ? null : _submit,
                          child: AccountButtonLabel(
                            text: l.accountPasswordChange,
                            busy: _busy,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
