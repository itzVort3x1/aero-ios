import Foundation

/// Application dependency container wiring Keychain, hardened networking, Auth strategies,
/// preferences persistence, and LocalAuthentication biometrics.
@MainActor
public final class AeroAppContainer {
    public let environment: AppEnvironment
    public let authRepository: any AuthRepositoryProtocol
    public let googleIDTokenClient: any GoogleIDTokenProviding
    public let userPreferencesRepository: any UserPreferencesStoring
    public let offlineCacheStatsProvider: any OfflineCacheStatsProviding
    public let biometricAuthenticator: any BiometricAuthenticating

    public init(environment: AppEnvironment = .fromBundle()) {
        self.environment = environment

        let sessionStore = KeychainSessionStore()
        let errorParser = APIErrorParser()

        // Deferred box breaks the circular dependency between AeroNetworkClient and RemoteAuthRepository.
        final class RepositoryBox: @unchecked Sendable {
            var repository: RemoteAuthRepository?
        }
        let repoBox = RepositoryBox()

        let networkClient = AeroNetworkClient(
            baseURL: environment.apiBaseURL,
            appVersion: environment.appVersion,
            errorParser: errorParser,
            tokenProvider: {
                await repoBox.repository?.currentSession?.accessToken
            },
            onUnauthorized: {
                await repoBox.repository?.handleUnauthorized()
            }
        )

        let authAPI = RemoteAeroAuthAPI(networkClient: networkClient)
        let repository = RemoteAuthRepository(
            strategies: [
                RemoteGoogleAuthStrategy(authAPI: authAPI),
                RemoteAppleAuthStrategy(authAPI: authAPI),
                RemoteDevAuthStrategy(authAPI: authAPI),
                GuestDemoAuthStrategy()
            ],
            sessionStore: sessionStore,
            authAPI: authAPI,
            errorParser: errorParser
        )
        repoBox.repository = repository

        self.authRepository = repository
        self.googleIDTokenClient = GoogleSignInIDTokenClient(environment: environment)
        self.userPreferencesRepository = UserDefaultsPreferencesRepository()
        self.offlineCacheStatsProvider = SandboxOfflineCacheStatsProvider()
        self.biometricAuthenticator = LocalBiometricAuthenticator()
    }
}
