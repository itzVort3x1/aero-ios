import SwiftUI

/// Top sub-page navigation header with back pill, eyebrow/title center column, and right action badge.
public struct AeroNavigationHeader: View {
    @Environment(\.aeroPalette) private var palette
    @Environment(\.aeroSpacing) private var spacing
    @Environment(\.aeroShapes) private var shapes

    private let backLabel: String
    private let eyebrow: String
    private let title: String
    private let statusLabel: String
    private let statusColor: Color
    private let onBackClick: () -> Void
    private let onStatusClick: (() -> Void)?

    public init(
        backLabel: String,
        eyebrow: String,
        title: String,
        statusLabel: String,
        statusColor: Color,
        onBackClick: @escaping () -> Void,
        onStatusClick: (() -> Void)? = nil
    ) {
        self.backLabel = backLabel
        self.eyebrow = eyebrow
        self.title = title
        self.statusLabel = statusLabel
        self.statusColor = statusColor
        self.onBackClick = onBackClick
        self.onStatusClick = onStatusClick
    }

    public var body: some View {
        HStack(alignment: .center, spacing: 10) {
            Button {
                AeroHaptics.triggerSelection()
                onBackClick()
            } label: {
                Text(backLabel)
                    .font(.system(.footnote, design: .default, weight: .bold))
                    .foregroundStyle(palette.primaryText)
                    .lineLimit(1)
                    .padding(.horizontal, 13)
                    .padding(.vertical, 8)
                    .background(palette.cardSurface, in: Capsule())
                    .overlay(Capsule().stroke(palette.border, lineWidth: 1))
                    .frame(minHeight: spacing.iosMinTouchTarget)
                    .contentShape(Capsule())
            }
            .buttonStyle(AeroPressButtonStyle())

            VStack(alignment: .leading, spacing: 2) {
                Text(eyebrow)
                    .font(.aeroTelemetryMono)
                    .foregroundStyle(palette.accent)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Text(title)
                    .font(.system(.headline, design: .default, weight: .bold))
                    .foregroundStyle(palette.primaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
                    .accessibilityAddTraits(.isHeader)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if let onStatusClick {
                Button {
                    AeroHaptics.triggerSelection()
                    onStatusClick()
                } label: {
                    statusBadgeView
                        .frame(minHeight: spacing.minTouchTarget)
                        .contentShape(Capsule())
                }
                .buttonStyle(AeroPressButtonStyle())
                .accessibilityLabel(statusLabel)
                .accessibilityHint("Verifies live connection to AERO backend")
            } else {
                statusBadgeView
                    .accessibilityLabel(statusLabel)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var statusBadgeView: some View {
        Text(statusLabel)
            .font(.aeroTelemetryMono)
            .foregroundStyle(statusColor)
            .lineLimit(1)
            .padding(.horizontal, 11)
            .padding(.vertical, 7)
            .background(palette.cardSurface, in: Capsule())
            .overlay(Capsule().stroke(palette.border, lineWidth: 1))
    }
}

/// Reusable frosted-glass section container for grouped settings, permissions, or preferences.
public struct AeroSettingSectionCard<Content: View>: View {
    @Environment(\.aeroPalette) private var palette
    @Environment(\.aeroShapes) private var shapes

    private let title: String
    private let trailingLabel: String?
    private let trailingColor: Color?
    private let content: () -> Content

    public init(
        title: String,
        trailingLabel: String? = nil,
        trailingColor: Color? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.title = title
        self.trailingLabel = trailingLabel
        self.trailingColor = trailingColor
        self.content = content
    }

    public var body: some View {
        AeroGlassCard(cornerRadius: shapes.heroRadius) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .center) {
                    Text(title)
                        .font(.aeroTitleMedium)
                        .foregroundStyle(palette.primaryText)
                        .accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 8)
                    if let trailingLabel {
                        Text(trailingLabel)
                            .font(.aeroTelemetryMono)
                            .foregroundStyle(trailingColor ?? palette.accent)
                    }
                }
                .padding(.horizontal, 2)

                content()
            }
            .padding(12)
        }
    }
}

/// Bordered, accessible >= 48pt toggle preference row with AERO status chip indicator.
public struct AeroTogglePreferenceRow: View {
    @Environment(\.aeroPalette) private var palette
    @Environment(\.aeroSpacing) private var spacing
    @Environment(\.aeroShapes) private var shapes

    private let title: String
    private let subtitle: String
    private let isOn: Bool
    private let onToggle: (Bool) -> Void

    public init(
        title: String,
        subtitle: String,
        isOn: Bool,
        onToggle: @escaping (Bool) -> Void
    ) {
        self.title = title
        self.subtitle = subtitle
        self.isOn = isOn
        self.onToggle = onToggle
    }

    public var body: some View {
        let rowShape = RoundedRectangle(cornerRadius: shapes.buttonRadius, style: .continuous)

        Button {
            AeroHaptics.triggerSelection()
            onToggle(!isOn)
        } label: {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(.footnote, design: .default, weight: .bold))
                        .foregroundStyle(palette.primaryText)
                    Text(subtitle)
                        .font(.system(.caption, design: .default, weight: .regular))
                        .foregroundStyle(palette.mutedText)
                }

                Spacer(minLength: 8)

                Text(isOn ? "✓ ON" : "OFF")
                    .font(.aeroTelemetryMono)
                    .foregroundStyle(isOn ? palette.success : palette.mutedText)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 5)
                    .background(isOn ? palette.glow : Color.clear, in: Capsule())
                    .overlay(
                        Capsule().stroke(isOn ? Color.clear : palette.border, lineWidth: 1)
                    )
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: spacing.minTouchTarget, alignment: .leading)
            .contentShape(rowShape)
            .overlay(rowShape.stroke(palette.border, lineWidth: 1))
        }
        .buttonStyle(AeroPressButtonStyle())
        .accessibilityElement(children: .combine)
        .accessibilityValue(isOn ? "On" : "Off")
        .accessibilityAddTraits(.isButton)
    }
}

/// Reusable equal-width segmented option strip supporting theme mode, Vault sub-tabs, and layer selectors.
public struct AeroSegmentedSelector<Option: Hashable>: View {
    @Environment(\.aeroPalette) private var palette
    @Environment(\.aeroSpacing) private var spacing
    @Environment(\.aeroShapes) private var shapes

    private let options: [Option]
    private let selectedOption: Option
    private let labelFor: (Option) -> String
    private let onSelect: (Option) -> Void

    public init(
        options: [Option],
        selectedOption: Option,
        labelFor: @escaping (Option) -> String,
        onSelect: @escaping (Option) -> Void
    ) {
        self.options = options
        self.selectedOption = selectedOption
        self.labelFor = labelFor
        self.onSelect = onSelect
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: shapes.buttonRadius, style: .continuous)

        HStack(spacing: 8) {
            ForEach(options, id: \.self) { option in
                let isSelected = option == selectedOption
                Button {
                    if !isSelected {
                        AeroHaptics.triggerSelection()
                        onSelect(option)
                    }
                } label: {
                    Text(labelFor(option))
                        .font(.system(.footnote, design: .default, weight: isSelected ? .bold : .semibold))
                        .foregroundStyle(isSelected ? palette.ctaText : palette.mutedText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                        .padding(.horizontal, 6)
                        .frame(maxWidth: .infinity, minHeight: spacing.minTouchTarget)
                        .background {
                            if isSelected {
                                LinearGradient(
                                    colors: [palette.accent, palette.accentSecondary],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            } else {
                                palette.cardSurface
                            }
                        }
                        .clipShape(shape)
                        .overlay {
                            if !isSelected {
                                shape.stroke(palette.border, lineWidth: 1)
                            }
                        }
                }
                .buttonStyle(AeroPressButtonStyle())
                .accessibilityAddTraits(isSelected ? [.isSelected] : [])
            }
        }
        .frame(maxWidth: .infinity)
    }
}

/// Compact >= 48pt frosted-glass action pill for cycling or picking preferences (e.g. Units, Currency).
public struct AeroCompactPreferencePill: View {
    @Environment(\.aeroPalette) private var palette
    @Environment(\.aeroSpacing) private var spacing
    @Environment(\.aeroShapes) private var shapes

    private let label: String
    private let action: () -> Void

    public init(label: String, action: @escaping () -> Void) {
        self.label = label
        self.action = action
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: shapes.buttonRadius, style: .continuous)

        Button {
            AeroHaptics.triggerSelection()
            action()
        } label: {
            Text(label)
                .font(.aeroCompactMono)
                .foregroundStyle(palette.primaryText)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, minHeight: spacing.iosMinTouchTarget)
                .background(palette.cardSurface, in: shape)
                .overlay(shape.stroke(palette.border, lineWidth: 1))
        }
        .buttonStyle(AeroPressButtonStyle())
    }
}
