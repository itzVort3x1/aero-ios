import SwiftUI

/// 0. First-Time Login screen composed from reusable AERO Travel OS primitives.
public struct LoginView: View {
    @Environment(\.aeroPalette) private var palette
    @Environment(\.aeroSpacing) private var spacing

    private let isSubmittingGoogle: Bool
    private let errorMessage: String?
    private let pillars: [AeroValuePillar]
    private let onDismissError: () -> Void
    private let onContinueWithGoogle: () -> Void
    private let onExploreKyotoDemo: () -> Void
    private let onToggleTheme: () -> Void

    public init(
        isSubmittingGoogle: Bool,
        errorMessage: String? = nil,
        pillars: [AeroValuePillar] = LoginPillarCatalog.defaultPillars,
        onDismissError: @escaping () -> Void = {},
        onContinueWithGoogle: @escaping () -> Void,
        onExploreKyotoDemo: @escaping () -> Void,
        onToggleTheme: @escaping () -> Void
    ) {
        self.isSubmittingGoogle = isSubmittingGoogle
        self.errorMessage = errorMessage
        self.pillars = pillars
        self.onDismissError = onDismissError
        self.onContinueWithGoogle = onContinueWithGoogle
        self.onExploreKyotoDemo = onExploreKyotoDemo
        self.onToggleTheme = onToggleTheme
    }

    public var body: some View {
        AeroScreenShell {
            LoginActionDock(
                isSubmittingGoogle: isSubmittingGoogle,
                errorMessage: errorMessage,
                onDismissError: onDismissError,
                onContinueWithGoogle: onContinueWithGoogle,
                onExploreKyotoDemo: onExploreKyotoDemo
            )
        } content: {
            AeroStatusTopBar(
                statusLabel: "SYNCED • OFFLINE READY",
                statusColor: palette.success,
                onToggleTheme: onToggleTheme
            )

            AeroHeroCard(
                badgeLabel: "AERO // TRAVEL OS",
                trailingTag: "v1.0 NATIVE",
                headline: "Plan in 30s.\nTravel offline.",
                subtitle: "Bring your own Claude or ChatGPT, carry maps & passes offline, and keep the story."
            )

            VStack(spacing: spacing.sm) {
                ForEach(pillars) { pillar in
                    AeroFeatureRowCard(
                        systemImage: pillar.systemImage,
                        iconTint: pillar.tintRole.color(in: palette),
                        title: pillar.title,
                        subtitle: pillar.subtitle
                    )
                }
            }
        }
        .accessibilityIdentifier("login_screen")
    }
}

private struct LoginActionDock: View {
    @Environment(\.aeroPalette) private var palette

    let isSubmittingGoogle: Bool
    let errorMessage: String?
    let onDismissError: () -> Void
    let onContinueWithGoogle: () -> Void
    let onExploreKyotoDemo: () -> Void

    var body: some View {
        if let errorMessage {
            AeroGlassCard(
                borderColor: palette.error.opacity(0.70),
                onTap: onDismissError
            ) {
                HStack(alignment: .center, spacing: 10) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(palette.error)
                        .accessibilityHidden(true)

                    Text(errorMessage)
                        .font(.aeroBodySmall)
                        .foregroundStyle(palette.error)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
            }
            .accessibilityIdentifier("login_error_banner")
            .accessibilityHint("Double tap to dismiss")
        }

        AeroGradientButton(
            isLoading: isSubmittingGoogle,
            action: onContinueWithGoogle
        ) {
            GoogleBadge()
            Text("Continue with Google")
                .font(.aeroLabelLarge)
                .foregroundStyle(palette.ctaText)
        }
        .accessibilityIdentifier("google_login_button")

        AeroSecondaryButton(
            enabled: !isSubmittingGoogle,
            action: onExploreKyotoDemo
        ) {
            Text("Explore Kyoto Demo (No Sign-In)")
                .font(.system(.footnote, design: .default, weight: .bold))
                .foregroundStyle(palette.primaryText)
            Text("→")
                .font(.system(.subheadline, design: .default, weight: .bold))
                .foregroundStyle(palette.accent)
        }
        .accessibilityIdentifier("kyoto_demo_button")

        Text("Only your name & email are used • Syncs across devices")
            .font(.aeroLabelSmall)
            .foregroundStyle(palette.mutedText)
            .multilineTextAlignment(.center)
            .padding(.top, 2)
    }
}

private struct GoogleBadge: View {
    var body: some View {
        Text("G")
            .font(.system(size: 13, weight: .black, design: .default))
            .foregroundStyle(Color(hex: 0x0F172A))
            .frame(width: 22, height: 22)
            .background(Color.white, in: Circle())
            .accessibilityHidden(true)
    }
}

#Preview("Login - Midnight Horizon (Dark)") {
    AeroThemeContainer(themeMode: .dark) {
        LoginView(
            isSubmittingGoogle: false,
            onContinueWithGoogle: {},
            onExploreKyotoDemo: {},
            onToggleTheme: {}
        )
    }
}

#Preview("Login - Solar Alabaster (Light)") {
    AeroThemeContainer(themeMode: .light) {
        LoginView(
            isSubmittingGoogle: false,
            onContinueWithGoogle: {},
            onExploreKyotoDemo: {},
            onToggleTheme: {}
        )
    }
}
