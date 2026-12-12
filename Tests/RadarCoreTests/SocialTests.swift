import Foundation
@_spi(Testing) import RadarCore

enum SocialTests {
    static func run() async {
        let preset = SocialPreset.all.first!
        let wechat = try! SocialAccount(product: "db", kind: "wechat", label: preset.label, url: preset.url, match: true)
        precondition(wechat.presetURL == preset.url)
        func parse(_ link: String, title: String = "豆包工作 新版本") -> FeedResult {
            let data = """
            <rss><channel><item><title>\(title)</title><pubDate>Tue, 17 Nov 2026 07:52:01 +0800</pubDate>
            <link>\(link)</link><description><![CDATA[<p>Live &amp; local</p>]]></description></item></channel></rss>
            """
            return wechat.parseRSS(Data(data.utf8))
        }
        let url = "https://mp.weixin.qq.com/s?__biz=MTIz==&amp;mid=123&amp;idx=1&amp;sn=abc"
        let record = parse(url + "&amp;scene=7&amp;key=private#rd").entries.first!
        precondition(record.id == parse(url).entries.first?.id && !record.url.contains("private"))
        precondition(record.published == "2026-11-16T23:52:01Z" && record.summary == "Live & local")
        precondition(record.author == preset.label)
        precondition(parse(url, title: "Unrelated").entries.isEmpty && parse(url, title: "Unrelated").error == nil)
        precondition(parse("http://mp.weixin.qq.com/s/abc-123?from=xx").entries.first?.url == "https://mp.weixin.qq.com/s/abc-123")
        for bad in ["https://mp.weixin.qq.com.attacker.example/s/hello", "https://mp.weixin.qq.com/login",
                    "https://user@mp.weixin.qq.com/s/abc", "https://x.com/hello/status/123"] {
            precondition(parse(bad).error == "no_posts")
        }
        for bad in ["http://example.org/rss", "http://127.0.0.1.example.org/", "file:///tmp/feed",
                    "https://user:pw@example.org/", "https://example.org/rss#frag", "http://localhost@invalid.org/"] {
            precondition((try? SocialAccount(product: "qo", kind: "wechat", label: "label", url: bad)) == nil)
        }
        let rss = try! SocialAccount(product: "codex", kind: "xfeed", label: "Dev", url: "http://127.0.0.1:1234/feed?secret=private")
        precondition(!String(decoding: try! JSONEncoder().encode(rss), as: UTF8.self).contains("private"))
        let atom = """
        <feed xmlns="http://www.w3.org/2005/Atom"><entry><title>Codex</title>
        <link href="https://twitter.com/dev/status/12345?s=21"/><updated>2026-11-19T09:01:30Z</updated>
        </entry><entry><title>Duplicate</title><link href="https://x.com/dev/status/12345"/>
        <updated>2026-11-19T09:01:30Z</updated></entry></feed>
        """
        let posts = rss.parseRSS(Data(atom.utf8))
        precondition(posts.entries.count == 1 && posts.entries.first?.url == "https://x.com/dev/status/12345")
        precondition(posts.entries.first?.id == XClient.entryID(product: "codex", postID: "12345"))
        precondition(rss.parseRSS(Data("<!DOCTYPE rss><rss/>".utf8)).error == "unreadable")
        precondition(rss.parseRSS(Data("<html>Login</html>".utf8)).error == "unreadable")
        precondition(rss.parseRSS(Data("<rss><channel/></rss>".utf8)).error == nil)
        print("Social feed validation, normalization, product filters and deduplication passed.")
        if CommandLine.arguments.contains("--live-social") {
            var good = 0
            for preset in SocialPreset.all {
                let acc = try! SocialAccount(product: preset.product, kind: preset.kind, label: preset.label, url: preset.url)
                let result = await acc.refreshRSS(preset.url)
                let filtered = try! SocialAccount(product: preset.product, kind: preset.kind, label: preset.label, url: preset.url, match: true)
                print(preset.id, result.error ?? "OK", result.entries.count, "matched", filtered.filtered(result).entries.count)
                if result.error == nil && !result.entries.isEmpty { good += 1 }
            }
            print("Social presets with valid posts: \(good)/\(SocialPreset.all.count)")
            precondition(good > 0)
        }
    }
}

/// Temporary isolated store. Does not access the user's Mac keychain.
private final class TestSecrets: SocialSecrets, @unchecked Sendable {
    private let lock = NSLock()
    private var values: [String: String] = [:]
    func read(_ key: String) throws -> String? { lock.withLock { values[key] } }
    func set(_ value: String?, for key: String) throws { lock.withLock { values[key] = value } }
    func exists(_ key: String) -> Bool { lock.withLock { values[key] != nil } }
}

extension SocialTests {
    static func persistence() async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        let file = dir.appendingPathComponent("social.json")
        let secrets = TestSecrets()
        var store = SocialStore(location: file, secrets: secrets)
        precondition(!store.connected && store.accounts.isEmpty && !store.unreadable)
        do {
            try store.add(product: "codex", kind: "x", label: "", handle: "Example")
            preconditionFailure("API subscription without a bearer")
        } catch let err as SocialError { precondition(err.code == "x_token") }
        try store.setBearer("test-only-placeholder")
        let api = try store.add(product: "codex", kind: "x", label: "", handle: "@Example")
        precondition(store.connected && api.label == "@Example")
        do {
            try store.add(product: "codex", kind: "x", label: "Other", handle: "example")
            preconditionFailure("Duplicate handle")
        } catch let err as SocialError { precondition(err.code == "duplicate") }
        let preset = SocialPreset.all.first!
        let builtin = try store.add(product: preset.product, kind: preset.kind, label: preset.label, url: preset.url)
        precondition(!secrets.exists(builtin.id))
        let endpoint = "https://example.org/rss?access=private-path"
        let account = try store.add(product: "qo", kind: "wechat", label: "Developer feed", url: endpoint)
        precondition(secrets.exists(account.id))
        let serialized = try String(contentsOf: file, encoding: .utf8)
        for hidden in ["private-path", "test-only-placeholder", "https://example.org"] {
            precondition(!serialized.contains(hidden))
        }
        var reopened = SocialStore(location: file, secrets: secrets)
        precondition(reopened.accounts.map(\.id) == [api.id, builtin.id, account.id])
        try reopened.setBearer(nil)
        try secrets.set(nil, for: account.id)
        let result = await reopened.refresh(ids: [api.id, account.id, "unknown"], cursors: [:])
        precondition(Set(result.items.compactMap(\.error)) == ["x_token", "missing_url"])
        precondition(result.items.count == 2)
        try secrets.set(endpoint, for: account.id)
        try reopened.remove(id: account.id)
        precondition(!secrets.exists(account.id))
        try reopened.remove(id: api.id)
        let saved = SocialStore(location: file, secrets: secrets)
        precondition(saved.accounts.map(\.id) == [builtin.id])
        try Data("{".utf8).write(to: file)
        var broken = SocialStore(location: file, secrets: secrets)
        precondition(broken.unreadable)
        do {
            try broken.add(product: "qo", kind: "wechat", label: "Developer feed", url: endpoint)
            preconditionFailure("Overwrote unreadable settings")
        } catch let err as SocialError { precondition(err.code == "storage") }
        print("Social subscription storage, deletion, duplicate and missing-secret tests passed.")
    }
}
