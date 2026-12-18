import Foundation

/// Persists non-sensitive UX, offline vault, and Share Guard settings in UserDefaults.
/// Auth tokens and secrets never enter this store; they remain isolated inside KeychainSessionStore.
public final class UserDefaultsPreferencesRepository: UserPreferencesStoring, @unchecked Sendable {
    private enum Keys {
        static let stripExif = "aero.pref.strip_exif_gps_on_shares"
        static let maskPnrs = "aero.pref.mask_pnrs_for_viewers"
        static let biometricQrLock = "aero.pref.biometric_qr_pass_lock"
        static let autoCacheWifi = "aero.pref.auto_cache_maps_on_wifi"
        static let themeMode = "aero.pref.theme_mode"
        static let units = "aero.pref.units"
        static let currency = "aero.pref.currency"
    }

    private let defaults: UserDefaults
    private let lock = NSLock()

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public func loadPreferences() -> TravelPreferences {
        lock.lock()
        defer { lock.unlock() }

        let fallback = TravelPreferences()
        return TravelPreferences(
            stripExifGpsOnShares: defaults.object(forKey: Keys.stripExif) as? Bool ?? fallback.stripExifGpsOnShares,
            maskPnrsForViewers: defaults.object(forKey: Keys.maskPnrs) as? Bool ?? fallback.maskPnrsForViewers,
            biometricQrPassLock: defaults.object(forKey: Keys.biometricQrLock) as? Bool ?? fallback.biometricQrPassLock,
            autoCacheMapsOnWifi: defaults.object(forKey: Keys.autoCacheWifi) as? Bool ?? fallback.autoCacheMapsOnWifi,
            themeMode: (defaults.string(forKey: Keys.themeMode)).flatMap(AeroThemeMode.init(rawValue:)) ?? fallback.themeMode,
            units: (defaults.string(forKey: Keys.units)).flatMap(TravelUnits.init(rawValue:)) ?? fallback.units,
            currency: (defaults.string(forKey: Keys.currency)).flatMap(TravelCurrency.init(rawValue:)) ?? fallback.currency
        )
    }

    public func savePreferences(_ preferences: TravelPreferences) {
        lock.lock()
        defer { lock.unlock() }

        defaults.set(preferences.stripExifGpsOnShares, forKey: Keys.stripExif)
        defaults.set(preferences.maskPnrsForViewers, forKey: Keys.maskPnrs)
        defaults.set(preferences.biometricQrPassLock, forKey: Keys.biometricQrLock)
        defaults.set(preferences.autoCacheMapsOnWifi, forKey: Keys.autoCacheWifi)
        defaults.set(preferences.themeMode.rawValue, forKey: Keys.themeMode)
        defaults.set(preferences.units.rawValue, forKey: Keys.units)
        defaults.set(preferences.currency.rawValue, forKey: Keys.currency)
    }
}

/// Measures locally cached offline map/pass bundle storage inside the app sandbox
/// without invoking restricted volume-level disk space APIs.
public struct SandboxOfflineCacheStatsProvider: OfflineCacheStatsProviding {
    private static let offlineDirectoryName = "aero_offline"
    private let fileManager: FileManager

    public init(fileManager: FileManager = .default) {
        self.fileManager = fileManager
    }

    public func currentCachedMbLabel() -> String {
        var totalBytes: Int64 = 0

        if let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first {
            let offlineDir = appSupport.appendingPathComponent(Self.offlineDirectoryName, isDirectory: true)
            totalBytes += directorySizeBytes(at: offlineDir)
        }

        if let cachesDir = fileManager.urls(for: .cachesDirectory, in: .userDomainMask).first {
            let aeroCaches = cachesDir.appendingPathComponent(Self.offlineDirectoryName, isDirectory: true)
            totalBytes += directorySizeBytes(at: aeroCaches)
        }

        let megabytes = Double(totalBytes) / (1024.0 * 1024.0)
        return String(format: "%.1f MB", locale: Locale(identifier: "en_US_POSIX"), megabytes)
    }

    private func directorySizeBytes(at url: URL) -> Int64 {
        guard fileManager.fileExists(atPath: url.path) else { return 0 }
        guard let enumerator = fileManager.enumerator(
            at: url,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles]
        ) else {
            return 0
        }

        var sum: Int64 = 0
        for case let fileURL as URL in enumerator {
            guard let attrs = try? fileManager.attributesOfItem(atPath: fileURL.path),
                  let fileType = attrs[.type] as? FileAttributeType,
                  fileType == .typeRegular,
                  let size = attrs[.size] as? NSNumber
            else {
                continue
            }
            sum += size.int64Value
        }
        return sum
    }
}
