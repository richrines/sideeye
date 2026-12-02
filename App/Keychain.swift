import Foundation
import FocusCore
import Security

enum Keychain {
    private static let service = "energy.experimental.sideeye"
    static func key(for provider: InferenceProvider) -> String? {
        let variable = provider == .nito ? "NITO_API_KEY" : "OPENROUTER_API_KEY"
        if let env = ProcessInfo.processInfo.environment[variable], !env.isEmpty { return provider.acceptsKey(env) ? env : nil }
        var item: CFTypeRef?
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: provider.rawValue.lowercased(),
            kSecReturnData as String: true,
        ]
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess, let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func save(_ key: String, for provider: InferenceProvider) {
        let base: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: provider.rawValue.lowercased(),
        ]
        SecItemDelete(base as CFDictionary)
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        var add = base
        add[kSecValueData as String] = Data(trimmed.utf8)
        SecItemAdd(add as CFDictionary, nil)
    }
}
