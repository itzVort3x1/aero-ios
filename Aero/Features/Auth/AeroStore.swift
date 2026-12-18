import Foundation
import Observation

/// Coordinates Google Sign-In, Keychain session restoration, user privacy/offline preferences,
/// biometric pass-lock gating, and AERO backend API verification.
@MainActor
@Observable
public final class AeroStore {
    public private(set) var route: AeroRoute = .login
    public private(set) var preferences: TravelPreferences
    public private(set) var passportStats: PassportStats
    public private(set) var isSubmittingGoogle = false
    public private(set) var errorMessage: String?
    public private(set) var isVerifyingApi = false
    public private(set) var apiVerificationStatus: String?
    public private(set) var apiVerificationSucceeded: Bool?
    public let backendHost: String

    private let authRepository: any AuthRepositoryProtocol
    private let googleIDTokenClient: any GoogleIDTokenProviding
    private let userPreferencesRepository: any UserPreferencesStoring
    private let offlineCacheStatsProvider: any OfflineCacheStatsProviding
    private let biometricAuthenticator: any BiometricAuthenticating

    private var hasStarted = false
    private var authTask: Task<Void, Never>?
    private var expiredListenerTask: Task<Void, Never>?

    public init(
        authRepository: any AuthRepositoryProtocol,
        googleIDTokenClient: any GoogleIDTokenProviding,
        userPreferencesRepository: any UserPreferencesStoring,
        offlineCacheStatsProvider: any OfflineCacheStatsProviding,
        biometricAuthenticator: any BiometricAuthenticating,
        backendHost: String = "aero-backend-muy9.onrender.com"
    ) {
        self.authRepository = authRepository
        self.googleIDTokenClient = googleIDTokenClient
        self.userPreferencesRepository = userPreferencesRepository
        self.offlineCacheStatsProvider = offlineCacheStatsProvider
        self.biometricAuthenticator = biometricAuthenticator
        self.backendHost = backendHost

        let initialPrefs = userPreferencesRepository.loadPreferences()
        self.preferences = initialPrefs
        self.passportStats = PassportStats(cachedMbLabel: offlineCacheStatsProvider.currentCachedMbLabel())
    }

    public func start() async {
        guard !hasStarted else { return }
        hasStarted = true

        expiredListenerTask = Task { [weak self] in
            guard let self else { return }
            for await reason in authRepository.sessionExpiredStream {
                if Task.isCancelled { break }
                authTask?.cancel()
                isSubmittingGoogle = false
                isVerifyingApi = false
                apiVerificationStatus = nil
                apiVerificationSucceeded = nil
                passportStats = PassportStats(cachedMbLabel: offlineCacheStatsProvider.currentCachedMbLabel())
                errorMessage = reason
                route = .login
            }
        }

        if let restored = await authRepository.restoreSession(), !restored.isGuestDemo {
            if case .login = route, !isSubmittingGoogle {
                route = .profile(restored)
            }
            if restored.provider == .google,
               restored.user.avatarUrl == nil,
               let resolvedAvatarURL = await googleIDTokenClient.currentSignedInAvatarURL(),
               let updated = await authRepository.updateAvatarURLIfMissing(resolvedAvatarURL) {
                if case .profile = route, !isSubmittingGoogle {
                    route = .profile(updated)
                }
            }
        }
    }

    public func continueWithGoogle() {
        guard !isSubmittingGoogle else { return }

        authTask?.cancel()
        isSubmittingGoogle = true
        errorMessage = nil

        authTask = Task { [weak self] in
            guard let self else { return }
            let outcome = await googleIDTokenClient.requestGoogleIDToken()
            if Task.isCancelled { return }

            switch outcome {
            case let .cancelled(reason):
                isSubmittingGoogle = false
                errorMessage = reason
                route = .login

            case let .error(message):
                isSubmittingGoogle = false
                errorMessage = message
                route = .login

            case let .success(idToken, avatarUrl):
                await exchangeGoogleTokenWithBackend(idToken, avatarUrl: avatarUrl)
            }
        }
    }

    private func exchangeGoogleTokenWithBackend(_ idToken: String, avatarUrl: String?) async {
        route = .authHandoff
        errorMessage = nil

        let result = await authRepository.signIn(.googleIdToken(idToken, avatarUrl: avatarUrl))
        if Task.isCancelled { return }

        switch result {
        case let .success(session):
            isSubmittingGoogle = false
            errorMessage = nil
            apiVerificationStatus = nil
            apiVerificationSucceeded = nil
            passportStats = PassportStats(cachedMbLabel: offlineCacheStatsProvider.currentCachedMbLabel())
            route = .profile(session)

        case .cancelled:
            isSubmittingGoogle = false
            errorMessage = nil
            route = .login

        case let .failure(message):
            isSubmittingGoogle = false
            errorMessage = message
            route = .login
        }
    }

    public func verifyProtectedAPI() {
        guard !isVerifyingApi else { return }

        Task { [weak self] in
            guard let self else { return }
            isVerifyingApi = true
            apiVerificationStatus = nil
            apiVerificationSucceeded = nil

            let cachedLabel = offlineCacheStatsProvider.currentCachedMbLabel()
            let result = await authRepository.fetchPassportTripSummary()

            switch result {
            case let .success(summary):
                isVerifyingApi = false
                apiVerificationSucceeded = true
                apiVerificationStatus = "GET /api/trips 200 OK • \(summary.tripCount) trip(s) returned"
                passportStats = PassportStats(
                    tripCount: summary.tripCount,
                    cityCount: summary.cityCount,
                    cachedMbLabel: cachedLabel
                )

            case let .failure(error):
                isVerifyingApi = false
                apiVerificationSucceeded = false
                apiVerificationStatus = APIErrorParser().toUserMessage(error)
                passportStats = PassportStats(
                    tripCount: passportStats.tripCount,
                    cityCount: passportStats.cityCount,
                    cachedMbLabel: cachedLabel
                )
            }
        }
    }

    public func dismissAPIStatus() {
        apiVerificationStatus = nil
        apiVerificationSucceeded = nil
    }

    public func navigateBackToTrips() {
        guard case let .profile(session) = route else { return }
        route = .kyotoDemoPreview(returnToProfileSession: session)
    }

    public func backFromKyotoPreview() {
        guard case let .kyotoDemoPreview(returnSession) = route else { return }
        if let returnSession {
            route = .profile(returnSession)
        } else {
            returnToLogin()
        }
    }

    public func exploreKyotoDemo() {
        guard !isSubmittingGoogle else { return }

        authTask?.cancel()
        Task { [weak self] in
            guard let self else { return }
            switch await authRepository.signIn(.guestDemo) {
            case .success:
                isSubmittingGoogle = false
                errorMessage = nil
                route = .kyotoDemoPreview(returnToProfileSession: nil)

            case .cancelled:
                break

            case let .failure(message):
                isSubmittingGoogle = false
                errorMessage = message
                route = .login
            }
        }
    }

    public func returnToLogin() {
        authTask?.cancel()
        Task { [weak self] in
            guard let self else { return }
            await authRepository.signOut()
            await googleIDTokenClient.clearCredentialState()
        }
        isSubmittingGoogle = false
        isVerifyingApi = false
        errorMessage = nil
        apiVerificationStatus = nil
        apiVerificationSucceeded = nil
        passportStats = PassportStats(cachedMbLabel: offlineCacheStatsProvider.currentCachedMbLabel())
        route = .login
    }

    public func dismissError() {
        errorMessage = nil
    }

    public func toggleTheme(currentlyDark: Bool) {
        selectThemeMode(currentlyDark ? .light : .dark)
    }

    public func selectThemeMode(_ mode: AeroThemeMode) {
        updatePreferences { $0.themeMode = mode }
    }

    public func togglePreference(_ key: AeroToggleKey, enabled: Bool) {
        if key == .biometricQrLock && enabled {
            Task { [weak self] in
                guard let self else { return }
                let result = await biometricAuthenticator.authenticate(
                    reason: "Authenticate to lock locally cached offline boarding passes."
                )
                switch result {
                case .authenticated:
                    updatePreferences { $0 = $0.withToggle(.biometricQrLock, enabled: true) }
                    apiVerificationSucceeded = true
                    apiVerificationStatus = "Biometric QR Pass Lock enabled."
                case .cancelled:
                    apiVerificationSucceeded = false
                    apiVerificationStatus = "Biometric verification cancelled."
                case let .unavailable(reason), let .failed(reason):
                    apiVerificationSucceeded = false
                    apiVerificationStatus = reason
                }
            }
            return
        }

        updatePreferences { $0 = $0.withToggle(key, enabled: enabled) }
    }

    public func cycleUnits() {
        updatePreferences { $0.units = $0.units.next() }
    }

    public func cycleCurrency() {
        updatePreferences { $0.currency = $0.currency.next() }
    }

    private func updatePreferences(_ mutate: (inout TravelPreferences) -> Void) {
        var next = preferences
        mutate(&next)
        preferences = next
        userPreferencesRepository.savePreferences(next)
    }
}
