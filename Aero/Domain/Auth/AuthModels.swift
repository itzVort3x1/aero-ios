import Foundation

public enum AuthProvider: String, Codable, Equatable, Sendable {
    case google = "GOOGLE"
    case apple = "APPLE"
    case dev = "DEV"
    case guestDemo = "GUEST_DEMO"

    public var displayLabel: String {
        switch self {
        case .google: "Google Sign-In"
        case .apple: "Sign in with Apple"
        case .dev: "Dev Login"
        case .guestDemo: "Guest Demo"
        }
    }

    public var passportBadge: String {
        switch self {
        case .google: "✓ GOOGLE"
        case .apple: "✓ APPLE"
        case .dev: "✓ DEV"
        case .guestDemo: "GUEST DEMO"
        }
    }
}

public struct AeroUser: Codable, Equatable, Hashable, Sendable {
    public let id: String
    public let displayName: String
    public let email: String
    public let avatarUrl: String?

    public init(
        id: String,
        displayName: String,
        email: String,
        avatarUrl: String? = nil
    ) {
        self.id = id
        self.displayName = displayName
        self.email = email
        self.avatarUrl = avatarUrl
    }

    /// Validates an optional avatar URL string, permitting only well-formed `https://` URLs with a non-empty host.
    public static func verifiedHTTPSAvatarURL(from raw: String?) -> URL? {
        guard let trimmed = raw?.trimmingCharacters(in: .whitespacesAndNewlines),
              !trimmed.isEmpty,
              let url = URL(string: trimmed),
              url.scheme?.lowercased() == "https",
              let host = url.host(),
              !host.isEmpty
        else {
            return nil
        }
        return url
    }
}

public struct AuthSession: Codable, Equatable, Hashable, Sendable {
    public let user: AeroUser
    public let provider: AuthProvider
    public let isGuestDemo: Bool
    public let accessToken: String?
    public let expiresAtEpochMs: Int64?

    public init(
        user: AeroUser,
        provider: AuthProvider,
        isGuestDemo: Bool = false,
        accessToken: String? = nil,
        expiresAtEpochMs: Int64? = nil
    ) {
        self.user = user
        self.provider = provider
        self.isGuestDemo = isGuestDemo
        self.accessToken = accessToken
        self.expiresAtEpochMs = expiresAtEpochMs
    }

    public func isExpired(nowEpochMs: Int64 = Int64(Date().timeIntervalSince1970 * 1000)) -> Bool {
        guard let expiresAtEpochMs else { return false }
        return nowEpochMs >= expiresAtEpochMs
    }
}

/// Extensible sign-in request contract supporting Google OAuth ID token exchange,
/// future Apple Sign-In, Dev Login, and offline Guest Demo.
public enum AuthSignInRequest: Equatable, Sendable {
    case googleIdToken(String, avatarUrl: String? = nil)
    case appleIdToken(String)
    case devCredentials(email: String, displayName: String)
    case guestDemo
}

public enum AuthResult: Equatable, Sendable {
    case success(AuthSession)
    case cancelled
    case failure(String)
}

public struct PassportTripSummary: Equatable, Sendable {
    public let tripCount: Int
    public let cityCount: Int

    public init(tripCount: Int, cityCount: Int) {
        self.tripCount = tripCount
        self.cityCount = cityCount
    }
}
