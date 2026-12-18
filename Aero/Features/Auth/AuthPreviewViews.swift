import SwiftUI

/// 0c. Skeleton Handoff shown while exchanging the Google ID token with aero-backend.
public struct SkeletonHandoffView: View {
    @Environment(\.aeroPalette) private var palette
    @Environment(\.aeroShapes) private var shapes

    private let backendHost: String
    private let onToggleTheme: () -> Void

    public init(
        backendHost: String,
        onToggleTheme: @escaping () -> Void
    ) {
        self.backendHost = backendHost
        self.onToggleTheme = onToggleTheme
    }

    public var body: some View {
        AeroScreenShell {
            AeroStatusTopBar(
                statusLabel: "EXCHANGING TOKEN",
                statusColor: palette.accent,
                onToggleTheme: onToggleTheme
            )

            AeroSectionHeader(
                eyebrow: "CONNECTING TO \(backendHost)",
                title: "Verifying Google session..."
            )

            AeroTicketSkeletonCard()
            AeroRowSkeletonCard()

            AeroGlassCard(cornerRadius: shapes.cardRadius) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("AERO Backend Handshake")
                        .font(.aeroTitleMedium)
                        .foregroundStyle(palette.primaryText)
                    Text("Exchanging your Google ID token for a 7-day AERO JWT. Render cold-starts may take a few seconds on first request.")
                        .font(.aeroBodySmall)
                        .foregroundStyle(palette.mutedText)
                }
                .padding(16)
            }
        }
        .accessibilityIdentifier("skeleton_handoff_screen")
    }
}

/// Guest Kyoto Demo preview reachable from "Explore Kyoto Demo (No Sign-In)" and Profile "← Trips".
public struct KyotoDemoPreviewView: View {
    @Environment(\.aeroPalette) private var palette
    @Environment(\.aeroShapes) private var shapes

    private let backButtonTitle: String
    private let onBack: () -> Void
    private let onToggleTheme: () -> Void

    public init(
        backButtonTitle: String = "Back to Sign In",
        onBack: @escaping () -> Void,
        onToggleTheme: @escaping () -> Void
    ) {
        self.backButtonTitle = backButtonTitle
        self.onBack = onBack
        self.onToggleTheme = onToggleTheme
    }

    public var body: some View {
        AeroScreenShell {
            AeroSecondaryButton(action: onBack) {
                Image(systemName: "arrow.left")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(palette.accent)
                Text(backButtonTitle)
                    .font(.system(.subheadline, design: .default, weight: .bold))
                    .foregroundStyle(palette.primaryText)
            }
            .accessibilityIdentifier("back_to_login_button")
        } content: {
            AeroStatusTopBar(
                statusLabel: "GUEST DEMO • READ-ONLY",
                statusColor: palette.accent,
                onToggleTheme: onToggleTheme
            )

            AeroSectionHeader(
                eyebrow: "35.01° N, 135.76° E • KYOTO",
                title: "Autumn in Kyoto & Osaka"
            )

            AeroTicketCard {
                HStack {
                    Text("Car 4 • Seats 12A–D")
                        .font(.aeroBodySmall)
                        .foregroundStyle(palette.mutedText)
                    Spacer()
                    Text("✓ OFFLINE QR READY")
                        .font(.aeroTelemetryMono)
                        .foregroundStyle(palette.success)
                }
            } bodyContent: {
                HStack {
                    Text("08:45 • RAIL PASS")
                        .font(.aeroTelemetryMono)
                        .foregroundStyle(palette.accent)
                    Spacer()
                    AeroTelemetryTag(text: "#JR-9482")
                }

                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("KIX")
                            .font(.aeroAirportCodeMono)
                            .foregroundStyle(palette.primaryText)
                        Text("Kansai T1")
                            .font(.aeroBodySmall)
                            .foregroundStyle(palette.mutedText)
                    }

                    VStack(spacing: 4) {
                        Image(systemName: "tram.fill")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(palette.accent)
                            .accessibilityHidden(true)
                        AeroDashedDivider()
                        Text("HARUKA #18 • 75M")
                            .font(.system(.caption2, design: .monospaced, weight: .bold))
                            .foregroundStyle(palette.mutedText)
                    }
                    .frame(maxWidth: .infinity)

                    VStack(alignment: .trailing, spacing: 2) {
                        Text("KYT")
                            .font(.aeroAirportCodeMono)
                            .foregroundStyle(palette.primaryText)
                        Text("Kyoto Stn")
                            .font(.aeroBodySmall)
                            .foregroundStyle(palette.mutedText)
                    }
                }
            }

            AeroGlassCard(cornerRadius: shapes.cardLargeRadius) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("10:30 • ARASHIYAMA")
                            .font(.aeroTelemetryMono)
                            .foregroundStyle(palette.success)
                        Spacer()
                        Text("21°C ☀")
                            .font(.aeroTelemetryMono)
                            .foregroundStyle(palette.mutedText)
                    }

                    Text("Sagano Bamboo Sanctuary")
                        .font(.aeroTitleMedium)
                        .foregroundStyle(palette.primaryText)

                    Text("North Gate entrance • Demo stop preview before full 5-tab workspace.")
                        .font(.aeroBodySmall)
                        .foregroundStyle(palette.mutedText)
                }
                .padding(16)
            }
        }
        .accessibilityIdentifier("kyoto_demo_preview")
    }
}

#Preview("Kyoto Demo - Dark") {
    AeroThemeContainer(themeMode: .dark) {
        KyotoDemoPreviewView(onBack: {}, onToggleTheme: {})
    }
}
