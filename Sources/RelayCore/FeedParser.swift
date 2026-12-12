import CryptoKit
import Foundation

struct Story {
    let title, body, link, date: String
    var revision: String = ""
    var author: String?
}

extension Collector {
    /// Parser fixtures run offline against the same entry point as a real refresh.
    @_spi(Testing) public static func parse(_ data: Data, for source: FeedSource) -> FeedResult {
        let unreadable = FeedResult(id: source.id, error: "unreadable", entries: [])
        guard !data.isEmpty, data.count <= 10_000_000,
              let input = String(data: data, encoding: .utf8) else { return unreadable }
        let raw: [Story]
        switch source.product {
        case "db": raw = Newsroom.doubao(input)
        case "wk": raw = Newsroom.wukong(input, source.url)
        case "bolt": raw = Newsroom.bolt(input)
        default:
            if source.url.hasSuffix(".md") {
                raw = Newsroom.markdown(input, source)
            } else {
                // An XML feed never needs a DTD. Reject both external and internal entities.
                guard !input.contains("<!DOCTYPE"), !input.contains("<!ENTITY"),
                      let stories = XMLFeed().read(data) else { return unreadable }
                raw = stories
            }
        }
        let dates = Dates()
        var parsed = 0
        var seen = Set<String>()
        var items = [FeedEntry]()
        for article in raw {
            guard let url = source.safeLink(article.link),
                  let date = dates.parse(article.date), date.timeIntervalSinceNow < 86_400 else { continue }
            let title = article.title.plain(200)
            guard !title.isEmpty else { continue }
            parsed += 1
            guard source.accepts(title, body: article.body) else { continue }

            // A URL including its fragment identifies an edition. TRAE republishes a
            // topic across categories; MD pages instead require a version or date.
            let identity = source.product + "|" + url + "|" + article.revision
            let id = SHA256.hash(data: Data(identity.utf8)).prefix(16)
                .map { String(format: "%02x", $0) }.joined()
            guard seen.insert(id).inserted else { continue }
            let body = article.body.plain(1200)
            let author = article.author?.plain(100) ?? ""
            let subject = source.category(title, body)
            let displayTitle = source.headline(title, body)
            items.append(FeedEntry(id: id, product: source.product, title: displayTitle,
                                   summary: body == title ? "" : body, url: url,
                                   published: dates.iso.string(from: date), lens: subject.lens,
                                   segment: subject.segment, sourceID: source.id,
                                   author: author.isEmpty ? nil : author))
        }
        guard parsed > 0 else { return unreadable }
        let sorted = items.sorted { $0.published > $1.published }
        return FeedResult(id: source.id, error: nil, entries: Array(sorted.prefix(20)))
    }
}

private extension FeedSource {
    func accepts(_ headline: String, body: String) -> Bool {
        let title = headline.lowercased()
        switch id {
        case "codex-app": return title.contains("codex") && !title.contains("codex cli")
        case "claude-code": return title.contains("claude code")
        case "claude-cowork": return title.contains("cowork")
        case "claude-api":
            return !title.contains("claude code") && !title.contains("cowork") &&
                [" api", "claude platform", "managed agents", "async tools", "inference hooks",
                 "agent sdk"].contains(where: title.contains)
        case "codex-cli","claude-releases","qwen-code":
            return !["-alpha", "-beta", "-rc", "-nightly", "-preview", "-canary"].contains(where: title.contains)
        case "gemini":
            return !title.contains("weekly recap") &&
                (title.contains("gemini") || body.prefix(1800).lowercased().contains("gemini"))
        case "copilot": return title.contains("copilot")
        case "doubao": return (title + body).contains("豆包工作") || title.contains("doubao work")
        case "trae","trae-updates": return !title.hasPrefix("关于“")
        default: return true
        }
    }

    func category(_ title: String, _ body: String) -> (lens: String, segment: String) {
        let text = title.lowercased()
        let segment: String
        switch product {
        case "api": segment = "both"
        case "db", "wk", "qw", "bot", "cowork", "gemini": segment = "work"
        case "qo" where (text + body.prefix(140)).lowercased().contains("pdf editor"): segment = "work"
        default: segment = "code"
        }

        let operations = ["pricing", "price change", "billing", "free for", "discount", "retir",
                          "limited time", "credit", "promotion", "compensation", "subscription",
                          "积分", "限时", "会员", "补偿", "活动", "征集", "停服", "下线", "获奖", "折扣"]
        if operations.contains(where: text.contains) { return ("o", segment) }
        let technical = [" sdk", "api ", "model card", "benchmark", "inference", "技术", "研究"]
        if ["claude-api", "codex-cli", "claude-releases", "qoder-sdk"].contains(id)
            || (id == "qwen-code" && !text.contains("desktop"))
            || technical.contains(where: text.contains) { return ("t", segment) }
        return ("p", segment)
    }

    func headline(_ title: String, _ body: String) -> String {
        // Avoid rows of indistinguishable "Codex app" labels and bare build numbers.
        let version = ["codex-cli", "claude-releases", "qwen-code"].contains(id)
        if (title.lowercased() == "codex app" || version), !body.isEmpty, title != body {
            return title + " · " + body.abbreviated(86)
        }
        return title
    }
}

private final class Dates {
    let iso = ISO8601DateFormatter()
    let fractional: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions.insert(.withFractionalSeconds)
        return f
    }()
    let formats: [DateFormatter] = [
        "EEE, d MMM yyyy HH:mm:ss Z", "EEE, d MMM yyyy HH:mm:ss zzz",
        "yyyy年M月d日", "MMMM d, yyyy", "MMM d, yyyy", "yyyy-MM-dd"
    ].map { pattern in
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(secondsFromGMT: 0)
        f.dateFormat = pattern
        return f
    }
    var cache = [String: Date]()

    func parse(_ input: String) -> Date? {
        let date = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !date.isEmpty, date.utf8.count < 100 else { return nil }
        if let found = cache[date] { return found }
        let result = iso.date(from: date) ?? fractional.date(from: date)
            ?? formats.lazy.compactMap { $0.date(from: date) }.first
        cache[date] = result
        return result
    }
}

extension String {
    func abbreviated(_ limit: Int) -> String {
        count > limit ? String(prefix(limit - 1)) + "…" : self
    }

    func plain(_ length: Int) -> String {
        var text = String(prefix(length * 6))
        let entities = [("&nbsp;", " "), ("&quot;", "\""), ("&apos;", "'"), ("&#39;", "'"),
                        ("&#x27;", "'"), ("&lt;", "<"), ("&gt;", ">"), ("&amp;", "&")]
        for (key, value) in entities { text = text.replacingOccurrences(of: key, with: value) }
        // Only text is passed to clients. No rich-text engine or web view parses feed HTML.
        text = text.replacingOccurrences(of: #"<[/!a-zA-Z][^<>]{0,1800}>"#, with: " ", options: .regularExpression)
            .replacingOccurrences(of: #"!\[[^\]]*\]\([^)]+\)"#, with: " ", options: .regularExpression)
            .replacingOccurrences(of: #"\[([^\]]+)\]\([^)]+\)"#, with: "$1", options: .regularExpression)
            .replacingOccurrences(of: #"(?m)^\s*(?:#{1,6}|[-*])\s+"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: "**", with: "")
            .replacingOccurrences(of: "\u{202e}", with: "")
            .split(whereSeparator: \.isWhitespace).joined(separator: " ")
        let boilerplate = ["Codex app New features ", "What's changed ", "What's Changed ",
                           "Highlights See the complete change list below. "]
        for label in boilerplate where text.hasPrefix(label) { text.removeFirst(label.count) }
        return text.abbreviated(length)
    }
}
