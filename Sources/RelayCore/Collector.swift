import Foundation

/// A curated HTTPS origin. Client requests specify only IDs, never arbitrary URLs.
public struct FeedSource: Codable, Sendable {
    public let id, product, nameZH, nameEN, url: String
    init(_ id: String, _ product: String, _ zh: String, _ en: String, _ url: String) {
        self.id = id
        self.product = product
        nameZH = zh
        nameEN = en
        self.url = url
    }

    var allowedHosts: Set<String> {
        guard let host = URL(string: url)?.host else { return [] }
        var hosts: Set<String> = [host]
        switch product {
        case "codex": hosts.formUnion(["developers.openai.com", "learn.chatgpt.com", "openai.com"])
        case "copilot": hosts.formUnion(["blog.github.com", "github.blog"])
        case "gemini": hosts.insert("workspaceupdates.googleblog.com")
        default: break
        }
        return hosts
    }

    func allows(_ url: URL) -> Bool {
        guard let host = url.host?.lowercased(), allowedHosts.contains(host),
              url.user == nil, url.password == nil, url.port == nil || url.port == 443 else { return false }
        return url.scheme == "https"
    }

    func safeLink(_ raw: String) -> String? {
        var link = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if link.hasPrefix("/"), !link.hasPrefix("//"), let host = URL(string: url)?.host {
            link = "https://" + host + link
        }
        // Blogger still publishes HTTP links. Only the HTTPS version can leave the app.
        if link.hasPrefix("http://") { link = "https://" + link.dropFirst(7) }
        guard link.utf8.count <= 2048, !link.contains("\\"), let target = URL(string: link),
              allows(target) else { return nil }
        return target.absoluteString
    }
}

public struct FeedEntry: Codable, Sendable {
    public let id, product, title, summary, url, published, lens, segment, sourceID: String
    /// Byline reported by the publisher, including service and bot names.
    /// Never used to infer a person's position or employer.
    public let author: String?
}

public struct FeedResult: Codable, Sendable {
    public let id: String
    public let error: String?
    public let entries: [FeedEntry]
}

public enum Collector {
    public static let sources: [FeedSource] = [
        .init("codex-app","codex","Codex 产品日志","Codex changelog","https://learn.chatgpt.com/docs/changelog/rss.xml"),
        .init("codex-cli","codex","Codex CLI 正式版","Codex CLI releases","https://github.com/openai/codex/releases.atom"),
        .init("claude-code","cc","Claude Code 产品日志","Claude Code changelog","https://claude.com/changelog/rss.xml"),
        .init("claude-releases","cc","Claude Code GitHub 版本","Claude Code releases","https://github.com/anthropics/claude-code/releases.atom"),
        .init("claude-cowork","cowork","Cowork 产品日志","Cowork changelog","https://claude.com/changelog/rss.xml"),
        .init("claude-api","api","Claude 开发者平台","Claude developer platform","https://claude.com/changelog/rss.xml"),
        .init("grok-bot","bot","Grok Bot 日志","Grok Bot changelog","https://grok.com/product/bot/changelog/rss.xml"),
        .init("grok-build","build","Grok Build 日志","Grok Build changelog","https://grok.com/product/build/changelog/rss.xml"),
        .init("cursor","build","Cursor 历史来源","Cursor legacy feed","https://cursor.com/changelog/rss.xml"),
        .init("bolt-blog","bolt","Bolt.new 产品博客","Bolt.new product blog","https://bolt.new/blog/category/product"),
        .init("qwen-desktop","qw","千问办公客户端","QwenWork desktop","https://docs.qwenwork.cn/release-notes/desktop.md"),
        .init("qwen-web","qw","千问办公网页端","QwenWork web","https://docs.qwenwork.cn/release-notes/web.md"),
        .init("qoder-app","qo","Qoder 桌面端","Qoder desktop","https://changelog.qoder.com/app.md"),
        .init("qoder-ide","qo","Qoder IDE","Qoder IDE","https://changelog.qoder.com/ide.md"),
        .init("qoder-sdk","qo","Qoder Agent SDK","Qoder Agent SDK","https://changelog.qoder.com/agentsdk.md"),
        .init("qoder-forum","qo","Qoder 官方公告","Qoder announcements","https://forum.qoder.com/c/announcements/7.rss"),
        .init("qwen-code","qc","Qwen Code 正式版","Qwen Code releases","https://github.com/QwenLM/qwen-code/releases.atom"),
        .init("wukong","wk","悟空更新日志页面变更","Wukong changelog page revisions","https://wukong.dingtalk.com/docs/changelog/"),
        .init("doubao","db","字节新闻中心 · 豆包工作","ByteDance newsroom · Doubao Work","https://www.bytedance.com/newsroom?locale=zh"),
        .init("trae","trae","TRAE 中文社区公告","TRAE community announcements","https://forum.trae.cn/c/4-category/4.rss"),
        .init("trae-updates","trae","TRAE 中文社区产品更新","TRAE community releases","https://forum.trae.cn/c/4-category/17-category/17.rss"),
        .init("copilot","copilot","GitHub Copilot 日志","GitHub Copilot changelog","https://github.blog/changelog/feed/"),
        .init("gemini","gemini","Google Workspace · Gemini","Google Workspace · Gemini","https://feeds.feedburner.com/GoogleAppsUpdates")
    ]

    /// Unknown IDs are ignored. Multiple product views of a feed share one HTTP request.
    /// A valid feed with no matching stories succeeds; invalid markup fails explicitly.
    public static func refresh(ids: [String]) async -> [FeedResult] {
        let requested = Set(ids)
        let selected = sources.filter { requested.contains($0.id) }
        let groups = Dictionary(grouping: selected, by: \.url)
        var results = [String: FeedResult]()
        await withTaskGroup(of: [FeedResult].self) { group in
            var waiting = groups.values.makeIterator()
            func enqueue() {
                guard let batch = waiting.next(), let source = batch.first else { return }
                group.addTask {
                    let reply = await FeedDownload(source).fetch()
                    switch reply {
                    case .success(let body):
                        return batch.map { parse(body, for: $0) }
                    case .failure(let failure):
                        return batch.map { FeedResult(id: $0.id, error: failure.code, entries: []) }
                    }
                }
            }
            for _ in 0..<6 { enqueue() }
            for await completed in group {
                for item in completed { results[item.id] = item }
                enqueue()
            }
        }
        var seen = Set<String>()
        return selected.compactMap { source in
            guard let result = results[source.id] else { return nil }
            return FeedResult(id: result.id, error: result.error,
                              entries: result.entries.filter { seen.insert($0.id).inserted })
        }
    }
}

struct DownloadFailure: Error {
    let code: String
}

/// URLSession serializes the delegate callbacks. Cancel before appending an oversized
/// chunk even for compressed responses with no useful Content-Length header.
final class FeedDownload: NSObject, URLSessionDataDelegate, @unchecked Sendable {
    typealias Reply = Result<Data, DownloadFailure>
    private let source: FeedSource
    private var bytes = Data()
    private var failure: String?
    private var completion: CheckedContinuation<Reply, Never>?
    private let cancellationLock = NSLock()
    private var activeTask: URLSessionDataTask?
    private var cancelled = false
    private var redirects = 0
    private let subscription: Bool
    private var limit: Int { source.id == "codex-app" || subscription ? 10_000_000 : 3_000_000 }

    init(_ source: FeedSource, subscription: Bool = false) {
        self.source = source
        self.subscription = subscription
    }

    func fetch() async -> Reply {
        if Task.isCancelled { return .failure(.init(code: "cancelled")) }
        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpShouldSetCookies = false
        configuration.urlCredentialStorage = nil
        configuration.urlCache = nil
        configuration.timeoutIntervalForRequest = 12
        configuration.timeoutIntervalForResource = 22
        let session = URLSession(configuration: configuration, delegate: self, delegateQueue: nil)
        return await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                cancellationLock.lock()
                defer { cancellationLock.unlock() }
                guard !cancelled else {
                    session.invalidateAndCancel()
                    continuation.resume(returning: .failure(.init(code: "cancelled")))
                    return
                }
                let task = session.dataTask(with: URL(string: source.url)!)
                completion = continuation
                activeTask = task
                task.resume()
            }
        } onCancel: {
            self.cancellationLock.lock()
            self.cancelled = true
            let task = self.activeTask
            self.cancellationLock.unlock()
            task?.cancel()
        }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        redirects += 1
        guard !subscription, redirects <= 3, let next = request.url, source.allows(next) else {
            failure = "redirect_blocked"
            completionHandler(nil)
            return
        }
        completionHandler(request)
    }

    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive response: URLResponse,
                    completionHandler: @escaping (URLSession.ResponseDisposition) -> Void) {
        if failure == nil {
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            if status != 200 { failure = "http_\(status)" }
            else if response.expectedContentLength > limit { failure = "too_large" }
        }
        completionHandler(failure == nil ? .allow : .cancel)
    }

    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        guard bytes.count + data.count <= limit else {
            failure = "too_large"
            dataTask.cancel()
            return
        }
        bytes.append(data)
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        defer {
            completion = nil
            cancellationLock.lock()
            activeTask = nil
            cancellationLock.unlock()
            session.finishTasksAndInvalidate()
        }
        if let error, failure == nil {
            switch (error as? URLError)?.code {
            case .timedOut: failure = "timeout"
            case .cancelled: failure = "cancelled"
            default: failure = "network"
            }
        }
        if let failure { completion?.resume(returning: .failure(.init(code: failure))) }
        else { completion?.resume(returning: .success(bytes)) }
    }
}
