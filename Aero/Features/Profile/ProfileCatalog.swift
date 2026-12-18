import Foundation

/// Immutable toggle row descriptor driving reusable settings lists.
public struct AeroToggleDescriptor: Identifiable, Sendable {
    public let id: String
    public let key: AeroToggleKey
    public let title: String
    public let subtitle: String
    public let accessibilityId: String

    public init(
        key: AeroToggleKey,
        title: String,
        subtitle: String,
        accessibilityId: String
    ) {
        self.id = key.rawValue
        self.key = key
        self.title = title
        self.subtitle = subtitle
        self.accessibilityId = accessibilityId
    }
}

/// Declarative UI configuration for Traveler Profile & Settings derived from domain state.
public struct ProfileUIModel: Equatable, Sendable {
    public let avatarInitial: String
    public let avatarURL: URL?
    public let displayName: String
    public let email: String
    public let providerBadge: String
    public let metrics: [AeroPassportMetric]
    public let privacyBadge: String
    public let isDefaultSafe: Bool
    public let preferences: TravelPreferences
    public let cachedMbLabel: String
    public let syncLabel: String
    public let isSyncing: Bool
    public let syncSucceeded: Bool?
    public let syncBannerMessage: String?
}

public enum ProfileConfigCatalog {
    public static let privacyGuardToggles: [AeroToggleDescriptor] = [
        AeroToggleDescriptor(
            key: .stripExifGps,
            title: "Strip EXIF GPS on Shares",
            subtitle: "Removes coordinates from public albums",
            accessibilityId: "pref_toggle_strip_exif"
        ),
        AeroToggleDescriptor(
            key: .maskPnrs,
            title: "Mask PNRs for Viewers",
            subtitle: "Hides ticket confirmation codes",
            accessibilityId: "pref_toggle_mask_pnrs"
        ),
        AeroToggleDescriptor(
            key: .biometricQrLock,
            title: "Biometric QR Pass Lock",
            subtitle: "Protect offline boarding passes",
            accessibilityId: "pref_toggle_biometric_qr"
        )
    ]

    public static let offlineToggles: [AeroToggleDescriptor] = [
        AeroToggleDescriptor(
            key: .autoCacheWifi,
            title: "Auto-Cache Maps on Wi-Fi",
            subtitle: "Preload PMTiles & QR passes",
            accessibilityId: "pref_toggle_auto_cache"
        )
    ]

    public static let themeOptions: [AeroThemeMode] = [
        .system,
        .dark,
        .light
    ]

    public static func themeOptionLabel(_ mode: AeroThemeMode) -> String {
        switch mode {
        case .system: "System"
        case .dark: "Dark"
        case .light: "Light"
        }
    }
}

public func buildProfileUIModel(
    session: AuthSession,
    preferences: TravelPreferences,
    passportStats: PassportStats,
    isSyncing: Bool,
    syncSucceeded: Bool?,
    syncBannerMessage: String?
) -> ProfileUIModel {
    let trimmed = session.user.displayName.trimmingCharacters(in: .whitespacesAndNewlines)
    let initial = trimmed.first.map { String($0).uppercased() } ?? "A"

    let syncLabel: String = {
        if isSyncing { return "SYNCING..." }
        if syncSucceeded == false { return "RETRY SYNC" }
        if session.isGuestDemo { return "GUEST" }
        return "✓ SYNCED"
    }()

    let metrics: [AeroPassportMetric] = [
        AeroPassportMetric(
            id: "passport_metric_trips",
            value: passportStats.tripCount.map(String.init) ?? "—",
            label: "TRIPS"
        ),
        AeroPassportMetric(
            id: "passport_metric_cities",
            value: passportStats.cityCount.map(String.init) ?? "—",
            label: "CITIES"
        ),
        AeroPassportMetric(
            id: "passport_metric_cached",
            value: passportStats.cachedMbLabel,
            label: "CACHED"
        )
    ]

    let verifiedAvatarURL = AeroUser.verifiedHTTPSAvatarURL(from: session.user.avatarUrl)

    return ProfileUIModel(
        avatarInitial: initial,
        avatarURL: verifiedAvatarURL,
        displayName: session.user.displayName,
        email: session.user.email,
        providerBadge: session.provider.passportBadge,
        metrics: metrics,
        privacyBadge: preferences.isDefaultSafe ? "DEFAULT SAFE" : "CUSTOM",
        isDefaultSafe: preferences.isDefaultSafe,
        preferences: preferences,
        cachedMbLabel: passportStats.cachedMbLabel,
        syncLabel: syncLabel,
        isSyncing: isSyncing,
        syncSucceeded: syncSucceeded,
        syncBannerMessage: syncBannerMessage
    )
}
