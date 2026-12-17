import Cocoa
import FlutterMacOS
import Security

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)

    let secrets = FlutterMethodChannel(
      name: "nz.aghent.loopdrift/secret_store",
      binaryMessenger: flutterViewController.engine.binaryMessenger
    )
    secrets.setMethodCallHandler { call, result in
      let args = call.arguments as? [String: Any]
      let key = args?["key"] as? String ?? ""
      do {
        switch call.method {
        case "write":
          let value = args?["value"] as? String ?? ""
          try SecretStoreKeychain.write(key: key, value: value)
          result(nil)
        case "read":
          result(try SecretStoreKeychain.read(key: key))
        case "delete":
          try SecretStoreKeychain.delete(key: key)
          result(nil)
        default:
          result(FlutterMethodNotImplemented)
        }
      } catch {
        result(FlutterError(
          code: "secret_store_failed",
          message: error.localizedDescription,
          details: nil
        ))
      }
    }

    super.awakeFromNib()
  }
}


private enum SecretStoreKeychain {
  static let service = "nz.aghent.loopdrift.secret_store"

  private static func baseQuery(key: String) -> [String: Any] {
    return [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: service,
      kSecAttrAccount as String: key,
    ]
  }

  static func read(key: String) throws -> String? {
    guard !key.isEmpty else { return nil }
    var query = baseQuery(key: key)
    query[kSecReturnData as String] = true
    query[kSecMatchLimit as String] = kSecMatchLimitOne
    var item: CFTypeRef?
    let status = SecItemCopyMatching(query as CFDictionary, &item)
    if status == errSecItemNotFound { return nil }
    guard status == errSecSuccess else {
      throw NSError(
        domain: NSOSStatusErrorDomain,
        code: Int(status),
        userInfo: [NSLocalizedDescriptionKey: "Keychain read failed"]
      )
    }
    guard let data = item as? Data else { return nil }
    return String(data: data, encoding: .utf8)
  }

  static func write(key: String, value: String) throws {
    guard !key.isEmpty else {
      throw NSError(
        domain: "Loopdrift",
        code: 1,
        userInfo: [NSLocalizedDescriptionKey: "Secret key is empty"]
      )
    }
    try delete(key: key)
    var attributes = baseQuery(key: key)
    attributes[kSecValueData as String] = Data(value.utf8)
    attributes[kSecAttrAccessible as String] =
      kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
    let status = SecItemAdd(attributes as CFDictionary, nil)
    guard status == errSecSuccess else {
      throw NSError(
        domain: NSOSStatusErrorDomain,
        code: Int(status),
        userInfo: [NSLocalizedDescriptionKey: "Keychain write failed"]
      )
    }
  }

  static func delete(key: String) throws {
    guard !key.isEmpty else { return }
    let status = SecItemDelete(baseQuery(key: key) as CFDictionary)
    if status == errSecSuccess || status == errSecItemNotFound { return }
    throw NSError(
      domain: NSOSStatusErrorDomain,
      code: Int(status),
      userInfo: [NSLocalizedDescriptionKey: "Keychain delete failed"]
    )
  }
}
