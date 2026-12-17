import Flutter
import Security
import UIKit
import UniformTypeIdentifiers

@main
@objc class AppDelegate: FlutterAppDelegate, UIDocumentPickerDelegate {
  private var shareChannel: FlutterMethodChannel?
  private var folderChannel: FlutterMethodChannel?
  private var secretStoreChannel: FlutterMethodChannel?
  private var pendingShare: [String: Any]?
  private var pendingFolderResult: FlutterResult?
  private var activeFolders: [String: URL] = [:]
  private var activeFiles: [URL] = []

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    if let controller = window?.rootViewController as? FlutterViewController {
      let messenger = controller.binaryMessenger
      let share = FlutterMethodChannel(
        name: "nz.aghent.loopdrift/share",
        binaryMessenger: messenger
      )
      share.setMethodCallHandler { [weak self] call, result in
        if call.method == "takePending" {
          let value = self?.pendingShare
          self?.pendingShare = nil
          result(value)
        } else {
          result(FlutterMethodNotImplemented)
        }
      }
      shareChannel = share

      let folder = FlutterMethodChannel(
        name: "nz.aghent.loopdrift/ios_folder",
        binaryMessenger: messenger
      )
      folder.setMethodCallHandler { [weak self] call, result in
        switch call.method {
        case "pickFolder":
          self?.pickFolder(result: result)
        case "openBookmark":
          let args = call.arguments as? [String: Any]
          let bookmark = args?["bookmark"] as? String ?? ""
          do {
            _ = try self?.resolveFolder(bookmark: bookmark)
            result(nil)
          } catch {
            result(FlutterError(
              code: "ios_folder_failed",
              message: error.localizedDescription,
              details: nil
            ))
          }
        case "listFolder":
          let args = call.arguments as? [String: Any]
          let bookmark = args?["bookmark"] as? String ?? ""
          let extensions = args?["videoExtensions"] as? [String] ?? []
          DispatchQueue.global(qos: .userInitiated).async {
            do {
              let rows = try self?.listFolder(
                bookmark: bookmark,
                extensions: extensions
              ) ?? []
              DispatchQueue.main.async { result(rows) }
            } catch {
              DispatchQueue.main.async {
                result(FlutterError(
                  code: "ios_folder_failed",
                  message: error.localizedDescription,
                  details: nil
                ))
              }
            }
          }
        default:
          result(FlutterMethodNotImplemented)
        }
      }
      folderChannel = folder

      let secrets = FlutterMethodChannel(
        name: "nz.aghent.loopdrift/secret_store",
        binaryMessenger: messenger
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
      secretStoreChannel = secrets

      if let url = launchOptions?[.url] as? URL {
        handleSharedURL(url, notify: false)
      }
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  override func application(
    _ app: UIApplication,
    open url: URL,
    options: [UIApplication.OpenURLOptionsKey: Any] = [:]
  ) -> Bool {
    handleSharedURL(url, notify: true)
    return true
  }

  private func handleSharedURL(_ url: URL, notify: Bool) {
    guard url.isFileURL else { return }
    if url.startAccessingSecurityScopedResource() {
      activeFiles.append(url)
    }
    let media: [String: Any] = [
      "uri": url.path,
      "name": url.lastPathComponent,
      "mimeType": "video/mp4",
      "sizeBytes": 0,
      "durationMs": 0,
    ]
    pendingShare = media
    if notify {
      shareChannel?.invokeMethod("sharedMedia", arguments: media)
    }
  }

  private func pickFolder(result: @escaping FlutterResult) {
    pendingFolderResult = result
    let picker = UIDocumentPickerViewController(
      forOpeningContentTypes: [.folder],
      asCopy: false
    )
    picker.delegate = self
    picker.allowsMultipleSelection = false
    window?.rootViewController?.present(picker, animated: true)
  }

  func documentPicker(
    _ controller: UIDocumentPickerViewController,
    didPickDocumentsAt urls: [URL]
  ) {
    guard let result = pendingFolderResult else { return }
    pendingFolderResult = nil
    guard let url = urls.first else {
      result(nil)
      return
    }
    do {
      let scoped = url.startAccessingSecurityScopedResource()
      let data = try url.bookmarkData(
        options: .minimalBookmark,
        includingResourceValuesForKeys: nil,
        relativeTo: nil
      )
      if scoped {
        url.stopAccessingSecurityScopedResource()
      }
      result([
        "name": url.lastPathComponent,
        "bookmark": data.base64EncodedString(),
      ])
    } catch {
      result(FlutterError(
        code: "ios_folder_failed",
        message: error.localizedDescription,
        details: nil
      ))
    }
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    pendingFolderResult?(nil)
    pendingFolderResult = nil
  }

  private func resolveFolder(bookmark: String) throws -> URL {
    if let cached = activeFolders[bookmark] {
      return cached
    }
    guard let data = Data(base64Encoded: bookmark) else {
      throw NSError(
        domain: "Loopdrift",
        code: 1,
        userInfo: [NSLocalizedDescriptionKey: "Invalid folder bookmark"]
      )
    }
    var stale = false
    let url = try URL(
      resolvingBookmarkData: data,
      options: [.withoutUI],
      relativeTo: nil,
      bookmarkDataIsStale: &stale
    )
    _ = url.startAccessingSecurityScopedResource()
    activeFolders[bookmark] = url
    return url
  }

  private func listFolder(
    bookmark: String,
    extensions: [String]
  ) throws -> [[String: Any]] {
    let root = try resolveFolder(bookmark: bookmark)
    let allowed = Set(extensions.map { $0.lowercased() })
    let keys: [URLResourceKey] = [
      .isDirectoryKey,
      .fileSizeKey,
      .contentModificationDateKey,
    ]
    guard let enumerator = FileManager.default.enumerator(
      at: root,
      includingPropertiesForKeys: keys,
      options: [.skipsHiddenFiles, .skipsPackageDescendants]
    ) else {
      return []
    }
    let rootPath = root.standardizedFileURL.path
    var rows: [[String: Any]] = []
    for case let fileURL as URL in enumerator {
      let values = try? fileURL.resourceValues(forKeys: Set(keys))
      if values?.isDirectory == true {
        continue
      }
      let name = fileURL.lastPathComponent
      if name.hasPrefix("._") {
        continue
      }
      let ext = fileURL.pathExtension.lowercased()
      if !allowed.contains(ext) {
        continue
      }
      let fullPath = fileURL.standardizedFileURL.path
      var relative = fullPath
      if fullPath.hasPrefix(rootPath) {
        relative = String(fullPath.dropFirst(rootPath.count))
        if relative.hasPrefix("/") {
          relative.removeFirst()
        }
      }
      let parent = (relative as NSString).deletingLastPathComponent
      let size = values?.fileSize ?? 0
      let modified = values?.contentModificationDate?.timeIntervalSince1970 ?? 0
      rows.append([
        "uri": fullPath,
        "name": name,
        "relativePath": relative,
        "parentPath": parent,
        "sizeBytes": size,
        "mtimeMs": Int64(modified * 1000),
      ])
    }
    return rows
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
