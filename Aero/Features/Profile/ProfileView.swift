import SwiftUI

/// 8. Traveler Passport & Settings screen rendered from reusable AERO components and data descriptors.
public struct ProfileView: View {
    @Environment(\.aeroPalette) private var palette
    @Environment(\.aeroShapes) private var shapes

    private let session: AuthSession
    private let preferences: TravelPreferences
    private let passportStats: PassportStats
    private let isVerifyingApi: Bool
    private let apiVerificationStatus: String?
    private let apiVerificationSucceeded: Bool?
    private let onNavigateBackToTrips: () -> Void
    private let onVerifyProtectedApi: () -> Void
    private let onDismissApiStatus: () -> Void
    private let onTogglePreference: (AeroToggleKey, Bool) -> Void
    private let onSelectThemeMode: (AeroThemeMode) -> Void
    private let onCycleUnits: () -> Void
    private let onCycleCurrency: () -> Void
    private let onSignOut: () -> Void

    public init(
        session: AuthSession,
        preferences: TravelPreferences,
        passportStats: PassportStats,
        isVerifyingApi: Bool,
        apiVerificationStatus: String?,
        apiVerificationSucceeded: Bool?,
        onNavigateBackToTrips: @escaping () -> Void,
        onVerifyProtectedApi: @escaping () -> Void,
        onDismissApiStatus: @escaping () -> Void,
        onTogglePreference: @escaping (AeroToggleKey, Bool) -> Void,
        onSelectThemeMode: @escaping (AeroThemeMode) -> Void,
        onCycleUnits: @escaping () -> Void,
        onCycleCurrency: @escaping () -> Void,
        onSignOut: @escaping () -> Void
    ) {
        self.session = session
        self.preferences = preferences
        self.passportStats = passportStats
        self.isVerifyingApi = isVerifyingApi
        self.apiVerificationStatus = apiVerificationStatus
        self.apiVerificationSucceeded = apiVerificationSucceeded
        self.onNavigateBackToTrips = onNavigateBackToTrips
        self.onVerifyProtectedApi = onVerifyProtectedApi
        self.onDismissApiStatus = onDismissApiStatus
        self.onTogglePreference = onTogglePreference
        self.onSelectThemeMode = onSelectThemeMode
        self.onCycleUnits = onCycleUnits
        self.onCycleCurrency = onCycleCurrency
        self.onSignOut = onSignOut
    }

    public var body: some View {
        let model = buildProfileUIModel(
            session: session,
            preferences: preferences,
            passportStats: passportStats,
            isSyncing: isVerifyingApi,
            syncSucceeded: apiVerificationSucceeded,
            syncBannerMessage: apiVerificationStatus
        )

        let syncColor: Color = {
            if model.isSyncing { return palette.accent }
            if model.syncSucceeded == false { return palette.error }
            return palette.success
        }()

        AeroScreenShell {
            AeroDestructiveOutlinedButton(
                label: "Sign Out of AERO",
                enabled: !model.isSyncing,
                action: onSignOut
            )
            .accessibilityIdentifier("sign_out_button")
        } content: {
            HStack {
                Spacer()
                AeroStatusPill(
                    label: "SYNCED • OFFLINE READY",
                    indicatorColor: palette.success
                )
                Spacer()
            }

            AeroNavigationHeader(
                backLabel: "← Trips",
                eyebrow: "TRAVELER PASSPORT",
                title: "Profile & Settings",
                statusLabel: model.syncLabel,
                statusColor: syncColor,
                onBackClick: onNavigateBackToTrips,
                onStatusClick: onVerifyProtectedApi
            )

            AeroPassportHeroCard(
                avatarInitial: model.avatarInitial,
                avatarURL: model.avatarURL,
                displayName: model.displayName,
                email: model.email,
                providerBadge: model.providerBadge,
                metrics: model.metrics
            )
            .accessibilityIdentifier("passport_hero_card")

            if let bannerMessage = model.syncBannerMessage {
                let statusColor: Color = {
                    switch model.syncSucceeded {
                    case true?: return palette.success
                    case false?: return palette.error
                    case nil: return palette.mutedText
                    }
                }()

                AeroGlassCard(
                    cornerRadius: shapes.cardRadius,
                    borderColor: statusColor.opacity(0.60),
                    onTap: onDismissApiStatus
                ) {
                    Text(bannerMessage)
                        .font(.aeroBodySmall)
                        .foregroundStyle(statusColor)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                }
                .accessibilityIdentifier("api_verification_banner")
            }

            AeroSettingSectionCard(
                title: "Privacy & Share Guard",
                trailingLabel: model.privacyBadge,
                trailingColor: model.isDefaultSafe ? palette.accent : palette.warning
            ) {
                ForEach(ProfileConfigCatalog.privacyGuardToggles) { descriptor in
                    AeroTogglePreferenceRow(
                        title: descriptor.title,
                        subtitle: descriptor.subtitle,
                        isOn: model.preferences.isEnabled(descriptor.key),
                        onToggle: { checked in
                            onTogglePreference(descriptor.key, checked)
                        }
                    )
                    .accessibilityIdentifier(descriptor.accessibilityId)
                }
            }

            AeroSettingSectionCard(
                title: "Offline & Preferences",
                trailingLabel: model.cachedMbLabel,
                trailingColor: palette.success
            ) {
                ForEach(ProfileConfigCatalog.offlineToggles) { descriptor in
                    AeroTogglePreferenceRow(
                        title: descriptor.title,
                        subtitle: descriptor.subtitle,
                        isOn: model.preferences.isEnabled(descriptor.key),
                        onToggle: { checked in
                            onTogglePreference(descriptor.key, checked)
                        }
                    )
                    .accessibilityIdentifier(descriptor.accessibilityId)
                }

                AeroSegmentedSelector(
                    options: ProfileConfigCatalog.themeOptions,
                    selectedOption: model.preferences.themeMode,
                    labelFor: ProfileConfigCatalog.themeOptionLabel,
                    onSelect: onSelectThemeMode
                )
                .accessibilityIdentifier("theme_segmented_selector")

                HStack(spacing: 10) {
                    AeroCompactPreferencePill(
                        label: model.preferences.units.pillLabel,
                        action: onCycleUnits
                    )
                    .accessibilityIdentifier("pref_units_pill")

                    AeroCompactPreferencePill(
                        label: model.preferences.currency.pillLabel,
                        action: onCycleCurrency
                    )
                    .accessibilityIdentifier("pref_currency_pill")
                }
            }
        }
        .accessibilityIdentifier("profile_screen")
    }
}

#Preview("Profile - Midnight Horizon (Dark)") {
    AeroThemeContainer(themeMode: .dark) {
        ProfileView(
            session: AuthSession(
                user: AeroUser(id: "u1", displayName: "Sarah Lin", email: "sarah.lin@gmail.com"),
                provider: .google,
                accessToken: "jwt"
            ),
            preferences: TravelPreferences(),
            passportStats: PassportStats(tripCount: 3, cityCount: 12, cachedMbLabel: "48.2 MB"),
            isVerifyingApi: false,
            apiVerificationStatus: nil,
            apiVerificationSucceeded: nil,
            onNavigateBackToTrips: {},
            onVerifyProtectedApi: {},
            onDismissApiStatus: {},
            onTogglePreference: { _, _ in },
            onSelectThemeMode: { _ in },
            onCycleUnits: {},
            onCycleCurrency: {},
            onSignOut: {}
        )
    }
}

#Preview("Profile - Solar Alabaster (Light)") {
    AeroThemeContainer(themeMode: .light) {
        ProfileView(
            session: AuthSession(
                user: AeroUser(id: "u1", displayName: "Sarah Lin", email: "sarah.lin@gmail.com"),
                provider: .google,
                accessToken: "jwt"
            ),
            preferences: TravelPreferences(),
            passportStats: PassportStats(tripCount: 3, cityCount: 12, cachedMbLabel: "48.2 MB"),
            isVerifyingApi: false,
            apiVerificationStatus: nil,
            apiVerificationSucceeded: nil,
            onNavigateBackToTrips: {},
            onVerifyProtectedApi: {},
            onDismissApiStatus: {},
            onTogglePreference: { _, _ in },
            onSelectThemeMode: { _ in },
            onCycleUnits: {},
            onCycleCurrency: {},
            onSignOut: {}
        )
    }
}
