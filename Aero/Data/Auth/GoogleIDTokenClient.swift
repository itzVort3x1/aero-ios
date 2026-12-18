import CryptoKit
import Foundation
import Security
#if canImport(UIKit)
import UIKit
#endif
#if canImport(GoogleSignIn)
import GoogleSignIn
#endif

/// Acquires a Google OAuth ID token targeted at `GOOGLE_WEB_CLIENT_ID` (`GIDServerClientID`)
/// using a cryptographically random SHA-256 nonce and preflight URL-scheme safety checks.
@MainActor
public final class GoogleSignInIDTokenClient: GoogleIDTokenProviding {
    private let environment: AppEnvironment

    public init(environment: AppEnvironment) {
        self.environment = environment
    }

    public func requestGoogleIDToken() async -> GoogleCredentialOutcome {
        guard !environment.googleWebClientID.isEmpty else {
            return .error(message: "Google Web Client ID is not configured in Config.xcconfig.")
        }

        guard !environment.googleIOSClientID.isEmpty,
              let expectedScheme = environment.expectedGoogleReversedScheme
        else {
            return .error(
                message: "Set GOOGLE_IOS_CLIENT_ID & GOOGLE_IOS_REVERSED_CLIENT_ID in Config.xcconfig (Google Cloud project 454321562817, bundle com.aero.travel)."
            )
        }

        guard environment.registeredURLSchemes.contains(expectedScheme) else {
            return .error(
                message: "URL scheme \(expectedScheme) is missing from Info.plist CFBundleURLTypes. Update Config.xcconfig to match your iOS OAuth Client ID."
            )
        }

        #if canImport(GoogleSignIn) && canImport(UIKit)
        guard let presentingVC = topPresentingViewController() else {
            return .error(message: "Unable to find active iOS window to present Google Sign-In.")
        }

        GIDSignIn.sharedInstance.configuration = GIDConfiguration(
            clientID: environment.googleIOSClientID,
            serverClientID: environment.googleWebClientID
        )

        guard let hashedNonce = generateSHA256Nonce() else {
            return .error(message: "Unable to generate cryptographic sign-in nonce.")
        }

        do {
            let result = try await GIDSignIn.sharedInstance.signIn(
                withPresenting: presentingVC,
                hint: nil,
                additionalScopes: nil,
                nonce: hashedNonce
            )
            guard let idToken = result.user.idToken?.tokenString, !idToken.isEmpty else {
                return .error(message: "Google Sign-In did not return an ID token.")
            }
            let avatarUrl = Self.verifiedHTTPSAvatarURL(for: result.user)
            return .success(idToken: idToken, avatarUrl: avatarUrl)
        } catch let error as NSError {
            if error.domain == kGIDSignInErrorDomain && error.code == GIDSignInError.canceled.rawValue {
                AeroLogger.auth.info("Google Sign-In cancelled by user")
                return .cancelled(reason: "Google sign-in didn't complete.")
            }
            AeroLogger.auth.warning("Google Sign-In failed with code \(error.code, privacy: .public)")
            return .error(message: error.localizedDescription)
        }
        #else
        return .error(
            message: "GoogleSignIn Swift package is not linked. Resolve SPM packages in Xcode and try again."
        )
        #endif
    }

    public func currentSignedInAvatarURL() async -> String? {
        guard environment.isGoogleSignInConfigured else {
            return nil
        }

        #if canImport(GoogleSignIn)
        if let currentUser = GIDSignIn.sharedInstance.currentUser,
           let avatar = Self.verifiedHTTPSAvatarURL(for: currentUser) {
            return avatar
        }

        if GIDSignIn.sharedInstance.configuration == nil {
            GIDSignIn.sharedInstance.configuration = GIDConfiguration(
                clientID: environment.googleIOSClientID,
                serverClientID: environment.googleWebClientID
            )
        }

        guard GIDSignIn.sharedInstance.hasPreviousSignIn() else {
            return nil
        }

        do {
            let restoredUser = try await GIDSignIn.sharedInstance.restorePreviousSignIn()
            return Self.verifiedHTTPSAvatarURL(for: restoredUser)
        } catch {
            return nil
        }
        #else
        return nil
        #endif
    }

    public func clearCredentialState() async {
        #if canImport(GoogleSignIn)
        GIDSignIn.sharedInstance.signOut()
        #endif
    }

    #if canImport(GoogleSignIn)
    private static func verifiedHTTPSAvatarURL(for user: GIDGoogleUser) -> String? {
        guard let profile = user.profile,
              profile.hasImage,
              let url = profile.imageURL(withDimension: 192),
              url.scheme?.lowercased() == "https"
        else {
            return nil
        }
        return url.absoluteString
    }
    #endif

    private func generateSHA256Nonce() -> String? {
        var bytes = [UInt8](repeating: 0, count: 32)
        let status = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        guard status == errSecSuccess else { return nil }
        let digest = SHA256.hash(data: Data(bytes))
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    #if canImport(UIKit)
    private func topPresentingViewController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
        let activeWindow = scenes
            .first { $0.activationState == .foregroundActive }?
            .windows
            .first(where: \.isKeyWindow)
            ?? scenes.flatMap(\.windows).first(where: \.isKeyWindow)
            ?? scenes.flatMap(\.windows).first

        var current = activeWindow?.rootViewController
        while let presented = current?.presentedViewController {
            current = presented
        }
        return current
    }
    #endif
}
