import AppKit
import RelayCore

/// No private subscription URL, fingerprint or API credentials cross this boundary.
struct SourceDisplay: Encodable {
  let id, product, nameZH, nameEN, url: String
  let kind, handle, label, preset: String?
  let match: Bool?
  init(_ source: FeedSource, _ account: SocialAccount? = nil) {
    id = source.id
    product = source.product
    nameZH = source.nameZH
    nameEN = source.nameEN
    url = source.url
    kind = account?.kind
    handle = account?.handle
    label = account?.label
    match = account?.match
    preset = account?.preset
  }
}

struct SocialReply: Encodable {
  let action, error, id: String
  let feeds: [SourceDisplay]
  let xConnected: Bool
}

struct LibraryProgress: Decodable {
  let xCursors: [String: XCursor]?
}

@MainActor
enum TokenPanel {
  /// User input never touches a script, form auto-fill or the JavaScript bridge.
  static func present(on window: NSWindow, connected: Bool, chinese: Bool,
                      completion: @escaping (Result<String?, SocialError>) -> Void) {
    func tr(_ zh: String, _ en: String) -> String { chinese ? zh : en }
    let dialog = NSAlert()
    dialog.messageText = tr("X API 访问令牌", "X API access token")
    dialog.informativeText = tr(
      "请使用 X 开发者平台的应用 Bearer Token。令牌保存在这台 Mac 的钥匙串中，仅发送到 api.x.com。订阅账号后，自动和手动检查都可能产生费用。请在 X 开发者控制台设置消费上限。",
      "Use an app Bearer Token from the X Developer Console. It stays in this Mac’s Keychain and is sent only to api.x.com. Scheduled and manual checks of subscribed accounts may incur charges. Set a spending limit in the X Developer Console.")
    let field = NSSecureTextField(frame: NSRect(x: 0, y: 0, width: 350, height: 26))
    field.placeholderString = "Bearer Token"
    field.isAutomaticTextCompletionEnabled = false
    dialog.accessoryView = field
    dialog.addButton(withTitle: connected ? tr("替换令牌", "Replace token") : tr("保存令牌", "Save token"))
    dialog.addButton(withTitle: tr("取消", "Cancel"))
    if connected {
      dialog.addButton(withTitle: tr("移除令牌", "Remove token")).hasDestructiveAction = true
    }
    dialog.window.initialFirstResponder = field
    dialog.beginSheetModal(for: window) { response in
      defer { field.stringValue = "" }
      if response == .alertFirstButtonReturn {
        completion(.success(field.stringValue))
      } else if connected && response == .alertThirdButtonReturn {
        completion(.success(nil))
      } else {
        completion(.failure(SocialError("cancelled")))
      }
    }
  }
}
