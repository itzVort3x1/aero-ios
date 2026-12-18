import SwiftUI

/// Shared safe-area screen canvas with optional topographic contour backdrop, vertical scroll body,
/// and docked bottom thumb-zone slot.
public struct AeroScreenShell<Content: View, BottomBar: View>: View {
    @Environment(\.aeroPalette) private var palette
    @Environment(\.aeroSpacing) private var spacing

    private let showTopographicBackdrop: Bool
    private let content: () -> Content
    private let bottomBar: () -> BottomBar

    public init(
        showTopographicBackdrop: Bool = true,
        @ViewBuilder bottomBar: @escaping () -> BottomBar,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.showTopographicBackdrop = showTopographicBackdrop
        self.bottomBar = bottomBar
        self.content = content
    }

    public var body: some View {
        ZStack(alignment: .top) {
            palette.background
                .ignoresSafeArea()

            if showTopographicBackdrop {
                TopographicContourBackdrop()
                    .ignoresSafeArea(edges: .top)
            }

            ScrollView {
                VStack(alignment: .leading, spacing: spacing.md) {
                    content()
                }
                .padding(.horizontal, spacing.screenHorizontal)
                .padding(.top, spacing.screenVertical)
                .padding(.bottom, spacing.xl)
                .frame(maxWidth: 620)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if BottomBar.self != EmptyView.self {
                VStack(spacing: spacing.sm) {
                    bottomBar()
                }
                .padding(.horizontal, spacing.screenHorizontal)
                .padding(.top, spacing.xs)
                .padding(.bottom, spacing.xs)
                .frame(maxWidth: 620)
                .frame(maxWidth: .infinity)
                .background(
                    LinearGradient(
                        colors: [
                            palette.background.opacity(0.0),
                            palette.background.opacity(0.92),
                            palette.background
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .ignoresSafeArea(edges: .bottom)
                )
            }
        }
    }
}

public extension AeroScreenShell where BottomBar == EmptyView {
    init(
        showTopographicBackdrop: Bool = true,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.init(
            showTopographicBackdrop: showTopographicBackdrop,
            bottomBar: { EmptyView() },
            content: content
        )
    }
}

/// Top chrome bar pairing an `AeroStatusPill` with an accessible 48pt theme preview toggle.
public struct AeroStatusTopBar: View {
    @Environment(\.aeroPalette) private var palette

    private let statusLabel: String
    private let statusColor: Color
    private let onToggleTheme: () -> Void

    public init(
        statusLabel: String,
        statusColor: Color,
        onToggleTheme: @escaping () -> Void
    ) {
        self.statusLabel = statusLabel
        self.statusColor = statusColor
        self.onToggleTheme = onToggleTheme
    }

    public var body: some View {
        HStack(alignment: .center) {
            AeroStatusPill(label: statusLabel, indicatorColor: statusColor)
            Spacer()
            AeroIconPillButton(
                systemImage: palette.isDark ? "sun.max.fill" : "moon.fill",
                accessibilityLabel: palette.isDark
                    ? "Switch to Solar Alabaster Light mode"
                    : "Switch to Midnight Horizon Dark mode",
                tint: palette.accent,
                action: onToggleTheme
            )
        }
        .frame(maxWidth: .infinity)
    }
}
