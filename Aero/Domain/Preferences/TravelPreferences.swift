import Foundation

public enum TravelUnits: String, CaseIterable, Codable, Sendable {
    case km
    case miles

    public var pillLabel: String {
        switch self {
        case .km: "Units: km"
        case .miles: "Units: mi"
        }
    }

    public func next() -> TravelUnits {
        switch self {
        case .km: .miles
        case .miles: .km
        }
    }
}

public enum TravelCurrency: String, CaseIterable, Codable, Sendable {
    case usd = "USD"
    case jpy = "JPY"
    case eur = "EUR"
    case gbp = "GBP"

    public var pillLabel: String {
        "Currency: \(rawValue)"
    }

    public func next() -> TravelCurrency {
        let all = Self.allCases
        guard let index = all.firstIndex(of: self) else { return .usd }
        return all[(index + 1) % all.count]
    }
}

/// Strongly typed toggle identifiers for extensible Privacy & Offline preference sections.
public enum AeroToggleKey: String, CaseIterable, Sendable {
    case stripExifGps
    case maskPnrs
    case biometricQrLock
    case autoCacheWifi
}

/// Local privacy, offline vault, and display preferences matching AERO Travel OS defaults.
public struct TravelPreferences: Equatable, Codable, Sendable {
    public var stripExifGpsOnShares: Bool
    public var maskPnrsForViewers: Bool
    public var biometricQrPassLock: Bool
    public var autoCacheMapsOnWifi: Bool
    public var themeMode: AeroThemeMode
    public var units: TravelUnits
    public var currency: TravelCurrency

    public init(
        stripExifGpsOnShares: Bool = true,
        maskPnrsForViewers: Bool = true,
        biometricQrPassLock: Bool = false,
        autoCacheMapsOnWifi: Bool = true,
        themeMode: AeroThemeMode = .system,
        units: TravelUnits = .km,
        currency: TravelCurrency = .usd
    ) {
        self.stripExifGpsOnShares = stripExifGpsOnShares
        self.maskPnrsForViewers = maskPnrsForViewers
        self.biometricQrPassLock = biometricQrPassLock
        self.autoCacheMapsOnWifi = autoCacheMapsOnWifi
        self.themeMode = themeMode
        self.units = units
        self.currency = currency
    }

    public var isDefaultSafe: Bool {
        stripExifGpsOnShares && maskPnrsForViewers
    }

    public func isEnabled(_ key: AeroToggleKey) -> Bool {
        switch key {
        case .stripExifGps: stripExifGpsOnShares
        case .maskPnrs: maskPnrsForViewers
        case .biometricQrLock: biometricQrPassLock
        case .autoCacheWifi: autoCacheMapsOnWifi
        }
    }

    public func withToggle(_ key: AeroToggleKey, enabled: Bool) -> TravelPreferences {
        var copy = self
        switch key {
        case .stripExifGps: copy.stripExifGpsOnShares = enabled
        case .maskPnrs: copy.maskPnrsForViewers = enabled
        case .biometricQrLock: copy.biometricQrPassLock = enabled
        case .autoCacheWifi: copy.autoCacheMapsOnWifi = enabled
        }
        return copy
    }
}

/// Live travel and storage metrics shown inside the Traveler Passport summary card.
public struct PassportStats: Equatable, Sendable {
    public let tripCount: Int?
    public let cityCount: Int?
    public let cachedMbLabel: String

    public init(
        tripCount: Int? = nil,
        cityCount: Int? = nil,
        cachedMbLabel: String = "0.0 MB"
    ) {
        self.tripCount = tripCount
        self.cityCount = cityCount
        self.cachedMbLabel = cachedMbLabel
    }
}

public protocol UserPreferencesStoring: Sendable {
    func loadPreferences() -> TravelPreferences
    func savePreferences(_ preferences: TravelPreferences)
}

public protocol OfflineCacheStatsProviding: Sendable {
    func currentCachedMbLabel() -> String
}

public struct FixedOfflineCacheStatsProvider: OfflineCacheStatsProviding {
    private let label: String

    public init(label: String = "0.0 MB") {
        self.label = label
    }

    public func currentCachedMbLabel() -> String {
        label
    }
}
