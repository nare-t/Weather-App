import Foundation
import OSLog
import Security

enum WeatherAPIKey {
    private static var query: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: Bundle.main.bundleIdentifier ?? "AraratWeather",
            kSecAttrAccount as String: "OpenWeather"
        ]
    }

    static func configureForDevelopment() -> String? {
        #if DEBUG
        let key = ProcessInfo.processInfo.environment["OPENWEATHER_API_KEY"]?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let key, !key.isEmpty else { return nil }

        let logger = Logger(subsystem: "ArmWeather", category: "Configuration")
        let status = save(key)
        if status == errSecSuccess {
            logger.notice("OpenWeather key saved in Keychain.")
        } else {
            logger.error("OpenWeather key is available for this run but could not be saved in Keychain (OSStatus \(status)).")
        }
        return key
        #else
        return nil
        #endif
    }

    static func load() -> String? {
        var lookup = query
        lookup[kSecReturnData as String] = true
        lookup[kSecMatchLimit as String] = kSecMatchLimitOne

        var result: CFTypeRef?
        guard SecItemCopyMatching(lookup as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    private static func save(_ key: String) -> OSStatus {
        let data = Data(key.utf8)
        let values = [kSecValueData as String: data]
        let status = SecItemUpdate(query as CFDictionary, values as CFDictionary)
        guard status == errSecItemNotFound else { return status }

        var entry = query
        entry[kSecValueData as String] = data
        entry[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        return SecItemAdd(entry as CFDictionary, nil)
    }
}
