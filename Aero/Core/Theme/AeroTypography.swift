import SwiftUI

/// Dynamic-Type-ready SF Pro & SF Mono text styles matching AERO // Travel OS.
/// All styles leverage system text styles so fonts scale smoothly across iOS Accessibility sizes.
public extension Font {
    static var aeroHeadlineLarge: Font {
        .system(.title, design: .default, weight: .black)
    }

    static var aeroHeadlineMedium: Font {
        .system(.title2, design: .default, weight: .bold)
    }

    static var aeroTitleMedium: Font {
        .system(.subheadline, design: .default, weight: .bold)
    }

    static var aeroBodyMedium: Font {
        .system(.subheadline, design: .default, weight: .regular)
    }

    static var aeroBodySmall: Font {
        .system(.footnote, design: .default, weight: .regular)
    }

    static var aeroLabelLarge: Font {
        .system(.subheadline, design: .default, weight: .bold)
    }

    static var aeroLabelSmall: Font {
        .system(.caption, design: .default, weight: .medium)
    }

    static var aeroTelemetryMono: Font {
        .system(.caption2, design: .monospaced, weight: .bold)
    }

    static var aeroCompactMono: Font {
        .system(.footnote, design: .monospaced, weight: .bold)
    }

    static var aeroAirportCodeMono: Font {
        .system(.title2, design: .monospaced, weight: .black)
    }
}
