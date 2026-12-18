import SwiftUI

/// User-selectable appearance mode matching AERO Travel OS settings.
public enum AeroThemeMode: String, CaseIterable, Codable, Sendable {
    case system
    case dark
    case light

    public var preferredColorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .dark: .dark
        case .light: .light
        }
    }
}

/// Audited light/dark color tokens for AERO // Travel OS ("Midnight Horizon" & "Solar Alabaster").
public struct AeroPalette: Equatable, Sendable {
    public let isDark: Bool
    public let background: Color
    public let surface: Color
    public let cardSurface: Color
    public let cardSolid: Color
    public let border: Color
    public let primaryText: Color
    public let mutedText: Color
    public let accent: Color
    public let accentSecondary: Color
    public let ctaText: Color
    public let success: Color
    public let warning: Color
    public let error: Color
    public let glow: Color
    public let heroGradientStops: [Color]
    public let mapBackground: Color
    public let ticketDivider: Color

    public static let midnightHorizon = AeroPalette(
        isDark: true,
        background: Color(hex: 0x060A12),                  // OLED Obsidian
        surface: Color(hex: 0x0B1220),
        cardSurface: Color(hex: 0x10192B, alpha: 0.90),    // Frosted obsidian glass
        cardSolid: Color(hex: 0x10192B),
        border: Color(hex: 0x94A3B8, alpha: 0.22),
        primaryText: Color(hex: 0xE8EEF5),                 // Soft Off-White
        mutedText: Color(hex: 0x9DB0C9),                   // 7.9:1 AAA
        accent: Color(hex: 0x38BDF8),                      // Aurora Sky
        accentSecondary: Color(hex: 0x2DD4BF),             // Seafoam Horizon Teal
        ctaText: Color(hex: 0x041524),                     // 8.6:1+ AAA on Sky/Teal
        success: Color(hex: 0x34D399),
        warning: Color(hex: 0xFBBF24),
        error: Color(hex: 0xFDA4AF),
        glow: Color(hex: 0x38BDF8, alpha: 0.18),
        heroGradientStops: [
            Color(hex: 0x0B1F3A),
            Color(hex: 0x0B3954),
            Color(hex: 0x0D4B4B)
        ],
        mapBackground: Color(hex: 0x09101D),
        ticketDivider: Color(hex: 0x94A3B8, alpha: 0.28)
    )

    public static let solarAlabaster = AeroPalette(
        isDark: false,
        background: Color(hex: 0xF6F4EF),                  // Sunlit Travertine
        surface: Color(hex: 0xFFFFFF),
        cardSurface: Color(hex: 0xFFFFFF, alpha: 0.94),
        cardSolid: Color(hex: 0xFFFFFF),
        border: Color(hex: 0x0F172A, alpha: 0.14),
        primaryText: Color(hex: 0x0F172A),                 // Deep Slate
        mutedText: Color(hex: 0x475569),                   // 7.6:1 AAA
        accent: Color(hex: 0x0369A1),                      // Deep Ocean Azure
        accentSecondary: Color(hex: 0x0F766E),             // Aegean Teal
        ctaText: Color(hex: 0xFFFFFF),                     // 5.5:1+ AA on Ocean/Teal
        success: Color(hex: 0x047857),
        warning: Color(hex: 0xB45309),
        error: Color(hex: 0xB91C1C),
        glow: Color(hex: 0x0369A1, alpha: 0.12),
        heroGradientStops: [
            Color(hex: 0x0369A1),
            Color(hex: 0x0284C7),
            Color(hex: 0x0F766E)
        ],
        mapBackground: Color(hex: 0xEAE5DA),
        ticketDivider: Color(hex: 0x0F172A, alpha: 0.18)
    )
}

public extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let red = Double((hex >> 16) & 0xFF) / 255.0
        let green = Double((hex >> 8) & 0xFF) / 255.0
        let blue = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: alpha)
    }
}
