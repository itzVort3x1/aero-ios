import SwiftUI

/// Compact status pill showing live connectivity, sync state, or mode indicator.
public struct AeroStatusPill: View {
    @Environment(\.aeroPalette) private var palette

    private let label: String
    private let indicatorColor: Color
    private let accessibilityText: String

    public init(
        label: String,
        indicatorColor: Color,
        accessibilityLabel: String? = nil
    ) {
        self.label = label
        self.indicatorColor = indicatorColor
        self.accessibilityText = accessibilityLabel ?? "Status: \(label)"
    }

    public var body: some View {
        HStack(spacing: 7) {
            Circle()
                .fill(indicatorColor)
                .frame(width: 7, height: 7)
            Text(label)
                .font(.aeroTelemetryMono)
                .foregroundStyle(indicatorColor)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(palette.cardSurface, in: Capsule())
        .overlay(
            Capsule()
                .stroke(palette.border, lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityText)
    }
}

/// Monospace tag pill for confirmation numbers, coordinates, and hero metadata.
public struct AeroTelemetryTag: View {
    @Environment(\.aeroPalette) private var palette
    @Environment(\.aeroShapes) private var shapes

    private let text: String
    private let containerColor: Color?
    private let contentColor: Color?

    public init(
        text: String,
        containerColor: Color? = nil,
        contentColor: Color? = nil
    ) {
        self.text = text
        self.containerColor = containerColor
        self.contentColor = contentColor
    }

    public var body: some View {
        Text(text)
            .font(.aeroTelemetryMono)
            .foregroundStyle(contentColor ?? palette.accent)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                containerColor ?? palette.glow,
                in: RoundedRectangle(cornerRadius: shapes.tagRadius, style: .continuous)
            )
    }
}

/// Standard AERO header with monospace eyebrow label, prominent title, and optional trailing slot.
public struct AeroSectionHeader<Trailing: View>: View {
    @Environment(\.aeroPalette) private var palette

    private let eyebrow: String
    private let title: String
    private let eyebrowColor: Color?
    private let trailing: Trailing

    public init(
        eyebrow: String,
        title: String,
        eyebrowColor: Color? = nil,
        @ViewBuilder trailing: () -> Trailing
    ) {
        self.eyebrow = eyebrow
        self.title = title
        self.eyebrowColor = eyebrowColor
        self.trailing = trailing()
    }

    public var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(eyebrow)
                    .font(.aeroTelemetryMono)
                    .foregroundStyle(eyebrowColor ?? palette.accent)
                Text(title)
                    .font(.aeroHeadlineMedium)
                    .foregroundStyle(palette.primaryText)
                    .accessibilityAddTraits(.isHeader)
            }
            Spacer(minLength: 0)
            trailing
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

public extension AeroSectionHeader where Trailing == EmptyView {
    init(
        eyebrow: String,
        title: String,
        eyebrowColor: Color? = nil
    ) {
        self.init(
            eyebrow: eyebrow,
            title: title,
            eyebrowColor: eyebrowColor,
            trailing: { EmptyView() }
        )
    }
}

/// Aligned telemetry key-value metadata row for cards and detail sheets.
public struct AeroKeyValueRow: View {
    @Environment(\.aeroPalette) private var palette

    private let label: String
    private let value: String
    private let valueColor: Color?

    public init(label: String, value: String, valueColor: Color? = nil) {
        self.label = label
        self.value = value
        self.valueColor = valueColor
    }

    public var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Text(label)
                .font(.aeroTelemetryMono)
                .foregroundStyle(palette.mutedText)
            Spacer(minLength: 8)
            Text(value)
                .font(.aeroBodySmall.weight(.semibold))
                .foregroundStyle(valueColor ?? palette.primaryText)
        }
        .frame(maxWidth: .infinity)
    }
}
