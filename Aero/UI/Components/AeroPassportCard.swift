import SwiftUI

/// Key-value telemetry stat item displayed along the bottom strip of passport/recap hero cards.
public struct AeroPassportMetric: Equatable, Identifiable, Sendable {
    public let id: String
    public let value: String
    public let label: String

    public init(id: String? = nil, value: String, label: String) {
        self.id = id ?? label
        self.value = value
        self.label = label
    }
}

/// Signature gradient Traveler Passport card displaying identity, verification pill, and metrics strip.
public struct AeroPassportHeroCard: View {
    @Environment(\.aeroPalette) private var palette
    @Environment(\.aeroShapes) private var shapes

    private let avatarInitial: String
    private let avatarURL: URL?
    private let displayName: String
    private let email: String
    private let providerBadge: String
    private let metrics: [AeroPassportMetric]

    public init(
        avatarInitial: String,
        avatarURL: URL? = nil,
        displayName: String,
        email: String,
        providerBadge: String,
        metrics: [AeroPassportMetric]
    ) {
        self.avatarInitial = avatarInitial
        self.avatarURL = avatarURL
        self.displayName = displayName
        self.email = email
        self.providerBadge = providerBadge
        self.metrics = metrics
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: shapes.heroRadius, style: .continuous)

        ZStack {
            LinearGradient(
                colors: palette.heroGradientStops,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            FlightArcBackdrop()

            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .center, spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                            .fill(Color.white.opacity(0.20))

                        Text(avatarInitial)
                            .font(.system(.headline, design: .default, weight: .black))
                            .foregroundStyle(Color.white)

                        if let avatarURL {
                            AsyncImage(url: avatarURL) { phase in
                                if case let .success(image) = phase {
                                    image
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 48, height: 48)
                                        .transition(.opacity)
                                }
                            }
                        }
                    }
                    .frame(width: 48, height: 48)
                    .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                            .stroke(Color.white.opacity(0.30), lineWidth: 1)
                    )
                    .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: 3) {
                        HStack(alignment: .center, spacing: 8) {
                            Text(displayName)
                                .font(.system(.callout, design: .default, weight: .bold))
                                .foregroundStyle(Color.white)
                                .lineLimit(1)

                            Text(providerBadge)
                                .font(.aeroTelemetryMono)
                                .foregroundStyle(Color(hex: 0xD1FAE5))
                                .lineLimit(1)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Color(hex: 0x34D399, alpha: 0.25), in: Capsule())
                        }

                        Text(email)
                            .font(.aeroBodySmall)
                            .foregroundStyle(Color.white.opacity(0.90))
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }

                if !metrics.isEmpty {
                    Rectangle()
                        .fill(Color.white.opacity(0.20))
                        .frame(height: 1)

                    HStack(spacing: 8) {
                        ForEach(metrics) { metric in
                            VStack(spacing: 2) {
                                Text(metric.value)
                                    .font(.system(.subheadline, design: .monospaced, weight: .black))
                                    .foregroundStyle(Color.white)
                                    .lineLimit(1)
                                Text(metric.label)
                                    .font(.system(.caption2, design: .default, weight: .semibold))
                                    .tracking(0.5)
                                    .foregroundStyle(Color.white.opacity(0.85))
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity)
                            .accessibilityElement(children: .combine)
                        }
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 16)
        }
        .clipShape(shape)
        .shadow(
            color: (palette.heroGradientStops.first ?? palette.accent).opacity(0.42),
            radius: 14,
            x: 0,
            y: 6
        )
    }
}
