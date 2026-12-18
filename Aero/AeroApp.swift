import SwiftUI
#if canImport(GoogleSignIn)
import GoogleSignIn
#endif

@main
public struct AeroApp: App {
    @State private var container: AeroAppContainer
    @State private var store: AeroStore

    public init() {
        let appContainer = AeroAppContainer()
        _container = State(initialValue: appContainer)
        _store = State(
            initialValue: AeroStore(
                authRepository: appContainer.authRepository,
                googleIDTokenClient: appContainer.googleIDTokenClient,
                userPreferencesRepository: appContainer.userPreferencesRepository,
                offlineCacheStatsProvider: appContainer.offlineCacheStatsProvider,
                biometricAuthenticator: appContainer.biometricAuthenticator,
                backendHost: appContainer.environment.backendHostDisplay
            )
        )
    }

    public var body: some Scene {
        WindowGroup {
            AeroRootView(store: store)
                .task {
                    await store.start()
                }
                .onOpenURL { url in
                    #if canImport(GoogleSignIn)
                    _ = GIDSignIn.sharedInstance.handle(url)
                    #endif
                }
        }
    }
}

public struct AeroRootView: View {
    @Environment(\.colorScheme) private var systemColorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let store: AeroStore

    public init(store: AeroStore) {
        self.store = store
    }

    private var resolvedIsDark: Bool {
        switch store.preferences.themeMode {
        case .system: systemColorScheme == .dark
        case .dark: true
        case .light: false
        }
    }

    private var isSensitiveSessionVisible: Bool {
        if case .profile = store.route { return true }
        return false
    }

    public var body: some View {
        AeroThemeContainer(themeMode: store.preferences.themeMode) {
            Group {
                switch store.route {
                case .login:
                    LoginView(
                        isSubmittingGoogle: store.isSubmittingGoogle,
                        errorMessage: store.errorMessage,
                        onDismissError: { store.dismissError() },
                        onContinueWithGoogle: { store.continueWithGoogle() },
                        onExploreKyotoDemo: { store.exploreKyotoDemo() },
                        onToggleTheme: { store.toggleTheme(currentlyDark: resolvedIsDark) }
                    )

                case .authHandoff:
                    SkeletonHandoffView(
                        backendHost: store.backendHost,
                        onToggleTheme: { store.toggleTheme(currentlyDark: resolvedIsDark) }
                    )

                case let .profile(session):
                    ProfileView(
                        session: session,
                        preferences: store.preferences,
                        passportStats: store.passportStats,
                        isVerifyingApi: store.isVerifyingApi,
                        apiVerificationStatus: store.apiVerificationStatus,
                        apiVerificationSucceeded: store.apiVerificationSucceeded,
                        onNavigateBackToTrips: { store.navigateBackToTrips() },
                        onVerifyProtectedApi: { store.verifyProtectedAPI() },
                        onDismissApiStatus: { store.dismissAPIStatus() },
                        onTogglePreference: { key, enabled in store.togglePreference(key, enabled: enabled) },
                        onSelectThemeMode: { mode in store.selectThemeMode(mode) },
                        onCycleUnits: { store.cycleUnits() },
                        onCycleCurrency: { store.cycleCurrency() },
                        onSignOut: { store.returnToLogin() }
                    )

                case let .kyotoDemoPreview(returnSession):
                    KyotoDemoPreviewView(
                        backButtonTitle: returnSession == nil ? "Back to Sign In" : "Back to Profile",
                        onBack: { store.backFromKyotoPreview() },
                        onToggleTheme: { store.toggleTheme(currentlyDark: resolvedIsDark) }
                    )
                }
            }
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: store.route)
            .aeroPrivacySnapshotShield(when: isSensitiveSessionVisible)
        }
    }
}
