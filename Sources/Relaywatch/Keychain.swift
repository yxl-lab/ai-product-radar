import Foundation
import RelayCore
import Security

struct SocialKeychain: SocialSecrets {
    private func query(_ key: String) -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: "io.github.yxl-lab.Relaywatch.social",
         kSecAttrAccount as String: key,
         kSecAttrSynchronizable as String: false]
    }

    func exists(_ key: String) -> Bool {
        var lookup = query(key)
        lookup[kSecReturnAttributes as String] = true
        var result: CFTypeRef?
        return SecItemCopyMatching(lookup as CFDictionary, &result) == errSecSuccess
    }

    func read(_ key: String) throws -> String? {
        var lookup = query(key)
        lookup[kSecReturnData as String] = true
        var result: CFTypeRef?
        let status = SecItemCopyMatching(lookup as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let data = result as? Data,
              let value = String(data: data, encoding: .utf8) else { throw SocialError("keychain") }
        return value
    }

    func set(_ value: String?, for key: String) throws {
        var lookup = query(key)
        guard let value else {
            let status = SecItemDelete(lookup as CFDictionary)
            guard status == errSecSuccess || status == errSecItemNotFound else { throw SocialError("keychain") }
            return
        }
        let data = Data(value.utf8)
        var status = SecItemUpdate(lookup as CFDictionary, [kSecValueData as String: data] as CFDictionary)
        if status == errSecItemNotFound {
            lookup[kSecValueData as String] = data
            lookup[kSecAttrLabel as String] = "Relaywatch · " + (key == "x-api-bearer" ? "X API" : "RSS")
            status = SecItemAdd(lookup as CFDictionary, nil)
        }
        guard status == errSecSuccess else { throw SocialError("keychain") }
    }
}
