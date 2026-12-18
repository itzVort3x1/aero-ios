import Foundation
import Security

/// Outcome of reading an entry from secure storage without silently destroying locked items.
public enum KeychainReadResult: Equatable, Sendable {
    case found(Data)
    case notFound
    case interactionNotAllowed
    case failure(OSStatus)
}

/// Narrow storage abstraction enabling deterministic unit tests alongside real iOS Keychain persistence.
public protocol KeychainItemStoring: Sendable {
    func readData(service: String, account: String) -> KeychainReadResult
    func saveData(_ data: Data, service: String, account: String) -> Bool
    func deleteData(service: String, account: String)
}

/// Production iOS Keychain backend using Data Protection Keychain and `WhenUnlockedThisDeviceOnly`.
public struct SecurityKeychainStorage: KeychainItemStoring {
    public init() {}

    public func readData(service: String, account: String) -> KeychainReadResult {
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: account,
            kSecUseDataProtectionKeychain: true,
            kSecReturnData: true,
            kSecMatchLimit: kSecMatchLimitOne
        ]

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)

        switch status {
        case errSecSuccess:
            guard let data = item as? Data else {
                return .notFound
            }
            return .found(data)
        case errSecItemNotFound:
            return .notFound
        case errSecInteractionNotAllowed:
            return .interactionNotAllowed
        default:
            AeroLogger.security.error("Keychain read failed with status \(status, privacy: .public)")
            return .failure(status)
        }
    }

    public func saveData(_ data: Data, service: String, account: String) -> Bool {
        let baseQuery: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: account,
            kSecUseDataProtectionKeychain: true
        ]

        let attributesToUpdate: [CFString: Any] = [
            kSecValueData: data,
            kSecAttrAccessible: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]

        let updateStatus = SecItemUpdate(baseQuery as CFDictionary, attributesToUpdate as CFDictionary)
        if updateStatus == errSecSuccess {
            return true
        }

        if updateStatus == errSecItemNotFound {
            var addQuery = baseQuery
            addQuery[kSecValueData] = data
            addQuery[kSecAttrAccessible] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
            let addStatus = SecItemAdd(addQuery as CFDictionary, nil)
            if addStatus == errSecSuccess {
                return true
            }
            AeroLogger.security.error("Keychain add failed with status \(addStatus, privacy: .public)")
            return false
        }

        AeroLogger.security.error("Keychain update failed with status \(updateStatus, privacy: .public)")
        return false
    }

    public func deleteData(service: String, account: String) {
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: account,
            kSecUseDataProtectionKeychain: true
        ]
        SecItemDelete(query as CFDictionary)
    }
}

/// Hardware-backed Keychain session store for the active AERO session and 7-day JWT.
/// - Excludes tokens from iCloud/Finder backups (`WhenUnlockedThisDeviceOnly`).
/// - Clears orphaned Keychain items after a fresh app install/reinstall.
/// - Preserves encrypted ciphertext if Keychain is temporarily locked (`errSecInteractionNotAllowed`).
public actor KeychainSessionStore: SessionStoring {
    public static let defaultService = "com.aero.travel.session"
    public static let defaultAccount = "aero_auth_session_v1"
    private static let installSeededKey = "aero_keychain_install_seeded_v1"

    private let storage: any KeychainItemStoring
    private let service: String
    private let account: String
    private let userDefaults: UserDefaults?
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    public init(
        storage: any KeychainItemStoring = SecurityKeychainStorage(),
        service: String = KeychainSessionStore.defaultService,
        account: String = KeychainSessionStore.defaultAccount,
        userDefaults: UserDefaults? = .standard
    ) {
        self.storage = storage
        self.service = service
        self.account = account
        self.userDefaults = userDefaults

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .millisecondsSince1970
        self.encoder = encoder

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .millisecondsSince1970
        self.decoder = decoder
    }

    public func loadSession() async -> AuthSession? {
        purgeOrphanedKeychainIfFreshInstall()

        switch storage.readData(service: service, account: account) {
        case let .found(data):
            do {
                return try decoder.decode(AuthSession.self, from: data)
            } catch {
                // Corrupt or tampered Keychain payload is wiped immediately.
                AeroLogger.security.warning("Corrupt session payload detected in Keychain; clearing entry")
                storage.deleteData(service: service, account: account)
                return nil
            }
        case .interactionNotAllowed:
            // Preserve stored session while the device is locked.
            AeroLogger.security.info("Keychain unavailable while device locked; preserving stored session")
            return nil
        case .notFound, .failure:
            return nil
        }
    }

    public func saveSession(_ session: AuthSession) async {
        markInstallSeeded()
        do {
            let data = try encoder.encode(session)
            _ = storage.saveData(data, service: service, account: account)
        } catch {
            AeroLogger.security.error("Failed to encode session for Keychain persistence")
        }
    }

    public func clearSession() async {
        storage.deleteData(service: service, account: account)
    }

    private func purgeOrphanedKeychainIfFreshInstall() {
        guard let userDefaults else { return }
        if !userDefaults.bool(forKey: Self.installSeededKey) {
            storage.deleteData(service: service, account: account)
            userDefaults.set(true, forKey: Self.installSeededKey)
        }
    }

    private func markInstallSeeded() {
        userDefaults?.set(true, forKey: Self.installSeededKey)
    }
}
