import SwiftUI

public enum PillarTintRole: Sendable {
    case accent
    case success
    case warning

    public func color(in palette: AeroPalette) -> Color {
        switch self {
        case .accent: palette.accent
        case .success: palette.success
        case .warning: palette.warning
        }
    }
}

/// Data-driven value proposition descriptor for onboarding/login customization.
public struct AeroValuePillar: Identifiable, Sendable {
    public let id: String
    public let systemImage: String
    public let tintRole: PillarTintRole
    public let title: String
    public let subtitle: String

    public init(
        id: String? = nil,
        systemImage: String,
        tintRole: PillarTintRole,
        title: String,
        subtitle: String
    ) {
        self.id = id ?? title
        self.systemImage = systemImage
        self.tintRole = tintRole
        self.title = title
        self.subtitle = subtitle
    }
}

public enum LoginPillarCatalog {
    public static let defaultPillars: [AeroValuePillar] = [
        AeroValuePillar(
            systemImage: "sparkles",
            tintRole: .accent,
            title: "Use Claude or ChatGPT on your phone",
            subtitle: "Draft a plan and tap Share → AERO to edit."
        ),
        AeroValuePillar(
            systemImage: "bolt.fill",
            tintRole: .success,
            title: "100% usable in Airplane Mode",
            subtitle: "Maps, QR passes & edits sync automatically."
        ),
        AeroValuePillar(
            systemImage: "lock.fill",
            tintRole: .warning,
            title: "Private by default",
            subtitle: "Zero Gmail snooping; EXIF GPS stripped on shares."
        )
    ]
}
