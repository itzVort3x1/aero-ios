import Foundation

/// Planned top-level tabs for the 5-tab AERO Travel OS workspace (Phase 2).
public enum AeroWorkspaceTab: String, CaseIterable, Sendable {
    case trips
    case plan
    case map
    case live
    case vault

    public var label: String {
        switch self {
        case .trips: "Trips"
        case .plan: "Plan"
        case .map: "Map"
        case .live: "Live"
        case .vault: "Vault"
        }
    }

    public var systemImage: String {
        switch self {
        case .trips: "suitcase.fill"
        case .plan: "calendar.day.timeline.left"
        case .map: "map.fill"
        case .live: "dot.radiowaves.left.and.right"
        case .vault: "lock.doc.fill"
        }
    }
}

/// Typed app routes separating onboarding/auth from Traveler Profile and preview destinations.
public enum AeroRoute: Equatable, Sendable {
    case login
    case authHandoff
    case profile(AuthSession)
    case kyotoDemoPreview(returnToProfileSession: AuthSession?)
}
