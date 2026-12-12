import CryptoKit
import Foundation

/// Public RSS directories. Only the preset identifiers are referenced in saved settings.
/// Custom URLs must remain in Keychain, separate from both settings and the library.
public struct SocialPreset: Codable, Sendable {
    public let id, kind, label, product, url: String
    private init(_ id: String, _ kind: String, _ label: String, _ product: String, _ slug: String) {
        self.id = id
        self.kind = kind
        self.label = label
        self.product = product
        self.url = kind == "wechat" ? "https://wechat2rss.xlab.app/feed/\(slug).xml"
            : "https://api.xgo.ing/rss/user/\(slug)"
    }

    public static let all: [SocialPreset] = [
        .init("bytedance", "wechat", "字节跳动技术团队", "db", "4025ea55575daf8bfd8227e68b28d9638b073267"),
        .init("alitech", "wechat", "阿里技术", "qo", "6e1f9b775f7a5841ac1a94310f0478b45a02ec01"),
        .init("qwen", "wechat", "千问AI平台", "qw", "c74ed6db00cfbf16f2a048a165b4453f982681f0"),
        .init("synced", "wechat", "机器之心", "cc", "51e92aad2728acdd1fda7314be32b16639353001"),
        .init("qbit", "wechat", "量子位", "codex", "7131b577c61365cb47e81000738c10d872685908"),
        .init("openai-devs", "xfeed", "@OpenAIDevs", "codex", "971dc1fc90da449bac23e5fad8a33d55"),
        .init("claude", "xfeed", "@claudeai", "cc", "01f60d63a61b44d692cc35c7feb0b4a4"),
        .init("bolt", "xfeed", "@boltdotnew", "bolt", "760ab7cd9708452c9ce1f9144b92a430"),
        .init("qwen-x", "xfeed", "@Alibaba_Qwen", "qc", "80032d016d654eb4afe741ff34b7643d"),
        .init("github", "xfeed", "@github", "copilot", "fa5b15f68a2e4df1ab301e26a4ab9190"),
        .init("anthropic", "xfeed", "@AnthropicAI", "api", "fc28a211471b496682feff329ec616e5"),
        .init("openai", "xfeed", "@OpenAI", "codex", "0c0856a69f9f49cf961018c32a0b0049")
    ]
}

public struct SocialError: Error, Sendable {
    public let code: String
    public init(_ code: String) { self.code = code }
}

public struct SocialAccount: Codable, Sendable {
    public let id, product, kind, label, handle, fingerprint: String
    public let preset: String?
    public let match: Bool

    public init(product: String, kind: String, label: String, handle: String = "",
                url: String = "", match: Bool = false) throws {
        let clean = label.trimmingCharacters(in: .whitespacesAndNewlines)
        let user = handle.hasPrefix("@") ? String(handle.dropFirst()) : handle
        guard Collector.sources.contains(where: { $0.product == product }),
              ["wechat","xfeed","x"].contains(kind) else { throw SocialError("invalid") }
        let key: String
        if kind == "x" {
            guard user.range(of: #"\A[A-Za-z0-9_]{1,15}\z"#, options: .regularExpression) != nil
            else { throw SocialError("x_handle") }
            key = user.lowercased()
            preset = nil
        } else {
            guard let endpoint = Self.endpoint(url) else { throw SocialError("feed_url") }
            key = endpoint.absoluteString
            preset = SocialPreset.all.first { $0.kind == kind && $0.url == key }?.id
        }
        let title = clean.isEmpty && kind == "x" ? "@" + user : clean
        guard (1...50).contains(title.count), !title.contains("://"), title.utf8.count <= 240,
              title.rangeOfCharacter(from: .controlCharacters) == nil else { throw SocialError("label") }
        self.id = "social-" + UUID().uuidString.lowercased()
        self.kind = kind
        self.label = title
        self.product = product
        self.handle = kind == "x" ? user : ""
        self.match = match
        fingerprint = Self.digest("\(product)|\(kind)|\(key)")
    }

    public var presetURL: String? {
        SocialPreset.all.first { $0.id == preset && $0.kind == kind }?.url
    }

    public var source: FeedSource {
        let zh = kind == "wechat" ? "公众号" : (kind == "x" ? "X" : "X RSS")
        let en = kind == "wechat" ? "WeChat" : zh
        let text = handle.isEmpty || label.lowercased() == "@" + handle.lowercased() ? label : label + " @" + handle
        // The public description never carries an endpoint, even if it is a preset.
        return FeedSource(id, product, zh + " · " + text, en + " · " + text, "")
    }

    static func digest(_ value: String) -> String {
        SHA256.hash(data: Data(value.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    /// Only an explicitly supplied loopback address can use plain HTTP.
    static func endpoint(_ raw: String) -> URL? {
        guard raw.utf8.count <= 4096, !raw.contains("\\"), !raw.contains(where: { $0.isWhitespace }),
              let url = URL(string: raw), let host = url.host?.lowercased(), !host.isEmpty,
              url.fragment == nil, url.user == nil, url.password == nil,
              (1...65535).contains(url.port ?? 443),
              url.scheme == "https" || (url.scheme == "http" && ["localhost", "127.0.0.1", "[::1]"].contains(host))
        else { return nil }
        return url
    }

    public func failure(_ code: String) -> FeedResult { FeedResult(id: id, error: code, entries: []) }

    public func refreshRSS(_ url: String) async -> FeedResult {
        guard kind != "x", let endpoint = Self.endpoint(url),
              fingerprint == Self.digest("\(product)|\(kind)|\(endpoint.absoluteString)")
        else { return failure("feed_url") }
        let remote = FeedSource(id, product, "", "", endpoint.absoluteString)
        switch await FeedDownload(remote, subscription: true).fetch() {
        case .failure(let err): return failure(err.code)
        case .success(let data): return parseRSS(data)
        }
    }

    public func filtered(_ result: FeedResult) -> FeedResult {
        guard match else { return result }
        let terms: [String: [String]] = [
            "codex": ["codex"], "cc": ["claude code", "claude-code", "claudecode"],
            "cowork": ["cowork"], "api": ["claude platform","claude api","claude developer","anthropic api","agent sdk"],
            "bot": ["grok bot", "grokbot"], "build": ["grok build", "grokbuild", "cursor"],
            "bolt": ["bolt.new", "boltdotnew", "bolt "], "qo": ["qoder"],
            "qw": ["千问办公","qwenwork","qwen work"], "qc": ["qwen code","qwen-code","qwencode"],
            "wk": ["悟空","wukong"], "db": ["豆包办公","豆包工作","doubao work"],
            "trae": ["trae"], "copilot": ["copilot"], "gemini": ["gemini"]
        ]
        return FeedResult(id: id, error: result.error, entries: result.entries.filter { item in
            let text = (item.title + " " + item.summary + " ").lowercased()
            return terms[product]?.contains(where: text.contains) == true
        })
    }
}

extension SocialAccount {
    /// Only article URLs may reach history, reports and the default browser. Strip
    /// tracking parameters and make different shares of one post share an identity.
    private func article(_ raw: String) -> (link: String, id: String, author: String?)? {
        let value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard value.utf8.count <= 4096, !value.contains("\\"),
              let parts = URLComponents(string: value), let host = parts.host?.lowercased(),
              ["https","http"].contains(parts.scheme ?? ""), parts.user == nil, parts.password == nil,
              parts.port == nil || parts.port == 443 else { return nil }
        if kind == "wechat" {
            guard host == "mp.weixin.qq.com" else { return nil }
            let path = parts.percentEncodedPath
            let target: String
            let key: String
            if path.range(of: #"\A/s/[A-Za-z0-9_-]+\z"#, options: .regularExpression) != nil {
                target = "https://mp.weixin.qq.com" + path
                key = path
            } else if path == "/s" || path == "/s/" {
                var query = [URLQueryItem]()
                let params = parts.queryItems ?? []
                for field in ["__biz","mid","idx","sn","chksm"] {
                    if let item = params.first(where: { $0.name == field }), let value = item.value,
                       value.range(of: #"\A[A-Za-z0-9_+/=-]{1,256}\z"#, options: .regularExpression) != nil {
                        query.append(item)
                    }
                }
                guard query.prefix(3).map(\.name) == ["__biz","mid","idx"] else { return nil }
                var url = URLComponents(string: "https://mp.weixin.qq.com/s")!
                url.queryItems = query
                guard let link = url.string else { return nil }
                target = link
                key = query.prefix(3).compactMap(\.value).joined(separator: "|")
            } else { return nil }
            return (target, String(Self.digest(product + "|wechat|" + key).prefix(32)), nil)
        }
        guard ["x.com","www.x.com","twitter.com","www.twitter.com","mobile.twitter.com","mobile.x.com"].contains(host)
        else { return nil }
        let segments = parts.percentEncodedPath.split(separator: "/").map(String.init)
        guard segments.count >= 3, segments[1] == "status",
              segments[0].range(of: #"\A[A-Za-z0-9_]{1,15}\z"#, options: .regularExpression) != nil,
              segments[2].range(of: #"\A[1-9][0-9]{0,19}\z"#, options: .regularExpression) != nil
        else { return nil }
        let author = segments[0]
        return ("https://x.com/\(author)/status/\(segments[2])",
                XClient.entryID(product: product, postID: segments[2]), author == "i" ? nil : "@" + author)
    }

    @_spi(Testing) public func parseRSS(_ data: Data) -> FeedResult {
        guard kind != "x", !data.isEmpty, data.count <= 10_000_000,
              let xml = String(data: data, encoding: .utf8),
              !xml.contains("<!DOCTYPE"), !xml.contains("<!ENTITY"), !xml.utf8.contains(0),
              let stories = XMLFeed().read(data) else { return failure("unreadable") }
        let dates = Dates()
        var entries = [FeedEntry]()
        var seen = Set<String>()
        let origin = source
        for item in stories {
            guard let info = article(item.link), let date = dates.parse(item.date),
                  date.timeIntervalSinceNow < 86_400 else { continue }
            // XGo appends engagement counters and sharing controls. These change
            // without a new publication and should never mark the post as edited.
            var body = item.body
            if kind == "xfeed", let end = body.range(of: "<div style='padding: 12px 16px; border-top:") {
                body = String(body[..<end.lowerBound])
            }
            if let start = body.lastIndex(of: "<"), !body[start...].contains(">") {
                body = String(body[..<start])
            }
            let short = body.plain(680)
            let title = item.title.isEmpty ? short.abbreviated(120) : item.title.plain(200)
            guard !title.isEmpty, seen.insert(info.id).inserted else { continue }
            let subject = origin.category(title, short)
            let author = info.author ?? item.author?.plain(80) ?? label
            entries.append(FeedEntry(id: info.id, product: product, title: title,
                summary: short == title ? "" : short, url: info.link, published: dates.iso.string(from: date),
                lens: subject.lens, segment: subject.segment, sourceID: id, author: author))
        }
        if !stories.isEmpty && entries.isEmpty { return failure("no_posts") }
        let selected = filtered(FeedResult(id: id, error: nil, entries: entries)).entries
        return FeedResult(id: id, error: nil,
                          entries: Array(selected.sorted { $0.published > $1.published }.prefix(20)))
    }
}
