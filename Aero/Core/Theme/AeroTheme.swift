import SwiftUI

private struct AeroPaletteKey: EnvironmentKey {
    static let defaultValue: AeroPalette = .midnightHorizon
}

private struct AeroSpacingKey: EnvironmentKey {
    static let defaultValue: AeroSpacing = .default
}

private struct AeroShapesKey: EnvironmentKey {
    static let defaultValue: AeroShapes = .default
}

public extension EnvironmentValues {
    var aeroPalette: AeroPalette {
        get { self[AeroPaletteKey.self] }
        set { self[AeroPaletteKey.self] = newValue }
    }

    var aeroSpacing: AeroSpacing {
        get { self[AeroSpacingKey.self] }
        set { self[AeroSpacingKey.self] = newValue }
    }

    var aeroShapes: AeroShapes {
        get { self[AeroShapesKey.self] }
        set { self[AeroShapesKey.self] = newValue }
    }
}

/// Applies the active AERO theme (`System`, `Midnight Horizon` Dark, or `Solar Alabaster` Light)
/// while dynamically resolving `colorScheme` changes when set to `.system`.
public struct AeroThemeContainer<Content: View>: View {
    @Environment(\.colorScheme) private var systemColorScheme

    let themeMode: AeroThemeMode
    @ViewBuilder let content: () -> Content

    public init(
        themeMode: AeroThemeMode = .system,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.themeMode = themeMode
        self.content = content
    }

    private var resolvedIsDark: Bool {
        switch themeMode {
        case .system: systemColorScheme == .dark
        case .dark: true
        case .light: false
        }
    }

    public var body: some View {
        let palette: AeroPalette = resolvedIsDark ? .midnightHorizon : .solarAlabaster
        content()
            .environment(\.aeroPalette, palette)
            .environment(\.aeroSpacing, .default)
            .environment(\.aeroShapes, .default)
            .preferredColorScheme(themeMode.preferredColorScheme)
            .tint(palette.accent)
    }
}
