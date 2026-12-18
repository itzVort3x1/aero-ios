import Foundation
@testable import Aero

final class InMemoryKeychainStorage: KeychainItemStoring, @unchecked Sendable {
    private let lock = NSLock()
    private var entries: [String: Data] = [:]
    var simulateDeviceLocked = false

    func rawEntry(service: String, account: String) -> Data? {
        lock.lock()
        defer { lock.unlock() }
        return entries["\(service)::\(account)"]
    }

    func seedRawEntry(_ data: Data, service: String, account: String) {
        lock.lock()
        defer { lock.unlock() }
        entries["\(service)::\(account)"] = data
    }

    func readData(service: String, account: String) -> KeychainReadResult {
        lock.lock()
        defer { lock.unlock() }
        if simulateDeviceLocked {
            return .interactionNotAllowed
        }
        guard let data = entries["\(service)::\(account)"] else {
            return .notFound
        }
        return .found(data)
    }

    func saveData(_ data: Data, service: String, account: String) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        entries["\(service)::\(account)"] = data
        return true
    }

    func deleteData(service: String, account: String) {
        lock.lock()
        defer { lock.unlock() }
        entries.removeValue(forKey: "\(service)::\(account)")
    }
}

actor InMemorySessionStore: SessionStoring {
    private var stored: AuthSession?

    init(initial: AuthSession? = nil) {
        self.stored = initial
    }

    func loadSession() async -> AuthSession? {
        stored
    }

    func saveSession(_ session: AuthSession) async {
        stored = session
    }

    func clearSession() async {
        stored = nil
    }
}

@MainActor
final class FakeGoogleIDTokenClient: GoogleIDTokenProviding {
    var outcome: GoogleCredentialOutcome
    var signedInAvatarURL: String?
    var clearCount = 0

    init(
        outcome: GoogleCredentialOutcome = .success(idToken: "google-id-token-test"),
        signedInAvatarURL: String? = nil
    ) {
        self.outcome = outcome
        self.signedInAvatarURL = signedInAvatarURL
    }

    func requestGoogleIDToken() async -> GoogleCredentialOutcome {
        outcome
    }

    func currentSignedInAvatarURL() async -> String? {
        signedInAvatarURL
    }

    func clearCredentialState() async {
        clearCount += 1
    }
}

struct FakeBiometricAuthenticator: BiometricAuthenticating {
    let result: BiometricAuthResult

    init(result: BiometricAuthResult = .authenticated) {
        self.result = result
    }

    func authenticate(reason: String) async -> BiometricAuthResult {
        result
    }
}

final class InMemoryPreferencesStore: UserPreferencesStoring, @unchecked Sendable {
    private let lock = NSLock()
    private var value: TravelPreferences

    init(initial: TravelPreferences = TravelPreferences()) {
        self.value = initial
    }

    func loadPreferences() -> TravelPreferences {
        lock.lock()
        defer { lock.unlock() }
        return value
    }

    func savePreferences(_ preferences: TravelPreferences) {
        lock.lock()
        defer { lock.unlock() }
        value = preferences
    }
}

actor FakeAuthRepository: AuthRepositoryProtocol {
    var storedSession: AuthSession?
    var signInResult: AuthResult
    var tripSummaryResult: Result<PassportTripSummary, Error>
    var signOutCount = 0
    var signInDelayNanoseconds: UInt64 = 0
    var lastSignInRequest: AuthSignInRequest?

    private let continuation: AsyncStream<String>.Continuation
    nonisolated let sessionExpiredStream: AsyncStream<String>

    init(
        restoredSession: AuthSession? = nil,
        signInResult: AuthResult = .success(FakeAuthRepository.sampleSession),
        tripSummaryResult: Result<PassportTripSummary, Error> = .success(PassportTripSummary(tripCount: 3, cityCount: 2)),
        signInDelayNanoseconds: UInt64 = 0
    ) {
        self.storedSession = restoredSession
        self.signInResult = signInResult
        self.tripSummaryResult = tripSummaryResult
        self.signInDelayNanoseconds = signInDelayNanoseconds

        var cont: AsyncStream<String>.Continuation!
        self.sessionExpiredStream = AsyncStream { cont = $0 }
        self.continuation = cont
    }

    var currentSession: AuthSession? {
        storedSession
    }

    func restoreSession() async -> AuthSession? {
        storedSession
    }

    func signIn(_ request: AuthSignInRequest) async -> AuthResult {
        lastSignInRequest = request
        if signInDelayNanoseconds > 0 {
            try? await Task.sleep(nanoseconds: signInDelayNanoseconds)
        }
        if case .guestDemo = request {
            return .success(
                AuthSession(
                    user: AeroUser(id: "guest", displayName: "Kyoto Guest", email: "Offline Read-Only Preview"),
                    provider: .guestDemo,
                    isGuestDemo: true
                )
            )
        }
        if case let .success(session) = signInResult {
            storedSession = session
        }
        return signInResult
    }

    func updateAvatarURLIfMissing(_ avatarUrl: String) async -> AuthSession? {
        guard let session = storedSession,
              !session.isGuestDemo,
              session.user.avatarUrl == nil
        else {
            return storedSession
        }
        let updated = AuthSession(
            user: AeroUser(
                id: session.user.id,
                displayName: session.user.displayName,
                email: session.user.email,
                avatarUrl: avatarUrl
            ),
            provider: session.provider,
            isGuestDemo: session.isGuestDemo,
            accessToken: session.accessToken,
            expiresAtEpochMs: session.expiresAtEpochMs
        )
        storedSession = updated
        return updated
    }

    func fetchPassportTripSummary() async -> Result<PassportTripSummary, Error> {
        tripSummaryResult
    }

    func verifyAuthenticatedTrips() async -> Result<Int, Error> {
        tripSummaryResult.map(\.tripCount)
    }

    func handleUnauthorized() async {
        storedSession = nil
        continuation.yield(RemoteAuthRepository.sessionExpiredMessage)
    }

    func signOut() async {
        signOutCount += 1
        storedSession = nil
    }

    static let sampleSession = AuthSession(
        user: AeroUser(
            id: "8f2b0d30-2c44-4fa9-9f7e-48a8e3828200",
            displayName: "Sarah Lin",
            email: "sarah.lin@gmail.com"
        ),
        provider: .google,
        isGuestDemo: false,
        accessToken: "jwt.sample.token",
        expiresAtEpochMs: Int64(Date().timeIntervalSince1970 * 1000) + 600_000
    )
}
