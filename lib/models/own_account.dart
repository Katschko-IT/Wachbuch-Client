/// Eigenes Konto aus `GET /api/v1/me/profil/` (Server mit Kontoverwaltung).
///
/// Nur im Arbeitsspeicher: E-Mail und Bild gehören nicht in den Offline-Cache.
library;

class OwnAccount {
  const OwnAccount({
    required this.username,
    this.firstName = '',
    this.lastName = '',
    this.email = '',
    this.picture = const OwnPicture(),
    this.twoFactor = const TwoFactorState(),
    this.canEdit = false,
    this.canChangePassword = false,
  });

  factory OwnAccount.fromJson(Map<String, dynamic> body) {
    final user = _map(body['user']);
    return OwnAccount(
      username: _text(user['username']),
      firstName: _text(user['first_name']),
      lastName: _text(user['last_name']),
      email: _text(user['email']),
      picture: OwnPicture.fromJson(_map(body['avatar'])),
      twoFactor: TwoFactorState.fromJson(_map(body['two_factor'])),
      canEdit: body['can_edit'] == true,
      canChangePassword: body['can_change_password'] == true,
    );
  }

  final String username;
  final String firstName;
  final String lastName;
  final String email;
  final OwnPicture picture;
  final TwoFactorState twoFactor;

  /// `false`, wenn die App vor der Kontoverwaltung verbunden wurde (Scope
  /// `write:me` fehlt) oder das Konto gemeinsam genutzt wird.
  final bool canEdit;
  final bool canChangePassword;

  String get fullName => '$firstName $lastName'.trim();

  OwnAccount withPicture(OwnPicture picture) => OwnAccount(
        username: username,
        firstName: firstName,
        lastName: lastName,
        email: email,
        picture: picture,
        twoFactor: twoFactor,
        canEdit: canEdit,
        canChangePassword: canChangePassword,
      );
}

/// Stand des Profilbilds; [version] ändert sich mit jedem neuen Bild.
class OwnPicture {
  const OwnPicture({this.exists = false, this.version});

  factory OwnPicture.fromJson(Map<String, dynamic> json) => OwnPicture(
        exists: json['exists'] == true,
        version: json['updated_at']?.toString(),
      );

  final bool exists;
  final String? version;
}

/// Zweiter Faktor, nur zum Anzeigen. Ändern geht nur im Web.
class TwoFactorState {
  const TwoFactorState({
    this.available = false,
    this.enabled = false,
    this.authenticator = false,
    this.passkeyCount = 0,
    this.required = false,
    this.manageUrl = '',
  });

  factory TwoFactorState.fromJson(Map<String, dynamic> json) => TwoFactorState(
        available: json['available'] == true,
        enabled: json['enabled'] == true,
        authenticator: json['authenticator'] == true,
        passkeyCount: int.tryParse(json['passkey_count']?.toString() ?? '') ?? 0,
        required: json['required'] == true,
        manageUrl: _text(json['manage_url']),
      );

  final bool available;
  final bool enabled;
  final bool authenticator;
  final int passkeyCount;
  final bool required;
  final String manageUrl;
}

Map<String, dynamic> _map(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : const {};

String _text(Object? value) => value?.toString() ?? '';
