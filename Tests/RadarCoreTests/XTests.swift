import Foundation
@_spi(Testing) import RadarCore

/// Synthetic responses only. No keys, live X calls, or billable reads in CI.
enum XTests {
    static func run() async {
        let source = Collector.sources.first { $0.id == "codex-app" }!
        let bearer = "mock-only%2Fcredential"
        let account = #"{"data":{"username":"Example","id":"123456"}} "#
        let empty = #"{"meta":{"result_count":0}}"#
        func query(_ request: URLRequest) -> [String:String] {
            let pairs = URLComponents(url: request.url!, resolvingAgainstBaseURL: false)?.queryItems ?? []
            return Dictionary(uniqueKeysWithValues: pairs.map { ($0.name, $0.value ?? "") })
        }
        func reply(_ req: URLRequest, _ body: String, _ status: Int = 200, _ headers: [String:String] = [:])
            -> (HTTPURLResponse, Data) {
            let url = req.url!
            precondition(url.scheme == "https" && url.host == "api.x.com" && url.port == nil)
            precondition(!url.absoluteString.contains("mock-only") && req.httpMethod == "GET")
            precondition(req.value(forHTTPHeaderField: "Authorization") == "Bearer " + bearer)
            return (HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: headers)!,
                    Data(body.utf8))
        }
        func post(_ id: String) -> String {
            #"{"id":"\#(id)","text":"New SDK","created_at":"2026-01-02T01:02:03.050Z"}"#
        }
        let first = await XClient.refresh(source: source, handle: "@Example", bearer: bearer) { request in
            if request.url!.path == "/2/users/by/username/Example" { return reply(request, account) }
            precondition(request.url!.path == "/2/users/123456/tweets")
            let items = query(request)
            precondition(items["since_id"] == nil && items["max_results"] == "10")
            precondition(items["exclude"] == "replies,retweets" && items["tweet.fields"]?.contains("created_at") == true)
            return reply(request, """
                {"data":[\(post("100")),\(post("99")),\(post("100"))],"meta":{"result_count":3,"next_token":"archive"}}
                """)
        }
        precondition(first.cursor.userID == "123456" && first.cursor.sinceID == "100")
        precondition(first.result.error == nil && first.result.entries.count == 2)
        let item = first.result.entries[0]
        precondition(item.id == XClient.entryID(product: source.product, postID: "100"))
        precondition(item.lens == "t" && item.author == "@Example" && item.sourceID == source.id)
        precondition(item.url == "https://x.com/Example/status/100" && item.published == "2026-01-02T01:02:03Z")

        let more = await XClient.refresh(source: source, handle: "example", bearer: bearer, cursor: first.cursor) { req in
            let params = query(req)
            precondition(params["since_id"] == "100" && params["pagination_token"] == nil && params["max_results"] == "20")
            return reply(req, """
                {"data":[\(post("120")),\(post("100"))],"meta":{"result_count":2,"next_token":"abc"}}
                """)
        }
        precondition(more.result.entries.count == 1 && more.cursor.sinceID == "100")
        let saved = try! JSONEncoder().encode(more.cursor)
        precondition(!String(decoding: saved, as: UTF8.self).contains("mock-only"))
        let restored = try! JSONDecoder().decode(XCursor.self, from: saved)
        let last = await XClient.refresh(source: source, handle: "Example", bearer: bearer, cursor: restored) { req in
            precondition(query(req)["pagination_token"] == "abc" && query(req)["since_id"] == "100")
            return reply(req, """
                {"data":[\(post("102"))],"meta":{"result_count":1}}
                """)
        }
        precondition(last.cursor.sinceID == "120")
        let unchanged = await XClient.refresh(source: source, handle: "Example", bearer: bearer, cursor: last.cursor) { req in
            precondition(query(req)["since_id"] == "120" && query(req)["pagination_token"] == nil)
            return reply(req, empty)
        }
        precondition(unchanged.result.entries.isEmpty && unchanged.result.error == nil && unchanged.cursor.sinceID == "120")
        let limited = await XClient.refresh(source: source, handle: "Example", bearer: bearer, cursor: first.cursor) { req in
            reply(req, "not JSON", 429, ["x-rate-limit-reset": String(Int(Date().timeIntervalSince1970 + 500))])
        }
        precondition(limited.result.error == "x_rate_limit" && limited.cursor.retryAt!.timeIntervalSinceNow > 490)
        let waiting = await XClient.refresh(source: source, handle: "Example", bearer: bearer, cursor: limited.cursor) { _ in
            preconditionFailure("Rate-limited source should not call X")
        }
        precondition(waiting.result.error == "x_rate_limit" && waiting.cursor.sinceID == "100")
        for (status, expected) in [(301,"redirect_blocked"),(401,"x_token"),(402,"x_credits"),
                                   (403,"x_forbidden"),(404,"x_not_found"),(503,"http_503")] {
            let error = await XClient.refresh(source: source, handle: "Example", bearer: bearer, cursor: first.cursor) { req in
                reply(req, "private server error", status)
            }
            precondition(error.result.error == expected && error.cursor.sinceID == "100")
        }
        for body in ["{}", "no json", #"{"meta":{"result_count":1}}"#,
                     #"{"meta":{"result_count":0},"errors":[{}]}"#,
                     "{\"data\":[\(post("abc"))],\"meta\":{\"result_count\":1}}"] {
            let unreadable = await XClient.refresh(source: source, handle: "Example", bearer: bearer, cursor: first.cursor) {
                reply($0, body)
            }
            precondition(unreadable.result.error == "unreadable" && unreadable.cursor.sinceID == "100")
        }
        let oversized = await XClient.refresh(source: source, handle: "Example", bearer: bearer, cursor: first.cursor) {
            reply($0, empty, 200, ["Content-Length":"3000000"])
        }
        precondition(oversized.result.error == "too_large")
        let missing = await XClient.refresh(source: source, handle: "Other", bearer: bearer, cursor: first.cursor) { req in
            precondition(req.url!.path == "/2/users/by/username/Other")
            return reply(req, #"{"errors":[{"type":"https://api.x.com/2/problems/resource-not-found"}]}"#)
        }
        precondition(missing.result.error == "x_not_found" && missing.cursor.userID == nil)
        for (name, key, error) in [("@@a",bearer,"x_handle"), ("x/..",bearer,"x_handle"), ("中文",bearer,"x_handle"),
                                   ("1234567890123456",bearer,"x_handle"), ("x","bad\ntoken","x_token"), ("x","","x_token")] {
            let invalid = await XClient.refresh(source: source, handle: name, bearer: key) { _ in
                preconditionFailure("Bad credentials or handles should not call X")
            }
            precondition(invalid.result.error == error)
        }
        let otherFields = await XClient.refresh(source: source, handle: "Example", bearer: bearer, cursor: first.cursor) { req in
            if query(req)["tweet.fields"] != nil { return reply(req, "", 400) }
            precondition(query(req)["post.fields"] == "created_at,note_post")
            return reply(req, """
                {"data":[{"text":"Short","id":"201","created_at":"2026-02-03T10:00:00Z","note_post":{"text":"Full long post"}}],"meta":{"result_count":1}}
                """)
        }
        precondition(otherFields.result.entries.first?.title == "Full long post" && otherFields.cursor.sinceID == "201")
        print("X timeline and cursor tests passed")
    }
}
