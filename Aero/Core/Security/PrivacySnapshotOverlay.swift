import SwiftUI

/// Masks sensitive session screens in the iOS App Switcher snapshot when backgrounded.
public struct PrivacySnapshotOverlayModifier: ViewModifier {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.aeroPalette) private var palette

    let isActive: Bool

    public func body(content: Content) -> some View {
        ZStack {
            content
            if isActive && scenePhase != .active {
                ZStack {
                    palette.background
                        .ignoresSafeArea()
                    VStack(spacing: 12) {
                        Image(systemName: "lock.shield.fill")
                            .font(.system(size: 36, weight: .semibold))
                            .foregroundStyle(palette.accent)
                        Text("AERO // TRAVEL OS")
                            .font(.aeroTelemetryMono)
                            .foregroundStyle(palette.primaryText)
                        Text("Session Protected")
                            .font(.footnote)
                            .foregroundStyle(palette.mutedText)
                    }
                    .padding(24)
                }
                .transition(.opacity)
                .accessibilityHidden(true)
            }
        }
    }
}

public extension View {
    func aeroPrivacySnapshotShield(when isActive: Bool) -> some View {
        modifier(PrivacySnapshotOverlayModifier(isActive: isActive))
    }
}
