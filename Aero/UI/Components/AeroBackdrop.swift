import SwiftUI

/// Subtle topographic elevation curves anchored behind screen headers.
public struct TopographicContourBackdrop: View {
    @Environment(\.aeroPalette) private var palette

    public init() {}

    public var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let alpha = palette.isDark ? 0.22 : 0.16
            let baseColor = palette.accent.opacity(alpha)

            var curve1 = Path()
            curve1.move(to: CGPoint(x: -w * 0.05, y: h * 0.20))
            curve1.addQuadCurve(
                to: CGPoint(x: w * 0.50, y: h * 0.26),
                control: CGPoint(x: w * 0.24, y: h * 0.04)
            )
            curve1.addQuadCurve(
                to: CGPoint(x: w * 1.06, y: h * 0.14),
                control: CGPoint(x: w * 0.78, y: h * 0.45)
            )

            var curve2 = Path()
            curve2.move(to: CGPoint(x: -w * 0.05, y: h * 0.38))
            curve2.addQuadCurve(
                to: CGPoint(x: w * 0.56, y: h * 0.42),
                control: CGPoint(x: w * 0.28, y: h * 0.18)
            )
            curve2.addQuadCurve(
                to: CGPoint(x: w * 1.06, y: h * 0.31),
                control: CGPoint(x: w * 0.82, y: h * 0.60)
            )

            context.stroke(curve1, with: .color(baseColor), lineWidth: 1.2)
            context.stroke(curve2, with: .color(baseColor.opacity(0.75)), lineWidth: 1.0)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 210)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Dashed orbital ring and flight-path arc overlay for hero expedition and passport cards.
public struct FlightArcBackdrop: View {
    private let endpointTint: Color

    public init(endpointTint: Color = Color(hex: 0x38BDF8)) {
        self.endpointTint = endpointTint
    }

    public var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height

            let radius = h * 0.44
            let circleCenter = CGPoint(x: w * 0.80, y: h * 0.53)
            let circleRect = CGRect(
                x: circleCenter.x - radius,
                y: circleCenter.y - radius,
                width: radius * 2,
                height: radius * 2
            )
            context.stroke(
                Path(ellipseIn: circleRect),
                with: .color(Color.white.opacity(0.25)),
                style: StrokeStyle(lineWidth: 0.9, dash: [3, 4])
            )

            var arcPath = Path()
            arcPath.move(to: CGPoint(x: w * 0.11, y: h * 0.72))
            arcPath.addQuadCurve(
                to: CGPoint(x: w * 0.84, y: h * 0.53),
                control: CGPoint(x: w * 0.48, y: h * 0.12)
            )
            context.stroke(
                arcPath,
                with: .color(Color.white.opacity(0.34)),
                style: StrokeStyle(lineWidth: 1.6, dash: [5, 4])
            )

            let originRect = CGRect(x: w * 0.11 - 3.5, y: h * 0.72 - 3.5, width: 7, height: 7)
            context.fill(Path(ellipseIn: originRect), with: .color(Color.white.opacity(0.55)))

            let destRect = CGRect(x: w * 0.84 - 4, y: h * 0.53 - 4, width: 8, height: 8)
            context.fill(Path(ellipseIn: destRect), with: .color(endpointTint.opacity(0.85)))
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Dashed horizontal separator matching perforated boarding passes and timeline stubs.
public struct AeroDashedDivider: View {
    @Environment(\.aeroPalette) private var palette
    private let color: Color?

    public init(color: Color? = nil) {
        self.color = color
    }

    public var body: some View {
        Canvas { context, size in
            var path = Path()
            path.move(to: CGPoint(x: 0, y: size.height / 2))
            path.addLine(to: CGPoint(x: size.width, y: size.height / 2))
            context.stroke(
                path,
                with: .color(color ?? palette.ticketDivider),
                style: StrokeStyle(lineWidth: 1, dash: [5, 4])
            )
        }
        .frame(maxWidth: .infinity)
        .frame(height: 1)
        .accessibilityHidden(true)
    }
}
