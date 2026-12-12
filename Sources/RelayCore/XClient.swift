import CryptoKit
import Foundation

/// Local per-subscription state. The access token is never part of the cursor.
public struct XCursor: Codable, Sendable {
    public fileprivate(set) var userID: String?
    public fileprivate(set) var sinceID: String?
    public fileprivate(set) var retryAt: Date?
    fileprivate var handle: String?
    fileprivate var page: String?
    fileprivate var newest: String?
    fileprivate var usePostFields: Bool?

    public init() {}
}

/// Read-only public timelines. A refresh requests at most one page, even after
/// a long absence. Do not advance since_id until all intervening pages arrive.
public enum XClient {
    private static let maxBytes = 1_000_000

    public static func entryID(product: String, postID: String) -> String {
        SHA256.hash(data: Data("\(product)|x|\(postID)".utf8)).prefix(16)
            .map { String(format: "%02x", $0) }.joined()
    }

    public static func refresh(source: FeedSource, handle: String, bearer: String, cursor: XCursor = .init())
        async -> (result: FeedResult, cursor: XCursor) {
        await refresh(source: source, handle: handle, bearer: bearer, cursor: cursor, transport: fetch)
    }

    private struct UserReply: Decodable {
        struct User: Decodable { let id, username: String }
        let data: User?
        let errors: [Problem]?
    }
    private struct Problem: Decodable { let type: String? }
    private struct Timeline: Decodable {
        struct Post: Decodable {
            struct Note: Decodable { let text: String? }
            let id, text, created_at: String
            let note_tweet, note_post: Note?
        }
        struct Meta: Decodable {
            let result_count: Int
            let next_token: String?
        }
        let meta: Meta
        let data: [Post]?
        let errors: [Problem]?
    }
    private struct Failure: Error {
        let code: String
        let retryAt: Date?
        init(_ code: String, retryAt: Date? = nil) { self.code = code; self.retryAt = retryAt }
    }

    private static func numericID(_ value: String) -> Bool {
        (1...19).contains(value.utf8.count) && value.first != "0" && value.utf8.allSatisfy { (48...57).contains($0) }
    }

    @_spi(Testing) public static func refresh(
        source: FeedSource, handle: String, bearer: String, cursor: XCursor = .init(),
        transport: (URLRequest) async throws -> (HTTPURLResponse, Data)
    ) async -> (result: FeedResult, cursor: XCursor) {
        let name = handle.hasPrefix("@") ? String(handle.dropFirst()) : handle
        let token = bearer.trimmingCharacters(in: .whitespacesAndNewlines)
        var state = cursor.handle == name.lowercased() ? cursor : XCursor()
        func fail(_ code: String) -> (FeedResult, XCursor) {
            (FeedResult(id: source.id, error: code, entries: []), state)
        }
        guard (1...15).contains(name.utf8.count),
              name.utf8.allSatisfy({ (65...90).contains($0) || (97...122).contains($0)
                  || (48...57).contains($0) || $0 == 95 }) else { return fail("x_handle") }
        guard (1...4096).contains(token.utf8.count),
              token.utf8.allSatisfy({ (33...126).contains($0) }) else { return fail("x_token") }
        if let retryAt = state.retryAt, retryAt > Date() { return fail("x_rate_limit") }
        state.handle = name.lowercased()
        state.retryAt = nil

        // Only validated path components can enter these requests. Never use
        // source.url or an API-provided URL for an authenticated request.
        func get(_ path: String, _ query: [URLQueryItem] = []) async throws -> Data {
            var components = URLComponents()
            components.scheme = "https"
            components.host = "api.x.com"
            components.path = "/2/users/" + path
            if !query.isEmpty { components.queryItems = query }
            guard let url = components.url else { throw Failure("unreadable") }
            var request = URLRequest(url: url, timeoutInterval: 12)
            request.setValue("application/json", forHTTPHeaderField: "Accept")
            request.setValue("Bearer " + token, forHTTPHeaderField: "Authorization")
            try Task.checkCancellation()
            let (response, data) = try await transport(request)
            guard response.url == url else { throw Failure("redirect_blocked") }
            try check(response)
            guard data.count <= maxBytes else { throw Failure("too_large") }
            return data
        }

        do {
            let decoder = JSONDecoder()
            if state.userID == nil {
                let bytes = try await get("by/username/" + name)
                let account = try decoder.decode(UserReply.self, from: bytes)
                guard let user = account.data else {
                    if account.errors?.contains(where: { $0.type?.hasSuffix("/resource-not-found") == true }) == true {
                        throw Failure("x_not_found")
                    }
                    throw Failure("unreadable")
                }
                guard numericID(user.id), user.username.lowercased() == name.lowercased() else {
                    throw Failure("unreadable")
                }
                state.userID = user.id
            }
            guard let userID = state.userID, numericID(userID) else { throw Failure("unreadable") }
            let limit = state.sinceID == nil ? 10 : 20
            var parameters = [
                URLQueryItem(name: "max_results", value: String(limit)),
                URLQueryItem(name: "exclude", value: "replies,retweets")
            ]
            if let since = state.sinceID {
                guard numericID(since) else { throw Failure("unreadable") }
                parameters.append(.init(name: "since_id", value: since))
                if let page = state.page { parameters.append(.init(name: "pagination_token", value: page)) }
            }
            func timeline(_ postFields: Bool) async throws -> Data {
                let fields = postFields ? URLQueryItem(name: "post.fields", value: "created_at,note_post")
                                        : URLQueryItem(name: "tweet.fields", value: "created_at,note_tweet")
                return try await get(userID + "/tweets", parameters + [fields])
            }
            let bytes: Data
            do {
                bytes = try await timeline(state.usePostFields == true)
            } catch let failure as Failure where failure.code == "http_400" && state.usePostFields == nil && state.page == nil {
                // The v2 field guide and generated endpoint reference use
                // different names. Retry a rejected field set only, never a 2xx.
                bytes = try await timeline(true)
                state.usePostFields = true
            }
            let reply = try decoder.decode(Timeline.self, from: bytes)
            let posts = reply.data ?? []
            guard reply.errors?.isEmpty != false, reply.meta.result_count == posts.count,
                  posts.count <= limit else { throw Failure("unreadable") }
            let dates = Dates()
            var seen = Set<String>()
            var entries = [FeedEntry]()
            var newest = state.newest.flatMap(UInt64.init) ?? 0
            let since = state.sinceID.flatMap(UInt64.init) ?? 0
            for post in posts {
                guard numericID(post.id), let number = UInt64(post.id),
                      let date = dates.parse(post.created_at), date.timeIntervalSinceNow < 86_400
                else { throw Failure("unreadable") }
                guard number > since, seen.insert(post.id).inserted else { continue }
                let body = (post.note_post?.text ?? post.note_tweet?.text ?? post.text)
                    .replacingOccurrences(of: "\u{202e}", with: "")
                    .split(whereSeparator: \.isWhitespace).joined(separator: " ").abbreviated(1200)
                guard !body.isEmpty else { throw Failure("unreadable") }
                let title = body.abbreviated(96)
                let category = source.category(title, body)
                entries.append(.init(id: entryID(product: source.product, postID: post.id),
                                     product: source.product, title: title, summary: title == body ? "" : body,
                                     url: "https://x.com/\(name)/status/\(post.id)",
                                     published: dates.iso.string(from: date), lens: category.lens,
                                     segment: category.segment, sourceID: source.id, author: "@" + name))
                newest = max(newest, number)
            }
            if state.sinceID != nil, let page = reply.meta.next_token {
                guard !page.isEmpty, page.utf8.count <= 2048, page != state.page else { throw Failure("unreadable") }
                state.newest = newest > 0 ? String(newest) : nil
                state.page = page
            } else {
                // On first use keep only the latest 10, not the whole archive.
                if newest > since { state.sinceID = String(newest) }
                state.page = nil
                state.newest = nil
            }
            entries.sort { $0.published > $1.published }
            return (FeedResult(id: source.id, error: nil, entries: entries), state)
        } catch let failure as Failure {
            state.retryAt = failure.retryAt
            if failure.code == "http_400", state.page != nil {
                // Expired continuation. Resume at the last fully committed ID.
                state.page = nil
                state.newest = nil
            }
            return fail(failure.code)
        } catch is DecodingError {
            return fail("unreadable")
        } catch is CancellationError {
            return fail("cancelled")
        } catch {
            switch (error as? URLError)?.code {
            case .timedOut: return fail("timeout")
            case .cancelled: return fail("cancelled")
            default: return fail("network")
            }
        }
    }

    private static func check(_ response: HTTPURLResponse) throws {
        switch response.statusCode {
        case 200:
            if response.expectedContentLength > maxBytes { throw Failure("too_large") }
        case 300..<400: throw Failure("redirect_blocked")
        case 401: throw Failure("x_token")
        case 402: throw Failure("x_credits")
        case 403: throw Failure("x_forbidden")
        case 404: throw Failure("x_not_found")
        case 429:
            let now = Date()
            let epoch = response.value(forHTTPHeaderField: "x-rate-limit-reset").flatMap(Double.init) ?? 0
            let retry = response.value(forHTTPHeaderField: "Retry-After").flatMap(Double.init) ?? 0
            let seconds = max(epoch - now.timeIntervalSince1970, retry)
            let delay = seconds.isFinite && seconds > 0 ? min(86_400, ceil(seconds)) : 900
            throw Failure("x_rate_limit", retryAt: now.addingTimeInterval(delay))
        default: throw Failure("http_\(response.statusCode)")
        }
    }

    private final class NoRedirect: NSObject, URLSessionTaskDelegate {
        func urlSession(_ session: URLSession, task: URLSessionTask,
                        willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest,
                        completionHandler: @escaping (URLRequest?) -> Void) {
            completionHandler(nil)
        }
    }

    private static func fetch(_ request: URLRequest) async throws -> (HTTPURLResponse, Data) {
        let config = URLSessionConfiguration.ephemeral
        config.urlCache = nil
        config.urlCredentialStorage = nil
        config.httpShouldSetCookies = false
        config.httpCookieStorage = nil
        config.timeoutIntervalForResource = 22
        let session = URLSession(configuration: config, delegate: NoRedirect(), delegateQueue: nil)
        defer { session.invalidateAndCancel() }
        let (stream, response) = try await session.bytes(for: request)
        guard let http = response as? HTTPURLResponse else { throw Failure("network") }
        try check(http)
        var data = Data()
        for try await byte in stream {
            guard data.count < maxBytes else { throw Failure("too_large") }
            data.append(byte)
        }
        return (http, data)
    }
}
