import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// Light tactile feedback helper shared across interactive AERO controls.
enum AeroHaptics {
    @MainActor
    static func triggerSelection() {
        #if canImport(UIKit)
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
        #endif
    }
}

/// Interactive press scale feedback respecting `accessibilityReduceMotion`.
public struct AeroPressButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.98 : 1.0)
            .opacity(configuration.isPressed ? 0.92 : 1.0)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

/// Full-width primary AERO gradient CTA button with loading spinner, haptic feedback, and >= 52pt height.
public struct AeroGradientButton<LabelContent: View>: View {
    @Environment(\.aeroPalette) private var palette
    @Environment(\.aeroSpacing) private var spacing
    @Environment(\.aeroShapes) private var shapes

    private let isLoading: Bool
    private let enabled: Bool
    private let action: () -> Void
    private let label: () -> LabelContent

    public init(
        isLoading: Bool = false,
        enabled: Bool = true,
        action: @escaping () -> Void,
        @ViewBuilder label: @escaping () -> LabelContent
    ) {
        self.isLoading = isLoading
        self.enabled = enabled
        self.action = action
        self.label = label
    }

    public var body: some View {
        let isInteractive = enabled && !isLoading
        let corner = RoundedRectangle(cornerRadius: shapes.buttonRadius, style: .continuous)

        Button {
            AeroHaptics.triggerSelection()
            action()
        } label: {
            HStack(spacing: 10) {
                if isLoading {
                    ProgressView()
                        .tint(palette.ctaText)
                } else {
                    label()
                }
            }
            .frame(maxWidth: .infinity)
            .frame(minHeight: spacing.primaryButtonHeight)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(
                LinearGradient(
                    colors: [palette.accent, palette.accentSecondary],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .opacity(isInteractive || isLoading ? 1.0 : 0.55)
            )
            .clipShape(corner)
            .shadow(color: palette.glow, radius: 10, x: 0, y: 4)
        }
        .buttonStyle(AeroPressButtonStyle())
        .disabled(!isInteractive)
    }
}

/// Full-width secondary glass-surface button with >= 48pt hit height.
public struct AeroSecondaryButton<LabelContent: View>: View {
    @Environment(\.aeroPalette) private var palette
    @Environment(\.aeroSpacing) private var spacing
    @Environment(\.aeroShapes) private var shapes

    private let enabled: Bool
    private let action: () -> Void
    private let label: () -> LabelContent

    public init(
        enabled: Bool = true,
        action: @escaping () -> Void,
        @ViewBuilder label: @escaping () -> LabelContent
    ) {
        self.enabled = enabled
        self.action = action
        self.label = label
    }

    public var body: some View {
        let corner = RoundedRectangle(cornerRadius: shapes.buttonRadius, style: .continuous)

        Button {
            AeroHaptics.triggerSelection()
            action()
        } label: {
            HStack(spacing: 8) {
                label()
            }
            .frame(maxWidth: .infinity)
            .frame(minHeight: spacing.minTouchTarget)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(palette.cardSurface, in: corner)
            .overlay(
                corner.stroke(palette.border, lineWidth: 1)
            )
            .opacity(enabled ? 1.0 : 0.55)
        }
        .buttonStyle(AeroPressButtonStyle())
        .disabled(!enabled)
    }
}

/// Circular glass icon button with an accessible >= 48pt hit area wrapping a 40pt visual badge.
public struct AeroIconPillButton: View {
    @Environment(\.aeroPalette) private var palette
    @Environment(\.aeroSpacing) private var spacing

    private let systemImage: String
    private let accessibilityLabelText: String
    private let tint: Color?
    private let action: () -> Void

    public init(
        systemImage: String,
        accessibilityLabel: String,
        tint: Color? = nil,
        action: @escaping () -> Void
    ) {
        self.systemImage = systemImage
        self.accessibilityLabelText = accessibilityLabel
        self.tint = tint
        self.action = action
    }

    public var body: some View {
        Button {
            AeroHaptics.triggerSelection()
            action()
        } label: {
            Image(systemName: systemImage)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(tint ?? palette.primaryText)
                .frame(width: 40, height: 40)
                .background(palette.cardSurface, in: Circle())
                .overlay(
                    Circle().stroke(palette.border, lineWidth: 1)
                )
                .frame(minWidth: spacing.minTouchTarget, minHeight: spacing.minTouchTarget)
                .contentShape(Circle())
        }
        .buttonStyle(AeroPressButtonStyle())
        .accessibilityLabel(accessibilityLabelText)
    }
}

/// Full-width outlined destructive button matching AERO error stroke styling and >= 48pt height.
public struct AeroDestructiveOutlinedButton: View {
    @Environment(\.aeroPalette) private var palette
    @Environment(\.aeroSpacing) private var spacing
    @Environment(\.aeroShapes) private var shapes

    private let label: String
    private let enabled: Bool
    private let action: () -> Void

    public init(
        label: String,
        enabled: Bool = true,
        action: @escaping () -> Void
    ) {
        self.label = label
        self.enabled = enabled
        self.action = action
    }

    public var body: some View {
        let corner = RoundedRectangle(cornerRadius: shapes.buttonRadius, style: .continuous)

        Button(role: .destructive) {
            AeroHaptics.triggerSelection()
            action()
        } label: {
            Text(label)
                .font(.aeroLabelLarge)
                .foregroundStyle(palette.error.opacity(enabled ? 1.0 : 0.55))
                .frame(maxWidth: .infinity)
                .frame(minHeight: spacing.minTouchTarget)
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .background(palette.cardSurface, in: corner)
                .overlay(
                    corner.stroke(palette.error.opacity(enabled ? 1.0 : 0.45), lineWidth: 1.2)
                )
        }
        .buttonStyle(AeroPressButtonStyle())
        .disabled(!enabled)
    }
}
