import Foundation

/// Minimal RSS/Atom reader. Only the direct fields of an item become metadata.
/// An author's embedded link must never replace the article's own link.
final class XMLFeed: NSObject, XMLParserDelegate {
    private var stories = [Story]()
    private var depth = 0
    private var itemDepth = 0
    private var fields = [String: String]()
    private var key: String?
    private var inAuthor = false
    private var buffer = ""
    private var root = ""
    private let fieldNames: Set<String> = [
        "title", "link", "description", "summary", "content", "content:encoded",
        "pubDate", "published", "updated", "dc:date", "dc:creator"
    ]

    func read(_ data: Data) -> [Story]? {
        let parser = XMLParser(data: data)
        parser.delegate = self
        parser.shouldResolveExternalEntities = false
        parser.externalEntityResolvingPolicy = .never
        guard parser.parse(), parser.parserError == nil, ["rss", "feed"].contains(root) else { return nil }
        return stories
    }

    func parser(_ parser: XMLParser, didStartElement name: String, namespaceURI: String?,
                qualifiedName: String?, attributes: [String: String]) {
        depth += 1
        if depth == 1 { root = name }
        if depth > 60 { parser.abortParsing(); return }
        if itemDepth == 0 {
            if (name == "entry" || name == "item") && stories.count < 150 {
                itemDepth = depth
                fields.removeAll(keepingCapacity: true)
            }
        } else if depth == itemDepth + 1 {
            if name == "author" {
                inAuthor = true
                return
            }
            guard fieldNames.contains(name) else { return }
            if name == "link", let href = attributes["href"] {
                if attributes["rel"] ?? "alternate" == "alternate" { fields["link"] = href }
            } else {
                key = name
                buffer = ""
            }
        } else if inAuthor, depth == itemDepth + 2, name == "name", fields["author"] == nil {
            key = "author"
            buffer = ""
        } else if key != nil {
            append(" ")
        }
    }

    private func append(_ value: String) {
        guard key != nil, buffer.utf8.count < 12_000 else { return }
        buffer += String(value.prefix(12_000))
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) { append(string) }
    func parser(_ parser: XMLParser, foundCDATA data: Data) {
        append(String(decoding: data.prefix(12_000), as: UTF8.self))
    }

    func parser(_ parser: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?) {
        defer { depth -= 1 }
        guard itemDepth > 0 else { return }
        if depth == itemDepth + 2, name == "name", key == "author" {
            fields["author"] = buffer
            key = nil
        } else if depth == itemDepth + 1, name == "author" {
            inAuthor = false
        } else if depth == itemDepth + 1, let field = key {
            fields[field] = buffer
            key = nil
        } else if depth == itemDepth {
            let body = fields["content:encoded"] ?? fields["description"] ?? fields["summary"] ?? fields["content"] ?? ""
            let date = fields["published"] ?? fields["pubDate"] ?? fields["dc:date"] ?? fields["updated"] ?? ""
            stories.append(Story(title: fields["title"] ?? "", body: body,
                                 link: fields["link"] ?? "", date: date,
                                 author: fields["dc:creator"] ?? fields["author"]))
            itemDepth = 0
        }
    }
}

private extension String {
    func between(_ start: String, _ end: String) -> String? {
        guard let lower = range(of: start)?.upperBound,
              let upper = self[lower...].range(of: end)?.lowerBound else { return nil }
        return String(self[lower..<upper])
    }
}

/// Parsers for specific publisher templates. Missing structural markers return
/// zero records and surface as an error, not a silent "no updates".
enum Newsroom {
    static func markdown(_ text: String, _ source: FeedSource) -> [Story] {
        let webpage = String(source.url.dropLast(3))
        return text.components(separatedBy: "<Update ").dropFirst().prefix(35).compactMap { part in
            guard let attributes = part.split(separator: ">", maxSplits: 1).first,
                  let date = String(attributes).between("label=\"", "\""),
                  let content = part.between(">", "</Update>") else { return nil }
            let version = String(attributes).between("description=\"", "\"") ?? ""
            let heading = content.split(separator: "\n")
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .first { $0.hasPrefix("### ") }?.dropFirst(4)
            let feature = content.split(separator: "\n")
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .first { $0.hasPrefix("- ") || $0.hasPrefix("* ") }?.dropFirst(2)
            let subtitle: String
            if let heading, heading != "Everyday Polish" { subtitle = String(heading) }
            else if let feature {
                let clean = String(feature).plain(120)
                let lead = clean.components(separatedBy: "。").first ?? clean
                let concise = lead.replacingOccurrences(of: "^千问办公现已", with: "", options: .regularExpression)
                if let colon = concise.range(of: ": "), (10...50).contains(concise[..<colon.lowerBound].count) {
                    subtitle = String(concise[..<colon.lowerBound])
                } else {
                    subtitle = concise.abbreviated(72)
                }
            }
            else { subtitle = date }
            let prefix: String
            switch source.id {
            case "qoder-ide": prefix = "Qoder IDE " + version
            case "qwen-web": prefix = "千问办公网页版"
            default: prefix = version.isEmpty ? source.nameZH : version
            }
            var link = webpage
            if source.product == "qo", let number = version.split(separator: " ").last,
               number.allSatisfy({ $0.isNumber || $0 == "." }) {
                link += "#" + number
            }
            return Story(title: prefix + " · " + subtitle, body: content, link: link, date: date,
                         revision: version.isEmpty ? date : version)
        }
    }

    static func bolt(_ text: String) -> [Story] {
        text.components(separatedBy: "<a href=\"/blog/").dropFirst().prefix(100).compactMap { chunk in
            guard let slug = chunk.split(separator: "\"").first,
                  let item = chunk.components(separatedBy: "</a>").first,
                  let date = item.between("blog-list-date\">", "</span>"),
                  let title = item.between("blog-list-title\">", "</div>") else { return nil }
            return Story(title: title, body: item.between("blog-list-excerpt\">", "</p>") ?? "",
                         link: "/blog/" + slug, date: date,
                         author: item.between("blog-list-author-name\">", "</span>"))
        }
    }

    static func doubao(_ text: String) -> [Story] {
        text.components(separatedBy: "<h2><a href=\"/newsroom/").dropFirst().prefix(40).compactMap { item in
            guard let slug = item.split(separator: "\"").first,
                  let title = item.between("\">", "</a>"),
                  let date = item.between("<span>", "</span>") else { return nil }
            let body = item.between("articleSummary-", "</p>")?.split(separator: ">", maxSplits: 1).last
            return Story(title: title, body: body.map(String.init) ?? "",
                         link: "/newsroom/" + slug + "?locale=zh", date: date)
        }
    }

    static func wukong(_ text: String, _ link: String) -> [Story] {
        // Source headings omit the year. Surface only a page revision and never
        // infer a full release date from the reader's current year.
        guard let updated = text.between("property=\"article:modified_time\" content=\"", "\""),
              let heading = text.between("<h1>", "</h1>"),
              let body = text.between("</h1>", "</p>"), heading.contains("悟空") else { return [] }
        return [Story(title: "更新日志页面修订 · " + heading, body: body, link: link,
                      date: updated, revision: updated)]
    }
}
