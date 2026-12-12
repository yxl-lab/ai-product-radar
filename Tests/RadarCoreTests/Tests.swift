import Foundation
@_spi(Testing) import RadarCore

@main
struct Tests {
    private static func read(_ id: String, _ input: String) -> FeedResult {
        let source = Collector.sources.first { $0.id == id }!
        return Collector.parse(Data(input.utf8), for: source)
    }

    static func main() async {
        await XTests.run()
        try! LibraryTests.run()
        await SocialTests.run()
        try! await SocialTests.persistence()
        let sources = Collector.sources
        precondition(Set(sources.map(\.id)).count == sources.count)
        precondition(sources.allSatisfy { $0.url.hasPrefix("https://") })
        let unknown = await Collector.refresh(ids: ["not-a-source-id", "https://example.org"])
        precondition(unknown.isEmpty)

        let feed = """
        <rss><channel><item>
        <title>Codex app</title>
        <link>https://developers.openai.com/codex/changelog/#mac</link>
        <pubDate>Thu, 10 Dec 2026 00:00:00 GMT</pubDate>
        <description><![CDATA[<p>Review &amp; <b>ship</b></p>]]></description>
        </item><item><title>Codex CLI Release: 1.2.3</title>
        <link>https://developers.openai.com/codex/changelog/#cli</link>
        <pubDate>Thu, 10 Dec 2026 00:00:00 GMT</pubDate>
        </item></channel></rss>
        """
        let notes = read("codex-app", feed)
        precondition(notes.entries.count == 1 && notes.error == nil)
        let note = notes.entries[0]
        precondition(note.url.hasSuffix("#mac") && note.summary == "Review & ship")
        precondition(note.published == "2026-12-10T00:00:00Z")
        let changed = read("codex-app", feed.replacingOccurrences(of: "ship", with: "publish"))
        precondition(changed.entries.first?.id == note.id)
        for unsafe in ["javascript:alert(1)", "https://developers.openai.com@evil.example/",
                       "https://developers.openai.com.evil.example/", "file:///local", "//invalid.example"] {
            let sample = feed.replacingOccurrences(of: "https://developers.openai.com/codex/changelog/", with: unsafe)
            precondition(read("codex-app", sample).error == "unreadable")
        }
        precondition(read("codex-app", "<html><title>Access denied</title></html>").error != nil)
        precondition(read("codex-app", "<!DOCTYPE rss>" + feed).error != nil)
        precondition(read("codex-app", feed + "<broken>").error != nil)
        precondition(read("codex-app", "").error != nil)

        let atom = """
        <feed xmlns="http://www.w3.org/2005/Atom">
        <entry><title>v2.1.3</title>
        <link rel="alternate" href="https://github.com/anthropics/claude-code/releases/tag/v2.1.3"/>
        <link rel="self" href="https://github.com/repo"/>
        <updated>2026-12-10T20:34:00Z</updated>
        <published>2026-12-10T03:24:12.000-08:00</published>
        <content type="html">&lt;p&gt;Changes&lt;/p&gt;</content>
        <author><name>release-editor</name><link href="https://github.com/other"/></author></entry>
        <entry><title>v2.1.4-nightly</title><link href="https://github.com/beta"/>
        <updated>2026-12-10T20:35:00Z</updated></entry>
        </feed>
        """
        let releases = read("claude-releases", atom)
        precondition(releases.entries.count == 1)
        precondition(releases.entries.first?.url.hasSuffix("/v2.1.3") == true)
        precondition(releases.entries.first?.author == "release-editor")
        precondition(releases.entries.first?.published == "2026-12-10T11:24:12Z")
        let markdown = """
        <Update label="2026年12月09日">
          #### 更新
          - 审批触发任务
        </Update>
        <Update label="2026年12月09日">
          - 同一天的重复条目
        </Update>
        <Update label="2026年12月08日" description="千问办公 2.5.0">
          - **桌面端**支持自动执行
        </Update>
        """
        let work = read("qwen-web", markdown)
        precondition(work.entries.count == 2)
        precondition(work.entries.first?.title.contains("审批触发任务") == true)
        precondition(work.entries.first?.segment == "work")
        precondition(work.entries.first?.published == "2026-12-09T00:00:00Z")
        let ide = read("qoder-ide", """
        <Update label="December 11, 2026" description="1.44.1">
           ### Improvements
           - Improved review
        </Update>
        """)
        precondition(ide.entries.first?.url == "https://changelog.qoder.com/ide#1.44.1")
        let bulletin = """
        <rss><channel><item><title>Dispatch in Claude Cowork is now retired</title>
        <link>https://claude.com/changelog/dispatch-is-now-retired</link>
        <pubDate>Fri, 11 Dec 2026 16:26:48 GMT</pubDate></item></channel></rss>
        """
        precondition(read("claude-cowork", bulletin).entries.first?.lens == "o")
        let filtered = read("claude-code", bulletin)
        precondition(filtered.entries.isEmpty && filtered.error == nil)

        let blog = """
        <a href="/blog/sample" class="blog-list-item">
        <span class="blog-list-date">Sep 14, 2026</span>
        <div class="blog-list-title">A new way to edit</div>
        <p class="blog-list-excerpt">Edit a <em>design</em>.</p>
        <span class="blog-list-author-name">Public Author</span></a>
        """
        let bolt = read("bolt-blog", blog)
        precondition(bolt.entries.first?.url == "https://bolt.new/blog/sample")
        precondition(bolt.entries.first?.author == "Public Author")
        let news = """
        <h2><a href="/newsroom/example">豆包工作更新</a></h2>
        <p><span>2026年8月25日</span></p><p class="articleSummary-abc">工作平台</p>
        <h2><a href="/newsroom/unrelated">其他公告</a></h2>
        <p><span>2026年8月26日</span></p><p class="articleSummary-bcd">无关的内容</p>
        """
        let doubao = read("doubao", news)
        precondition(doubao.entries.count == 1 && doubao.entries.first?.summary == "工作平台")
        let page = """
        <meta property="article:modified_time" content="2026-04-30T19:19:36+08:00">
        <h1>4月27日 悟空v0.9.39</h1><h2>新功能</h2><p>企业能力</p>
        """
        let revision = read("wukong", page)
        precondition(revision.entries.first?.published == "2026-04-30T11:19:36Z")
        precondition(revision.entries.first?.title.contains("页面修订") == true)
        let discourse = """
        <rss xmlns:dc="http://purl.org/dc/elements/1.1/"><channel><item><title>本月产品更新</title>
        <link>https://forum.trae.cn/t/topic/123</link>
        <dc:creator><![CDATA[TRAE 运营]]></dc:creator>
        <pubDate>Tue, 17 Nov 2026 07:52:01 +0000</pubDate>
        </item></channel></rss>
        """
        let main = read("trae", discourse).entries.first
        precondition(main?.author == "TRAE 运营")
        precondition(main?.id == read("trae-updates", discourse).entries.first?.id)
        print("RadarCore offline checks passed.")
        if CommandLine.arguments.contains("--live") {
            let list = await Collector.refresh(ids: sources.map(\.id))
            precondition(list.map(\.id) == sources.map(\.id))
            var ids = Set<String>()
            for result in list {
                print(result.id, result.error ?? "OK", result.entries.count,
                      result.entries.first?.title ?? "", result.entries.first?.author ?? "",
                      result.entries.first?.published ?? "")
                for item in result.entries {
                    precondition(ids.insert(item.id).inserted && item.url.hasPrefix("https://"))
                    precondition(item.sourceID == result.id && !item.title.isEmpty)
                }
            }
            let success = list.filter { $0.error == nil }.count
            print("\(success)/\(list.count) sources readable, \(ids.count) distinct entries.")
            precondition(success > 0, "No live source was reachable.")
        }
    }
}
