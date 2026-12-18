import Foundation

/// Exchanges a Google ID token for a 7-day AERO JWT via `POST /api/auth/google`.
public struct RemoteGoogleAuthStrategy: AuthProviderStrategy {
    private let authAPI: any AeroAuthAPIProtocol

    public init(authAPI: any AeroAuthAPIProtocol) {
        self.authAPI = authAPI
    }

    public func supports(_ request: AuthSignInRequest) -> Bool {
        if case .googleIdToken = request { return true }
        return false
    }

    public func authenticate(_ request: AuthSignInRequest) async -> AuthResult {
        guard case let .googleIdToken(idToken, avatarUrl) = request else {
            return .failure("Invalid Google sign-in request.")
        }
        do {
            let response = try await authAPI.loginWithGoogle(idToken: idToken)
            return .success(response.toAuthSession(provider: .google, fallbackAvatarUrl: avatarUrl))
        } catch {
            return .failure(APIErrorParser().toUserMessage(error))
        }
    }
}

/// Extensible strategy ready for Sign in with Apple via `POST /api/auth/oauth/apple`.
public struct RemoteAppleAuthStrategy: AuthProviderStrategy {
    private let authAPI: any AeroAuthAPIProtocol

    public init(authAPI: any AeroAuthAPIProtocol) {
        self.authAPI = authAPI
    }

    public func supports(_ request: AuthSignInRequest) -> Bool {
        if case .appleIdToken = request { return true }
        return false
    }

    public func authenticate(_ request: AuthSignInRequest) async -> AuthResult {
        guard case let .appleIdToken(idToken) = request else {
            return .failure("Invalid Apple sign-in request.")
        }
        do {
            let response = try await authAPI.loginWithProvider("apple", idToken: idToken)
            return .success(response.toAuthSession(provider: .apple))
        } catch {
            return .failure(APIErrorParser().toUserMessage(error))
        }
    }
}

/// Optional strategy for local/debug development login via `POST /api/auth/dev-login`.
public struct RemoteDevAuthStrategy: AuthProviderStrategy {
    private let authAPI: any AeroAuthAPIProtocol

    public init(authAPI: any AeroAuthAPIProtocol) {
        self.authAPI = authAPI
    }

    public func supports(_ request: AuthSignInRequest) -> Bool {
        if case .devCredentials = request { return true }
        return false
    }

    public func authenticate(_ request: AuthSignInRequest) async -> AuthResult {
        guard case let .devCredentials(email, displayName) = request else {
            return .failure("Invalid dev login request.")
        }
        do {
            let response = try await authAPI.devLogin(email: email, displayName: displayName)
            return .success(response.toAuthSession(provider: .dev))
        } catch {
            return .failure(APIErrorParser().toUserMessage(error))
        }
    }
}

/// Local read-only Kyoto Demo strategy requiring zero network or credentials.
public struct GuestDemoAuthStrategy: AuthProviderStrategy {
    public init() {}

    public func supports(_ request: AuthSignInRequest) -> Bool {
        if case .guestDemo = request { return true }
        return false
    }

    public func authenticate(_ request: AuthSignInRequest) async -> AuthResult {
        let session = AuthSession(
            user: AeroUser(
                id: "guest-kyoto-demo",
                displayName: "Kyoto Guest",
                email: "Offline Read-Only Preview"
            ),
            provider: .guestDemo,
            isGuestDemo: true
        )
        return .success(session)
    }
}

/// Coordinates authentication strategies, Keychain token persistence, and `401` auto-purge.
public actor RemoteAuthRepository: AuthRepositoryProtocol {
    public static let sessionExpiredMessage =
        "Your AERO session expired or was rejected. Please sign in again."

    private let strategies: [any AuthProviderStrategy]
    private let sessionStore: any SessionStoring
    private let authAPI: any AeroAuthAPIProtocol
    private let errorParser: APIErrorParser

    private var activeSession: AuthSession?
    private let expiredContinuation: AsyncStream<String>.Continuation
    public nonisolated let sessionExpiredStream: AsyncStream<String>

    public init(
        strategies: [any AuthProviderStrategy],
        sessionStore: any SessionStoring,
        authAPI: any AeroAuthAPIProtocol,
        errorParser: APIErrorParser = APIErrorParser()
    ) {
        self.strategies = strategies
        self.sessionStore = sessionStore
        self.authAPI = authAPI
        self.errorParser = errorParser

        var capturedContinuation: AsyncStream<String>.Continuation!
        self.sessionExpiredStream = AsyncStream { continuation in
            capturedContinuation = continuation
        }
        self.expiredContinuation = capturedContinuation
    }

    public var currentSession: AuthSession? {
        activeSession
    }

    public func restoreSession() async -> AuthSession? {
        guard let stored = await sessionStore.loadSession() else {
            activeSession = nil
            return nil
        }

        if stored.isExpired() {
            await sessionStore.clearSession()
            activeSession = nil
            return nil
        }

        activeSession = stored
        return stored
    }

    public func signIn(_ request: AuthSignInRequest) async -> AuthResult {
        guard let strategy = strategies.first(where: { $0.supports(request) }) else {
            return .failure("Unsupported sign-in method.")
        }

        let result = await strategy.authenticate(request)
        if case let .success(session) = result {
            if session.isGuestDemo {
                await sessionStore.clearSession()
            } else {
                await sessionStore.saveSession(session)
            }
            activeSession = session
        }
        return result
    }

    public func fetchPassportTripSummary() async -> Result<PassportTripSummary, Error> {
        do {
            let trips = try await authAPI.listMyTrips()
            let distinctCities = Set(
                trips.map { $0.destination.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
                    .filter { !$0.isEmpty }
            ).count
            return .success(PassportTripSummary(tripCount: trips.count, cityCount: distinctCities))
        } catch is CancellationError {
            return .failure(CancellationError())
        } catch let apiError as AeroAPIError {
            if apiError.statusCode == 401 {
                await handleUnauthorized()
            }
            return .failure(apiError)
        } catch {
            return .failure(error)
        }
    }

    public func verifyAuthenticatedTrips() async -> Result<Int, Error> {
        await fetchPassportTripSummary().map(\.tripCount)
    }

    public func handleUnauthorized() async {
        let hadAuthenticatedSession = activeSession != nil && activeSession?.isGuestDemo == false
        activeSession = nil
        await sessionStore.clearSession()
        if hadAuthenticatedSession {
            expiredContinuation.yield(Self.sessionExpiredMessage)
        }
    }

    public func updateAvatarURLIfMissing(_ avatarUrl: String) async -> AuthSession? {
        guard let sanitized = AeroUser.verifiedHTTPSAvatarURL(from: avatarUrl)?.absoluteString,
              let existing = activeSession,
              !existing.isGuestDemo,
              existing.user.avatarUrl == nil
        else {
            return activeSession
        }

        let updatedUser = AeroUser(
            id: existing.user.id,
            displayName: existing.user.displayName,
            email: existing.user.email,
            avatarUrl: sanitized
        )
        let updatedSession = AuthSession(
            user: updatedUser,
            provider: existing.provider,
            isGuestDemo: existing.isGuestDemo,
            accessToken: existing.accessToken,
            expiresAtEpochMs: existing.expiresAtEpochMs
        )
        activeSession = updatedSession
        await sessionStore.saveSession(updatedSession)
        return updatedSession
    }

    public func signOut() async {
        activeSession = nil
        await sessionStore.clearSession()
    }
}

private extension AuthResponseDTO {
    func toAuthSession(provider: AuthProvider, fallbackAvatarUrl: String? = nil) -> AuthSession {
        let resolvedAvatarUrl = AeroUser.verifiedHTTPSAvatarURL(from: avatarUrl)?.absoluteString
            ?? AeroUser.verifiedHTTPSAvatarURL(from: fallbackAvatarUrl)?.absoluteString
        return AuthSession(
            user: AeroUser(
                id: userId,
                displayName: displayName,
                email: email,
                avatarUrl: resolvedAvatarUrl
            ),
            provider: provider,
            isGuestDemo: false,
            accessToken: accessToken,
            expiresAtEpochMs: JWTExpiryDecoder.decodeExpiryEpochMs(jwt: accessToken)
        )
    }
}
