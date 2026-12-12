import AppKit
import RadarCore
import SwiftUI
import Translation
import UniformTypeIdentifiers
import WebKit

@available(macOS 15.0, *)
private struct TranslateEntry: View {
  let title: String
  let excerpt: String
  let toEnglish: Bool
  let finish: @MainActor (String?, String?) -> Void

  var body: some View {
    Color.clear.frame(width: 1, height: 1)
      .translationTask(
        source: Locale.Language(identifier: toEnglish ? "zh-Hans" : "en"),
        target: Locale.Language(identifier: toEnglish ? "en" : "zh-Hans")
      ) { session in
        do {
          let translatedTitle = try await session.translate(title).targetText
          let translatedExcerpt =
            excerpt.isEmpty ? "" : try await session.translate(excerpt).targetText
          finish(translatedTitle, translatedExcerpt)
        } catch {
          finish(nil, nil)
        }
      }
  }
}

@main
@MainActor
final class RadarApp: NSObject, NSApplicationDelegate, WKNavigationDelegate, WKScriptMessageHandler
{
  static func main() {
    let app = NSApplication.shared
    let delegate = RadarApp()
    app.delegate = delegate
    app.setActivationPolicy(.regular)
    withExtendedLifetime(delegate) { app.run() }
  }

  private var window: NSWindow!
  private var web: WKWebView!
  private var statusItem: NSStatusItem!
  private var refreshTimer: Timer?
  private var running = false
  private var ready = false
  private var chinese = Locale.preferredLanguages.first?.hasPrefix("zh") == true
  private var currentSources = [String]()
  private var interval = 120
  private var lastAttempt = Date.distantPast
  private var count = 0
  private var headlines: [[String: String]] = []
  private var pendingState: Data?
  private var saveTask: DispatchWorkItem?
  private var translator: NSView?
  private let preview = CommandLine.arguments.contains("--smoke-test")
  private lazy var social = SocialStore(
    location: preview ? nil : stateFile.deletingLastPathComponent().appendingPathComponent("social.json"),
    secrets: SocialKeychain())
  private var cursors: [String: XCursor] = [:]
  private var pendingSocial = Set<String>()
  private var catalog: [SourceDisplay] {
    Collector.sources.map { SourceDisplay($0) } + social.accounts.map { SourceDisplay($0.source, $0) }
  }
  private var webRoot: URL {
    let bundled = Bundle.main.resourceURL?.appendingPathComponent("Web")
    if let bundled,
      FileManager.default.fileExists(atPath: bundled.appendingPathComponent("index.html").path)
    {
      return bundled
    }
    return URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent(
      "Web")
  }
  // Resolve once for library, cursors and subscriptions. Keep an existing install
  // in place rather than splitting a library or touching any secrets on upgrade.
  private lazy var stateFile: URL = {
    let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
    return RadarLibrary.directory(in: base).appendingPathComponent("library.json")
  }()
  private var productTitle: String { tr("AI 产品雷达", "AI Product Radar") }

  func applicationDidFinishLaunching(_ notification: Notification) {
    let config = WKWebViewConfiguration()
    config.websiteDataStore = .nonPersistent()
    config.userContentController.add(self, name: "relay")
    web = WKWebView(frame: .zero, configuration: config)
    web.navigationDelegate = self
    web.allowsLinkPreview = false
    web.allowsBackForwardNavigationGestures = false
    let size = preview ? NSSize(width: 1360, height: 920) : NSSize(width: 1300, height: 820)
    window = NSWindow(
      contentRect: NSRect(origin: .zero, size: size),
      styleMask: [.titled, .closable, .resizable, .miniaturizable],
      backing: .buffered, defer: false)
    window.title = productTitle
    window.contentMinSize = NSSize(width: 820, height: 540)
    window.isReleasedWhenClosed = false
    window.contentView = web
    window.center()
    if preview {
      window.appearance = NSAppearance(named: .aqua)
      let container = NSView(frame: web.frame)
      window.contentView = container
      container.addSubview(web)
      web.autoresizingMask = []
      web.frame = NSRect(origin: .zero, size: size)
      window.orderBack(nil)
      DispatchQueue.main.asyncAfter(deadline: .now() + 110) { self.failSmoke("Timeout") }
    } else {
      window.setFrameAutosaveName("Relaywatch.main")
      statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
      statusItem.button?.image = RadarBrand.menuIcon()
      statusItem.button?.imagePosition = .imageLeading
      buildMenus()
      openWindow()
      NSWorkspace.shared.notificationCenter.addObserver(
        self, selector: #selector(checkIfDue),
        name: NSWorkspace.didWakeNotification, object: nil)
      refreshTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
        Task { @MainActor in self?.checkIfDue() }
      }
    }
    if preview {
      // The smoke run uses opt-in public presets in memory, never a user's library or keys.
      for p in SocialPreset.all where ["openai-devs", "bytedance", "claude", "alitech"].contains(p.id) {
        do { try social.add(product: p.product, kind: p.kind, label: p.label, url: p.url, match: true) }
        catch { failSmoke("Invalid social preset") }
      }
    }
    web.loadFileURL(webRoot.appendingPathComponent("index.html"), allowingReadAccessTo: webRoot)
  }

  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool
  {
    openWindow()
    return true
  }
  func applicationWillTerminate(_ notification: Notification) { flush() }

  @objc private func openWindow() {
    window.makeKeyAndOrderFront(nil)
    NSApp.activate(ignoringOtherApps: true)
  }
  private func tr(_ zh: String, _ en: String) -> String { chinese ? zh : en }

  private func buildMenus() {
    guard !preview else { return }
    let menu = NSMenu()
    func add(_ title: String) -> NSMenu {
      let item = menu.addItem(withTitle: title, action: nil, keyEquivalent: "")
      let group = NSMenu(title: title)
      item.submenu = group
      return group
    }
    window.title = productTitle
    statusItem.button?.setAccessibilityLabel(productTitle)
    let app = add(productTitle)
    app.addItem(
      withTitle: tr("关于 AI 产品雷达", "About AI Product Radar"),
      action: #selector(about), keyEquivalent: "").target = self
    app.addItem(withTitle: tr("设置…", "Settings…"), action: #selector(settings), keyEquivalent: ",")
      .target = self
    app.addItem(.separator())
    app.addItem(
      withTitle: tr("隐藏 AI 产品雷达", "Hide AI Product Radar"), action: #selector(NSApplication.hide(_:)),
      keyEquivalent: "h")
    app.addItem(
      withTitle: tr("退出 AI 产品雷达", "Quit AI Product Radar"),
      action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    let file = add(tr("文件", "File"))
    file.addItem(
      withTitle: tr("现在检查", "Refresh now"), action: #selector(refresh), keyEquivalent: "r"
    ).target = self
    file.addItem(
      withTitle: tr("社交订阅…", "Social feeds…"), action: #selector(openSocial), keyEquivalent: "j"
    ).target = self
    file.addItem(
      withTitle: tr("录入链接…", "Add link…"), action: #selector(addLink), keyEquivalent: "n"
    ).target = self
    file.addItem(
      withTitle: tr("关闭窗口", "Close Window"), action: #selector(NSWindow.performClose(_:)),
      keyEquivalent: "w")
    let edit = add(tr("编辑", "Edit"))
    for (zh, en, key, sel) in [
      ("撤销", "Undo", "z", "undo:"), ("重做", "Redo", "Z", "redo:"),
      ("剪切", "Cut", "x", "cut:"), ("拷贝", "Copy", "c", "copy:"), ("粘贴", "Paste", "v", "paste:"),
      ("全选", "Select All", "a", "selectAll:"),
    ] {
      edit.addItem(withTitle: tr(zh, en), action: Selector(sel), keyEquivalent: key)
    }
    edit.addItem(withTitle: tr("搜索", "Search"), action: #selector(search), keyEquivalent: "k")
      .target = self
    let win = add(tr("窗口", "Window"))
    win.addItem(
      withTitle: tr("最小化", "Minimize"), action: #selector(NSWindow.performMiniaturize(_:)),
      keyEquivalent: "m")
    win.addItem(
      withTitle: tr("显示主窗口", "Show AI Product Radar"), action: #selector(openWindow), keyEquivalent: "0"
    ).target = self
    let help = add(tr("帮助", "Help"))
    help.addItem(withTitle: tr("产品官网", "Product website"), action: #selector(website), keyEquivalent: "").target = self
    help.addItem(withTitle: tr("使用指南", "User guide"), action: #selector(guide), keyEquivalent: "?").target = self
    help.addItem(withTitle: tr("版本记录", "Release notes"), action: #selector(releases), keyEquivalent: "").target = self
    NSApp.mainMenu = menu
    NSApp.helpMenu = help
    statusMenu()
  }

  private func statusMenu() {
    guard !preview else { return }
    let menu = NSMenu()
    let first = menu.addItem(
      withTitle: productTitle + "  ·  " + tr("\(count) 条未读", "\(count) unread"),
      action: #selector(openWindow), keyEquivalent: "")
    first.target = self
    if !headlines.isEmpty {
      menu.addItem(.separator())
      for item in headlines.prefix(3) {
        guard let text = item["title"], let key = item["id"] else { continue }
        let row = menu.addItem(
          withTitle: String(text.prefix(58)) + (text.count > 58 ? "…" : ""),
          action: #selector(showEvent(_:)), keyEquivalent: "")
        row.target = self
        row.representedObject = key
      }
    }
    menu.addItem(.separator())
    menu.addItem(
      withTitle: running ? tr("正在检查…", "Checking…") : tr("现在检查", "Refresh now"),
      action: running ? nil : #selector(refresh), keyEquivalent: ""
    ).target = self
    menu.addItem(withTitle: tr("每周简报", "Weekly brief"), action: #selector(brief), keyEquivalent: "")
      .target = self
    menu.addItem(withTitle: tr("社交订阅…", "Social feeds…"), action: #selector(openSocial), keyEquivalent: "")
      .target = self
    menu.addItem(withTitle: tr("录入链接…", "Add link…"), action: #selector(addLink), keyEquivalent: "")
      .target = self
    menu.addItem(.separator())
    menu.addItem(
      withTitle: tr("退出 AI 产品雷达", "Quit AI Product Radar"),
      action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    statusItem.menu = menu
    statusItem.button?.toolTip = first.title
  }

  @objc private func about() {
    let text = tr("AI 编程与办公产品监测台", "Track AI coding and productivity tools.")
    let style = NSMutableParagraphStyle()
    style.alignment = .center
    let credits = NSAttributedString(string: text, attributes: [
      .font: NSFont.systemFont(ofSize: 12),
      .foregroundColor: NSColor.secondaryLabelColor, .paragraphStyle: style
    ])
    NSApp.orderFrontStandardAboutPanel(options: [
      .applicationName: productTitle, .credits: credits, .applicationIcon: NSApp.applicationIconImage as Any
    ])
  }

  @objc private func website() {
    NSWorkspace.shared.open(URL(string: RadarBrand.site + tr("?lang=zh-CN", "?lang=en"))!)
  }

  @objc private func guide() {
    NSWorkspace.shared.open(URL(string: RadarBrand.github + tr("/blob/main/README.zh-CN.md", "#readme"))!)
  }

  @objc private func releases() {
    NSWorkspace.shared.open(URL(string: RadarBrand.github + "/releases")!)
  }

  @objc private func showEvent(_ sender: NSMenuItem) {
    openWindow()
    send("event", sender.representedObject as? String ?? "")
  }
  @objc private func settings() {
    openWindow()
    send("settings")
  }
  @objc private func brief() {
    openWindow()
    send("brief")
  }
  @objc private func openSocial() {
    openWindow()
    send("openSocial")
  }
  @objc private func addLink() {
    openWindow()
    send("add")
  }
  @objc private func search() {
    openWindow()
    send("search")
  }

  @objc private func checkIfDue() {
    guard interval > 0, Date().timeIntervalSince(lastAttempt) >= Double(interval * 60) else {
      return
    }
    refresh()
  }

  @objc private func refresh() {
    guard ready, !running else { return }
    guard !currentSources.isEmpty else {
      send("empty")
      if preview { failSmoke("No sources") }
      return
    }
    lastAttempt = Date()
    check(currentSources, partial: false)
  }

  private func check(_ ids: [String], partial: Bool) {
    guard !ids.isEmpty else { return }
    running = true
    statusMenu()
    send("busy")
    let registry = social
    let progress = cursors
    Task {
      async let builtIn = Collector.refresh(ids: ids)
      var batch = await registry.refresh(ids: ids, cursors: progress)
      batch.partial = partial
      let remaining = Set(self.social.accounts.map(\.id))
      batch.items = await builtIn + batch.items.filter { remaining.contains($0.id) }
      batch.cursors = batch.cursors.filter { remaining.contains($0.key) }
      self.cursors.merge(batch.cursors) { _, new in new }
      self.running = false
      self.statusMenu()
      if self.preview {
        for r in batch.items { print("source", r.id, r.entries.count, r.error ?? "ok") }
        let successes = Set(batch.items.filter { $0.error == nil && !$0.entries.isEmpty }.map(\.id))
        for kind in ["wechat", "xfeed"] {
          guard self.social.accounts.contains(where: { $0.kind == kind && successes.contains($0.id) })
          else { self.failSmoke("No valid " + kind + " matches") }
        }
      }
      self.send("results", self.json(batch))
      if !self.pendingSocial.isEmpty {
        let next = self.currentSources.filter { self.pendingSocial.contains($0) }
        self.pendingSocial.removeAll()
        self.check(next, partial: true)
      }
    }
  }

  private func reply(_ action: String, id: String = "", error: String = "") {
    send("social", json(SocialReply(action: action, error: error, id: id,
                                    feeds: catalog, xConnected: social.connected)))
  }

  private func configureSocial(_ action: String, _ fields: [String: Any]) {
    guard !preview else { return }
    let id = fields["id"] as? String ?? ""
    do {
      switch action {
      case "add":
        let added = try social.add(product: fields["product"] as? String ?? "",
          kind: fields["kind"] as? String ?? "", label: fields["label"] as? String ?? "",
          handle: fields["handle"] as? String ?? "", url: fields["url"] as? String ?? "",
          match: fields["match"] as? Bool ?? false)
        reply(action, id: added.id)
      case "remove":
        try social.remove(id: id)
        cursors[id] = nil
        pendingSocial.remove(id)
        currentSources.removeAll { $0 == id }
        reply(action, id: id)
      case "token":
        TokenPanel.present(on: window, connected: social.connected, chinese: chinese) { [weak self] result in
          guard let self else { return }
          do {
            try self.social.setBearer(result.get())
            self.reply(action)
          } catch { self.reply(action, error: (error as? SocialError)?.code ?? "keychain") }
        }
      case "refresh":
        let ids = currentSources.filter { $0.hasPrefix("social-") && (id.isEmpty || $0 == id) }
        guard !ids.isEmpty else { throw SocialError("empty") }
        if running { pendingSocial.formUnion(ids) }
        else { check(ids, partial: true) }
      default: break
      }
    } catch { reply(action, error: (error as? SocialError)?.code ?? "storage") }
  }

  private func json<T: Encodable>(_ value: T) -> String {
    guard let data = try? JSONEncoder().encode(value) else { return "[]" }
    return String(decoding: data, as: UTF8.self)
  }
  private func send(_ type: String, _ payload: String = "") {
    guard ready else { return }
    web.callAsyncJavaScript(
      "return window.relayReceive(type, payload)",
      arguments: ["type": type, "payload": payload], in: nil, in: .page
    ) { [weak self] result in
      if case let .failure(error) = result {
        if self?.preview == true { self?.failSmoke(String(describing: error)) }
        NSLog("AI Product Radar UI event failed: %@", type)
      }
    }
  }

  private func flush() {
    guard !preview, let data = pendingState else { return }
    do {
      try FileManager.default.createDirectory(
        at: stateFile.deletingLastPathComponent(), withIntermediateDirectories: true,
        attributes: [.posixPermissions: 0o700])
      try data.write(to: stateFile, options: .atomic)
      pendingState = nil
    } catch { send("storageError") }
  }

  func userContentController(
    _ userContentController: WKUserContentController, didReceive msg: WKScriptMessage
  ) {
    guard msg.frameInfo.isMainFrame, msg.frameInfo.request.url?.isFileURL == true,
      let dict = msg.body as? [String: Any], let name = dict["action"] as? String
    else { return }
    switch name {
    case "ready":
      ready = true
      let state = preview ? nil : try? String(contentsOf: stateFile, encoding: .utf8)
      if let state, let progress = try? JSONDecoder().decode(LibraryProgress.self, from: Data(state.utf8)) {
        cursors = progress.xCursors ?? [:]
      }
      var translation = "0"
      if #available(macOS 15.0, *) { translation = "1" }
      send(
        "boot",
        json([
          "library": state ?? "{}", "sources": json(catalog),
          "presets": json(SocialPreset.all), "xConnected": social.connected ? "1" : "0",
          "socialError": social.unreadable ? "storage" : "",
          "lang": chinese ? "zh" : "en", "preview": preview ? "1" : "0", "translation": translation,
        ]))
    case "status":
      let allowed = Set(catalog.map(\.id))
      currentSources = (dict["sources"] as? [String] ?? []).filter { allowed.contains($0) }
      if lastAttempt == Date.distantPast, let stamp = dict["lastCheck"] as? Double, stamp > 0 {
        lastAttempt = min(Date(), Date(timeIntervalSince1970: stamp / 1000))
      }
      let requested = dict["interval"] as? Int ?? 120
      interval = [0, 60, 120, 360, 720, 1440].contains(requested) ? requested : 120
      count = dict["count"] as? Int ?? 0
      headlines = dict["headlines"] as? [[String: String]] ?? []
      let next = dict["lang"] as? Int == 0
      if next != chinese {
        chinese = next
        buildMenus()
      } else {
        statusMenu()
      }
    case "save":
      guard !preview, let value = dict["data"] as? String else { return }
      pendingState = value.data(using: .utf8)
      saveTask?.cancel()
      let task = DispatchWorkItem { [weak self] in self?.flush() }
      saveTask = task
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.22, execute: task)
    case "socialAdd", "socialRemove", "socialToken", "socialRefresh":
      configureSocial(String(name.dropFirst(6)).lowercased(), dict)
    case "refresh": refresh()
    case "translate":
      guard #available(macOS 15.0, *), translator == nil,
        let id = dict["id"] as? String, let title = dict["title"] as? String,
        let summary = dict["summary"] as? String, let lang = dict["lang"] as? Int
      else {
        send("translationFailed")
        return
      }
      let view = TranslateEntry(title: title, excerpt: summary, toEnglish: lang == 1) {
        [weak self] name, body in
        guard let self else { return }
        self.translator?.removeFromSuperview()
        self.translator = nil
        guard let name, let body else {
          self.send("translationFailed")
          return
        }
        self.send(
          "translation",
          self.json(["id": id, "title": name, "summary": body, "lang": String(lang)]))
      }
      let host = NSHostingView(rootView: view)
      host.frame = NSRect(x: 0, y: 0, width: 1, height: 1)
      self.translator = host
      web.addSubview(host)
    case "open":
      guard let raw = dict["url"] as? String, let url = URL(string: raw), url.scheme == "https",
        url.host != nil, url.user == nil, url.password == nil, !preview
      else { return }
      NSWorkspace.shared.open(url)
    case "export":
      guard let content = dict["text"] as? String, !preview else { return }
      let panel = NSSavePanel()
      panel.nameFieldStringValue =
        "AI-Product-Radar-" + RadarBrand.localDate() + ".md"
      panel.allowedContentTypes = [UTType(filenameExtension: "md") ?? .plainText]
      panel.beginSheetModal(for: window) { [weak self] reply in
        guard reply == .OK, let url = panel.url else { return }
        do {
          try content.write(to: url, atomically: true, encoding: .utf8)
          self?.send("exported")
        } catch { self?.send("exportError") }
      }
    case "snapshot" where preview: capture(dict["lang"] as? String ?? "zh")
    case "failed" where preview: failSmoke(dict["message"] as? String ?? "UI assertion failed")
    default: break
    }
  }
  func webView(
    _ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
    decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
  ) {
    let ok =
      action.request.url?.standardizedFileURL
      == webRoot.appendingPathComponent("index.html").standardizedFileURL
    decisionHandler(ok ? .allow : .cancel)
  }

  private func failSmoke(_ message: String) -> Never {
    FileHandle.standardError.write(Data(("Smoke test: " + message + "\n").utf8))
    exit(1)
  }
  private func capture(_ lang: String) {
    let folder = URL(
      fileURLWithPath: ProcessInfo.processInfo.environment["AI_PRODUCT_RADAR_SCREENSHOTS"]
        ?? ".build/screens")
    let stages = ["zh", "en", "social-zh", "social-en"]
    guard let index = stages.firstIndex(of: lang) else { failSmoke("Invalid screenshot name") }
    web.takeSnapshot(with: nil) { [self] image, error in
      do {
        guard let tiff = image?.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff),
          let png = rep.representation(using: .png, properties: [:])
        else { failSmoke(error?.localizedDescription ?? "No screenshot") }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = lang.hasPrefix("social-") ? lang : "app-" + lang
        try png.write(to: folder.appendingPathComponent(file + ".png"))
        if index + 1 < stages.count {
          send("nextScreenshot", stages[index + 1])
        } else {
          print("AI Product Radar native smoke passed")
          exit(0)
        }
      } catch { failSmoke(error.localizedDescription) }
    }
  }
}
