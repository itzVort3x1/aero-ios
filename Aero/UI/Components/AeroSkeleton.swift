import SwiftUI

/// Reduce-motion-aware shimmer block matching card & boarding-pass dimensions.
public struct AeroSkeletonBox: View {
    @Environment(\.aeroPalette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let height: CGFloat
    private let cornerRadius: CGFloat
    @State private var pulse = false

    public init(height: CGFloat = 14, cornerRadius: CGFloat = 8) {
        self.height = height
        self.cornerRadius = cornerRadius
    }

    public var body: some View {
        let alpha: Double = reduceMotion ? 0.55 : (pulse ? 0.85 : 0.35)

        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(
                LinearGradient(
                    colors: [
                        palette.border.opacity(alpha * 0.6),
                        palette.glow.opacity(alpha),
                        palette.border.opacity(alpha * 0.6)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .frame(height: height)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                    pulse = true
                }
            }
            .accessibilityHidden(true)
    }
}

/// Content-matched ticket skeleton preserving boarding-pass geometry to eliminate layout jump.
public struct AeroTicketSkeletonCard: View {
    @Environment(\.aeroPalette) private var palette
    @Environment(\.aeroShapes) private var shapes

    public init() {}

    public var body: some View {
        AeroGlassCard(cornerRadius: shapes.heroRadius) {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    AeroSkeletonBox()
                        .frame(maxWidth: 110)
                    Spacer()
                    AeroSkeletonBox()
                        .frame(maxWidth: 90)
                }

                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 6) {
                        AeroSkeletonBox(height: 26)
                            .frame(width: 58)
                        AeroSkeletonBox(height: 12, cornerRadius: 6)
                            .frame(width: 82)
                    }
                    Spacer()
                    AeroSkeletonBox(height: 12, cornerRadius: 6)
                        .frame(width: 84)
                    Spacer()
                    VStack(alignment: .trailing, spacing: 6) {
                        AeroSkeletonBox(height: 26)
                            .frame(width: 58)
                        AeroSkeletonBox(height: 12, cornerRadius: 6)
                            .frame(width: 82)
                    }
                }

                Divider()
                    .overlay(palette.border)

                HStack {
                    AeroSkeletonBox(height: 12)
                        .frame(maxWidth: 140)
                    Spacer()
                    AeroSkeletonBox(height: 12)
                        .frame(maxWidth: 72)
                }
            }
            .padding(18)
        }
    }
}

/// Content-matched compact row skeleton for timeline stops and sample route previews.
public struct AeroRowSkeletonCard: View {
    @Environment(\.aeroShapes) private var shapes

    public init() {}

    public var body: some View {
        AeroGlassCard(cornerRadius: shapes.cardLargeRadius) {
            HStack(spacing: 12) {
                AeroSkeletonBox(height: 44, cornerRadius: 14)
                    .frame(width: 44)
                VStack(alignment: .leading, spacing: 8) {
                    AeroSkeletonBox(height: 14)
                        .frame(maxWidth: 170)
                    AeroSkeletonBox(height: 12)
                        .frame(maxWidth: 250)
                }
                Spacer(minLength: 0)
            }
            .padding(16)
        }
    }
}
