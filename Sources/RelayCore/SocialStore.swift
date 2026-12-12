import Foundation

/// The macOS client implements this with non-synchronizing Keychain items.
public protocol SocialSecrets: Sendable {
    func read(_ key: String) throws -> String?
    func set(_ value: String?, for key: String) throws
    func exists(_ key: String) -> Bool
}

public struct SocialBatch: Encodable, Sendable {
    public var items: [FeedResult] = []
    public var cursors: [String: XCursor] = [:]
    public var partial: Bool = false
}

public struct SocialStore: Sendable {
    public private(set) var accounts = [SocialAccount]()
    public private(set) var unreadable = false
    private let location: URL?
    private let secrets: any SocialSecrets
    private static let tokenKey = "x-api-bearer"

    public init(location: URL?, secrets: any SocialSecrets) {
        self.location = location
        self.secrets = secrets
        guard let location, FileManager.default.fileExists(atPath: location.path) else { return }
        do {
            let saved = try JSONDecoder().decode([SocialAccount].self, from: Data(contentsOf: location))
            guard Set(saved.map(\.id)).count == saved.count, saved.allSatisfy({ account in
                account.id.hasPrefix("social-") && UUID(uuidString: String(account.id.dropFirst(7))) != nil &&
                Collector.sources.contains { $0.product == account.product } &&
                ["wechat", "x", "xfeed"].contains(account.kind)
            }) else { throw SocialError("storage") }
            accounts = saved
        } catch { unreadable = true }
    }

    public var connected: Bool { location != nil && secrets.exists(Self.tokenKey) }
    public func setBearer(_ raw: String?) throws {
        guard location != nil else { throw SocialError("storage") }
        let token = raw?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let token, !(1...4096).contains(token.utf8.count) || !token.utf8.allSatisfy({ (33...126).contains($0) }) {
            throw SocialError("x_token")
        }
        try secrets.set(token, for: Self.tokenKey)
    }

    private mutating func commit(_ changed: [SocialAccount]) throws {
        guard !unreadable else { throw SocialError("storage") }
        if let location {
            do {
                try FileManager.default.createDirectory(at: location.deletingLastPathComponent(),
                    withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
                try JSONEncoder().encode(changed).write(to: location, options: .atomic)
            } catch { throw SocialError("storage") }
        }
        accounts = changed
    }

    @discardableResult
    public mutating func add(product: String, kind: String, label: String, handle: String = "",
                             url: String = "", match: Bool = false) throws -> SocialAccount {
        guard !unreadable else { throw SocialError("storage") }
        let account = try SocialAccount(product: product, kind: kind, label: label,
                                        handle: handle, url: url, match: match)
        guard !accounts.contains(where: { $0.fingerprint == account.fingerprint }) else {
            throw SocialError("duplicate")
        }
        if kind == "x" && !connected { throw SocialError("x_token") }
        let custom = kind != "x" && account.preset == nil
        if custom {
            guard location != nil else { throw SocialError("storage") }
            try secrets.set(url, for: account.id)
        }
        do { try commit(accounts + [account]) }
        catch {
            if custom { try? secrets.set(nil, for: account.id) }
            throw error
        }
        return account
    }

    public mutating func remove(id: String) throws {
        guard let account = accounts.first(where: { $0.id == id }) else { throw SocialError("invalid") }
        let original = accounts
        try commit(accounts.filter { $0.id != id })
        if account.kind != "x" && account.preset == nil {
            do { try secrets.set(nil, for: id) }
            catch {
                try commit(original)
                throw error
            }
        }
    }

    /// Limit concurrent connections. Official API accounts share one read of the
    /// bearer token. Never give the token to the generic RSS downloader.
    public func refresh(ids: [String], cursors: [String: XCursor]) async -> SocialBatch {
        let requested = Set(ids)
        let selected = accounts.filter { requested.contains($0.id) }
        var batch = SocialBatch()
        guard !selected.isEmpty else { return batch }
        var bearer: String?
        var xError = "x_token"
        if selected.contains(where: { $0.kind == "x" }) {
            do { bearer = try secrets.read(Self.tokenKey) }
            catch { xError = "keychain" }
        }
        typealias Output = (FeedResult, XCursor?)
        await withTaskGroup(of: Output.self) { group in
            var waiting = selected.makeIterator()
            func enqueue() {
                guard let account = waiting.next() else { return }
                group.addTask { [bearer, xError] in
                    if account.kind == "x" {
                        guard let bearer else { return (account.failure(xError), nil) }
                        let update = await XClient.refresh(source: account.source, handle: account.handle,
                            bearer: bearer, cursor: cursors[account.id] ?? XCursor())
                        return (account.filtered(update.result), update.cursor)
                    }
                    do {
                        guard let address = try account.presetURL ?? secrets.read(account.id) else {
                            return (account.failure("missing_url"), nil)
                        }
                        return (await account.refreshRSS(address), nil)
                    } catch { return (account.failure("keychain"), nil) }
                }
            }
            for _ in 0..<3 { enqueue() }
            for await (result, cursor) in group {
                batch.items.append(result)
                if let cursor { batch.cursors[result.id] = cursor }
                enqueue()
            }
        }
        // Tie-break deterministically when the API and RSS both include a post.
        let order = selected.sorted { $0.kind != "x" && $1.kind == "x" }.map(\.id)
        batch.items.sort { (order.firstIndex(of: $0.id) ?? 0) < (order.firstIndex(of: $1.id) ?? 0) }
        return batch
    }
}
