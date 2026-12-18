import SwiftUI

/// Custom perforated ticket silhouette with continuous semicircular side notches for travel passes.
public struct PerforatedTicketShape: Shape {
    public let cornerRadius: CGFloat
    public let notchRadius: CGFloat
    public let notchVerticalBias: CGFloat

    public init(
        cornerRadius: CGFloat = 22,
        notchRadius: CGFloat = 7,
        notchVerticalBias: CGFloat = 0.68
    ) {
        self.cornerRadius = cornerRadius
        self.notchRadius = notchRadius
        self.notchVerticalBias = notchVerticalBias
    }

    public func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        let r = min(cornerRadius, min(w, h) / 2)
        let nr = notchRadius
        let minNotchY = r + nr + 4
        let maxNotchY = h - r - nr - 4

        guard maxNotchY > minNotchY else {
            return RoundedRectangle(cornerRadius: cornerRadius, style: .continuous).path(in: rect)
        }

        let notchY = min(max(h * notchVerticalBias, minNotchY), maxNotchY)
        var path = Path()

        path.move(to: CGPoint(x: r, y: 0))
        path.addLine(to: CGPoint(x: w - r, y: 0))
        path.addArc(
            center: CGPoint(x: w - r, y: r),
            radius: r,
            startAngle: .degrees(-90),
            endAngle: .degrees(0),
            clockwise: false
        )

        path.addLine(to: CGPoint(x: w, y: notchY - nr))
        path.addArc(
            center: CGPoint(x: w, y: notchY),
            radius: nr,
            startAngle: .degrees(-90),
            endAngle: .degrees(90),
            clockwise: true
        )

        path.addLine(to: CGPoint(x: w, y: h - r))
        path.addArc(
            center: CGPoint(x: w - r, y: h - r),
            radius: r,
            startAngle: .degrees(0),
            endAngle: .degrees(90),
            clockwise: false
        )

        path.addLine(to: CGPoint(x: r, y: h))
        path.addArc(
            center: CGPoint(x: r, y: h - r),
            radius: r,
            startAngle: .degrees(90),
            endAngle: .degrees(180),
            clockwise: false
        )

        path.addLine(to: CGPoint(x: 0, y: notchY + nr))
        path.addArc(
            center: CGPoint(x: 0, y: notchY),
            radius: nr,
            startAngle: .degrees(90),
            endAngle: .degrees(270),
            clockwise: true
        )

        path.addLine(to: CGPoint(x: 0, y: r))
        path.addArc(
            center: CGPoint(x: r, y: r),
            radius: r,
            startAngle: .degrees(180),
            endAngle: .degrees(270),
            clockwise: false
        )

        path.closeSubpath()
        return path
    }
}

/// Reusable frosted-glass container card with optional tap action.
public struct AeroGlassCard<Content: View>: View {
    @Environment(\.aeroPalette) private var palette
    @Environment(\.aeroSpacing) private var spacing
    @Environment(\.aeroShapes) private var shapes

    private let cornerRadius: CGFloat?
    private let borderColor: Color?
    private let onTap: (() -> Void)?
    private let content: () -> Content

    public init(
        cornerRadius: CGFloat? = nil,
        borderColor: Color? = nil,
        onTap: (() -> Void)? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.cornerRadius = cornerRadius
        self.borderColor = borderColor
        self.onTap = onTap
        self.content = content
    }

    public var body: some View {
        let radius = cornerRadius ?? shapes.cardRadius
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        let cardBody = VStack(alignment: .leading, spacing: 0) {
            content()
        }
        .frame(
            maxWidth: .infinity,
            minHeight: onTap != nil ? spacing.iosMinTouchTarget : nil,
            alignment: .leading
        )
        .background(palette.cardSurface, in: shape)
        .overlay(
            shape.stroke(borderColor ?? palette.border, lineWidth: 1)
        )

        if let onTap {
            Button {
                AeroHaptics.triggerSelection()
                onTap()
            } label: {
                cardBody
            }
            .buttonStyle(AeroPressButtonStyle())
        } else {
            cardBody
        }
    }
}

/// Reusable gradient expedition/onboarding hero card with optional flight-arc graphic and footer slot.
public struct AeroHeroCard<Footer: View>: View {
    @Environment(\.aeroPalette) private var palette
    @Environment(\.aeroShapes) private var shapes

    private let badgeLabel: String
    private let trailingTag: String
    private let headline: String
    private let subtitle: String
    private let showFlightArc: Bool
    private let footerContent: Footer

    public init(
        badgeLabel: String,
        trailingTag: String,
        headline: String,
        subtitle: String,
        showFlightArc: Bool = true,
        @ViewBuilder footerContent: () -> Footer
    ) {
        self.badgeLabel = badgeLabel
        self.trailingTag = trailingTag
        self.headline = headline
        self.subtitle = subtitle
        self.showFlightArc = showFlightArc
        self.footerContent = footerContent()
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: shapes.heroRadius, style: .continuous)

        ZStack(alignment: .topLeading) {
            LinearGradient(
                colors: palette.heroGradientStops,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            if showFlightArc {
                FlightArcBackdrop()
            }

            VStack(alignment: .leading, spacing: 20) {
                HStack(alignment: .center) {
                    Text(badgeLabel)
                        .font(.aeroTelemetryMono)
                        .foregroundStyle(Color.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color.white.opacity(0.16), in: Capsule())

                    Spacer()

                    Text(trailingTag)
                        .font(.aeroTelemetryMono)
                        .foregroundStyle(Color.white.opacity(0.90))
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text(headline)
                        .font(.aeroHeadlineLarge)
                        .foregroundStyle(Color.white)
                        .accessibilityAddTraits(.isHeader)

                    Text(subtitle)
                        .font(.aeroBodySmall)
                        .foregroundStyle(Color.white.opacity(0.94))
                }

                footerContent
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 18)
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

public extension AeroHeroCard where Footer == EmptyView {
    init(
        badgeLabel: String,
        trailingTag: String,
        headline: String,
        subtitle: String,
        showFlightArc: Bool = true
    ) {
        self.init(
            badgeLabel: badgeLabel,
            trailingTag: trailingTag,
            headline: headline,
            subtitle: subtitle,
            showFlightArc: showFlightArc,
            footerContent: { EmptyView() }
        )
    }
}

/// Reusable icon-tile feature/action row card for onboarding pillars, sample routes, and vault rows.
public struct AeroFeatureRowCard<Trailing: View>: View {
    @Environment(\.aeroPalette) private var palette
    @Environment(\.aeroSpacing) private var spacing
    @Environment(\.aeroShapes) private var shapes

    private let systemImage: String
    private let iconTint: Color
    private let title: String
    private let subtitle: String
    private let onTap: (() -> Void)?
    private let trailing: Trailing

    public init(
        systemImage: String,
        iconTint: Color,
        title: String,
        subtitle: String,
        onTap: (() -> Void)? = nil,
        @ViewBuilder trailing: () -> Trailing
    ) {
        self.systemImage = systemImage
        self.iconTint = iconTint
        self.title = title
        self.subtitle = subtitle
        self.onTap = onTap
        self.trailing = trailing()
    }

    public var body: some View {
        AeroGlassCard(cornerRadius: shapes.cardRadius, onTap: onTap) {
            HStack(alignment: .center, spacing: 12) {
                Image(systemName: systemImage)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(iconTint)
                    .frame(width: 38, height: 38)
                    .background(
                        palette.glow,
                        in: RoundedRectangle(cornerRadius: shapes.iconTileRadius, style: .continuous)
                    )
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.aeroTitleMedium)
                        .foregroundStyle(palette.primaryText)
                    Text(subtitle)
                        .font(.aeroBodySmall)
                        .foregroundStyle(palette.mutedText)
                }

                Spacer(minLength: 0)
                trailing
            }
            .padding(spacing.md)
        }
    }
}

public extension AeroFeatureRowCard where Trailing == EmptyView {
    init(
        systemImage: String,
        iconTint: Color,
        title: String,
        subtitle: String,
        onTap: (() -> Void)? = nil
    ) {
        self.init(
            systemImage: systemImage,
            iconTint: iconTint,
            title: title,
            subtitle: subtitle,
            onTap: onTap,
            trailing: { EmptyView() }
        )
    }
}

/// Reusable perforated boarding/rail/hotel pass card with semicircular side notches and dashed stub divider.
public struct AeroTicketCard<BodyContent: View, StubContent: View>: View {
    @Environment(\.aeroPalette) private var palette
    @Environment(\.aeroShapes) private var shapes

    private let notchVerticalBias: CGFloat
    private let onTap: (() -> Void)?
    private let stubContent: StubContent
    private let bodyContent: BodyContent

    public init(
        notchVerticalBias: CGFloat = 0.68,
        onTap: (() -> Void)? = nil,
        @ViewBuilder stubContent: () -> StubContent,
        @ViewBuilder bodyContent: () -> BodyContent
    ) {
        self.notchVerticalBias = notchVerticalBias
        self.onTap = onTap
        self.stubContent = stubContent()
        self.bodyContent = bodyContent()
    }

    public var body: some View {
        let shape = PerforatedTicketShape(
            cornerRadius: shapes.cardLargeRadius,
            notchRadius: shapes.ticketNotchRadius,
            notchVerticalBias: notchVerticalBias
        )
        let ticketBody = VStack(alignment: .leading, spacing: 12) {
            bodyContent
            AeroDashedDivider()
            stubContent
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(palette.cardSurface, in: shape)
        .overlay(
            shape.stroke(palette.border, lineWidth: 1)
        )

        if let onTap {
            Button {
                AeroHaptics.triggerSelection()
                onTap()
            } label: {
                ticketBody
            }
            .buttonStyle(AeroPressButtonStyle())
        } else {
            ticketBody
        }
    }
}
