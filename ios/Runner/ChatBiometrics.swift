import Flutter
import LocalAuthentication
import Security

/// Chat-Schlüssel hinter Face ID oder Touch ID (ADR-0005). Der Schlüsselbund gibt ihn nur nach
/// erfolgreicher Biometrie frei (`biometryCurrentSet`); ändern sich Gesicht oder Fingerabdrücke,
/// ist er verloren. Gegenstück: `lib/security/chat_biometrics.dart`.
enum ChatBiometrics {
  private static let item: [String: Any] = [
    kSecClass as String: kSecClassGenericPassword,
    kSecAttrService as String: "de.katschko.staffeta.chat-biometrics",
    kSecAttrAccount as String: "private-key",
  ]

  static func register(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: "de.katschko.staffeta/biometrics", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      let args = call.arguments as? [String: Any] ?? [:]
      switch call.method {
      case "available":
        result(available())
      case "enabled":
        result(available() && stored())
      case "save":
        guard let secret = args["secret"] as? String else { return result(error("failed")) }
        save(Data(secret.utf8), args, result)
      case "read":
        read(args, result)
      case "clear":
        SecItemDelete(item as CFDictionary)
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private static func error(_ code: String) -> FlutterError {
    FlutterError(code: code, message: nil, details: nil)
  }

  private static func available() -> Bool {
    LAContext().canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
  }

  /// Liegt etwas bereit? Ohne Abfrage: „Biometrie nötig“ heißt ja.
  private static func stored() -> Bool {
    let context = LAContext()
    context.interactionNotAllowed = true
    var query = item
    query[kSecUseAuthenticationContext as String] = context
    let status = SecItemCopyMatching(query as CFDictionary, nil)
    return status == errSecSuccess || status == errSecInteractionNotAllowed
  }

  private static func accessControl() -> SecAccessControl? {
    SecAccessControlCreateWithFlags(
      nil, kSecAttrAccessibleWhenPasscodeSetThisDeviceOnly, .biometryCurrentSet, nil)
  }

  /// Nur Biometrie, kein Ausweichen auf den Gerätecode.
  private static func context(_ args: [String: Any]) -> LAContext {
    let context = LAContext()
    context.localizedFallbackTitle = ""
    context.localizedCancelTitle = args["cancel"] as? String
    return context
  }

  private static func reason(_ args: [String: Any]) -> String {
    let title = args["title"] as? String ?? ""
    return title.isEmpty ? "Staffeta" : title
  }

  private static func save(
    _ secret: Data, _ args: [String: Any], _ result: @escaping FlutterResult
  ) {
    guard let access = accessControl() else { return result(error("unavailable")) }
    let context = self.context(args)
    context.evaluatePolicy(
      .deviceOwnerAuthenticationWithBiometrics, localizedReason: reason(args)
    ) { success, failure in
      DispatchQueue.main.async {
        // Bis hierher festhalten: Ohne Kontext bricht die Abfrage ab.
        context.invalidate()
        guard success else { return result(error(problem(failure))) }
        SecItemDelete(item as CFDictionary)
        var entry = item
        entry[kSecValueData as String] = secret
        entry[kSecAttrAccessControl as String] = access
        let status = SecItemAdd(entry as CFDictionary, nil)
        result(status == errSecSuccess ? nil : error("failed"))
      }
    }
  }

  private static func read(_ args: [String: Any], _ result: @escaping FlutterResult) {
    guard stored() else { return result(error("invalidated")) }
    guard let access = accessControl() else { return result(error("unavailable")) }
    let context = self.context(args)
    context.evaluateAccessControl(
      access, operation: .useItem, localizedReason: reason(args)
    ) { success, failure in
      DispatchQueue.main.async {
        guard success else { return result(error(problem(failure))) }
        // Die Freigabe steckt im Kontext; hier fragt nichts mehr nach.
        context.interactionNotAllowed = true
        var query = item
        query[kSecReturnData as String] = true
        query[kSecUseAuthenticationContext as String] = context
        var found: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &found)
        if status == errSecSuccess, let data = found as? Data,
          let secret = String(data: data, encoding: .utf8)
        {
          return result(secret)
        }
        // Biometrie stimmt, der Eintrag aber nicht mehr: Gesicht oder Fingerabdrücke wurden geändert.
        SecItemDelete(item as CFDictionary)
        result(error("invalidated"))
      }
    }
  }

  private static func problem(_ failure: Error?) -> String {
    switch (failure as? LAError)?.code {
    case .userCancel, .appCancel, .systemCancel, .userFallback: return "cancelled"
    case .biometryLockout: return "lockedOut"
    case .biometryNotAvailable, .biometryNotEnrolled, .passcodeNotSet: return "unavailable"
    default: return "failed"
    }
  }
}
