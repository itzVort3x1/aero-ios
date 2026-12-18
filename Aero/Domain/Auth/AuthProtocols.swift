import Foundation

/// Strategy contract for individual authentication providers (Google, Apple, Dev Login, Guest Demo).
public protocol AuthProviderStrategy: Sendable {
    func supports(_ request: AuthSignInRequest) -> Bool
    func authenticate(_ request: AuthSignInRequest) async -> AuthResult
}

/// Secure persistence boundary for the active AERO session and JWT.
public protocol SessionStoring: Sendable {
    func loadSession() async -> AuthSession?
    func saveSession(_ session: AuthSession) async
    func clearSession() async
}

public enum GoogleCredentialOutcome: Equatable, Sendable {
    case success(idToken: String, avatarUrl: String? = nil)
    case cancelled(reason: String?)
    case error(message: String)
}

/// Port retrieving and clearing Google ID tokens from the platform OAuth UI.
@MainActor
public protocol GoogleIDTokenProviding: AnyObject {
    func requestGoogleIDToken() async -> GoogleCredentialOutcome
    func currentSignedInAvatarURL() async -> String?
    func clearCredentialState() async
}

/// Repository port managing the active AERO session independently of UI or URLSession transport.
public protocol AuthRepositoryProtocol: Sendable {
    var currentSession: AuthSession? { get async }
    var sessionExpiredStream: AsyncStream<String> { get }

    func restoreSession() async -> AuthSession?
    func signIn(_ request: AuthSignInRequest) async -> AuthResult
    func updateAvatarURLIfMissing(_ avatarUrl: String) async -> AuthSession?
    func fetchPassportTripSummary() async -> Result<PassportTripSummary, Error>
    func verifyAuthenticatedTrips() async -> Result<Int, Error>
    func handleUnauthorized() async
    func signOut() async
}
