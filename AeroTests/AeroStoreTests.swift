import XCTest
@testable import Aero

@MainActor
final class AeroStoreTests: XCTestCase {
    func testStartRestoresNonGuestSessionToProfile() async {
        let repo = FakeAuthRepository(restoredSession: FakeAuthRepository.sampleSession)
        let store = makeStore(authRepository: repo)

        await store.start()
        XCTAssertEqual(store.route, .profile(FakeAuthRepository.sampleSession))
    }

    func testContinueWithGoogleSuccessTransitionsToProfileAndPreventsDuplicateTaps() async {
        let repo = FakeAuthRepository(signInDelayNanoseconds: 60_000_000)
        let store = makeStore(authRepository: repo)

        store.continueWithGoogle()
        XCTAssertTrue(store.isSubmittingGoogle)

        // Duplicate tap ignored while submitting
        store.continueWithGoogle()

        try? await Task.sleep(nanoseconds: 150_000_000)
        XCTAssertFalse(store.isSubmittingGoogle)
        XCTAssertEqual(store.route, .profile(FakeAuthRepository.sampleSession))
    }

    func testContinueWithGoogleCancellationAndFailureSurfaceErrorBanner() async {
        let googleClient = FakeGoogleIDTokenClient(
            outcome: .cancelled(reason: "Google sign-in didn't complete.")
        )
        let store = makeStore(googleClient: googleClient)

        store.continueWithGoogle()
        try? await Task.sleep(nanoseconds: 30_000_000)

        XCTAssertEqual(store.route, .login)
        XCTAssertFalse(store.isSubmittingGoogle)
        XCTAssertEqual(store.errorMessage, "Google sign-in didn't complete.")

        store.dismissError()
        XCTAssertNil(store.errorMessage)
    }

    func testVerifyProtectedAPIUpdatesPassportMetricsAndBanner() async {
        let repo = FakeAuthRepository(
            restoredSession: FakeAuthRepository.sampleSession,
            tripSummaryResult: .success(PassportTripSummary(tripCount: 4, cityCount: 3))
        )
        let store = makeStore(authRepository: repo)
        await store.start()

        store.verifyProtectedAPI()
        try? await Task.sleep(nanoseconds: 40_000_000)

        XCTAssertFalse(store.isVerifyingApi)
        XCTAssertEqual(store.apiVerificationSucceeded, true)
        XCTAssertEqual(store.apiVerificationStatus, "GET /api/trips 200 OK • 4 trip(s) returned")
        XCTAssertEqual(store.passportStats, PassportStats(tripCount: 4, cityCount: 3, cachedMbLabel: "48.2 MB"))
    }

    func testExploreKyotoDemoAndNavigateBackFromProfilePreservesSession() async {
        let repo = FakeAuthRepository(restoredSession: FakeAuthRepository.sampleSession)
        let googleClient = FakeGoogleIDTokenClient()
        let store = makeStore(authRepository: repo, googleClient: googleClient)

        store.exploreKyotoDemo()
        try? await Task.sleep(nanoseconds: 30_000_000)
        XCTAssertEqual(store.route, .kyotoDemoPreview(returnToProfileSession: nil))

        store.backFromKyotoPreview()
        try? await Task.sleep(nanoseconds: 30_000_000)
        XCTAssertEqual(store.route, .login)
        let signOutCount = await repo.signOutCount
        XCTAssertEqual(signOutCount, 1)
        XCTAssertEqual(googleClient.clearCount, 1)

        // From Profile -> Trips -> Back returns cleanly to Profile without signing out
        await repo.signIn(.googleIdToken("token"))
        let store2 = makeStore(authRepository: repo)
        await store2.start()
        store2.navigateBackToTrips()
        XCTAssertEqual(store2.route, .kyotoDemoPreview(returnToProfileSession: FakeAuthRepository.sampleSession))
        store2.backFromKyotoPreview()
        XCTAssertEqual(store2.route, .profile(FakeAuthRepository.sampleSession))
    }

    func testPreferencesBiometricGateThemeUnitsAndCurrencyPersist() async {
        let prefsRepo = InMemoryPreferencesStore()
        let failingBio = FakeBiometricAuthenticator(result: .cancelled)
        let storeDenied = makeStore(preferencesRepo: prefsRepo, biometricAuth: failingBio)

        storeDenied.togglePreference(.biometricQrLock, enabled: true)
        try? await Task.sleep(nanoseconds: 30_000_000)
        XCTAssertFalse(storeDenied.preferences.biometricQrPassLock)
        XCTAssertEqual(storeDenied.apiVerificationSucceeded, false)

        let passingBio = FakeBiometricAuthenticator(result: .authenticated)
        let storeAllowed = makeStore(preferencesRepo: prefsRepo, biometricAuth: passingBio)

        storeAllowed.togglePreference(.biometricQrLock, enabled: true)
        try? await Task.sleep(nanoseconds: 30_000_000)
        XCTAssertTrue(storeAllowed.preferences.biometricQrPassLock)
        XCTAssertTrue(prefsRepo.loadPreferences().biometricQrPassLock)

        storeAllowed.togglePreference(.stripExifGps, enabled: false)
        XCTAssertFalse(storeAllowed.preferences.isDefaultSafe)

        storeAllowed.selectThemeMode(.light)
        XCTAssertEqual(storeAllowed.preferences.themeMode, .light)

        storeAllowed.cycleUnits()
        XCTAssertEqual(storeAllowed.preferences.units, .miles)

        storeAllowed.cycleCurrency()
        XCTAssertEqual(storeAllowed.preferences.currency, .jpy)
    }

    func testStartBackfillsGoogleAvatarAndProfileModelFiltersHTTPS() async {
        let photoURL = "https://lh3.googleusercontent.com/a/traveler=s192"
        let repo = FakeAuthRepository(restoredSession: FakeAuthRepository.sampleSession)
        let googleClient = FakeGoogleIDTokenClient(signedInAvatarURL: photoURL)
        let store = makeStore(authRepository: repo, googleClient: googleClient)

        await store.start()

        guard case let .profile(updatedSession) = store.route else {
            return XCTFail("Expected .profile route")
        }
        XCTAssertEqual(updatedSession.user.avatarUrl, photoURL)

        let model = buildProfileUIModel(
            session: updatedSession,
            preferences: store.preferences,
            passportStats: store.passportStats,
            isSyncing: false,
            syncSucceeded: nil,
            syncBannerMessage: nil
        )
        XCTAssertEqual(model.avatarURL?.absoluteString, photoURL)

        let insecureUser = AuthSession(
            user: AeroUser(id: "u2", displayName: "Insecure", email: "i@aero.app", avatarUrl: "http://bad.example/a.png"),
            provider: .google
        )
        let insecureModel = buildProfileUIModel(
            session: insecureUser,
            preferences: store.preferences,
            passportStats: store.passportStats,
            isSyncing: false,
            syncSucceeded: nil,
            syncBannerMessage: nil
        )
        XCTAssertNil(insecureModel.avatarURL)
    }

    func testContinueWithGoogleForwardsAvatarURLToRepository() async {
        let photoURL = "https://lh3.googleusercontent.com/a/signin=s192"
        let googleClient = FakeGoogleIDTokenClient(
            outcome: .success(idToken: "tok-123", avatarUrl: photoURL)
        )
        let repo = FakeAuthRepository()
        let store = makeStore(authRepository: repo, googleClient: googleClient)

        store.continueWithGoogle()
        try? await Task.sleep(nanoseconds: 40_000_000)

        let recorded = await repo.lastSignInRequest
        XCTAssertEqual(recorded, .googleIdToken("tok-123", avatarUrl: photoURL))
    }

    private func makeStore(
        authRepository: FakeAuthRepository = FakeAuthRepository(),
        googleClient: FakeGoogleIDTokenClient? = nil,
        preferencesRepo: InMemoryPreferencesStore = InMemoryPreferencesStore(),
        biometricAuth: FakeBiometricAuthenticator = FakeBiometricAuthenticator()
    ) -> AeroStore {
        AeroStore(
            authRepository: authRepository,
            googleIDTokenClient: googleClient ?? FakeGoogleIDTokenClient(),
            userPreferencesRepository: preferencesRepo,
            offlineCacheStatsProvider: FixedOfflineCacheStatsProvider(label: "48.2 MB"),
            biometricAuthenticator: biometricAuth
        )
    }
}
