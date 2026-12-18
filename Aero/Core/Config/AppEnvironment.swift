import Foundation

/// Immutable build-time configuration resolved from `Info.plist` / `Config.xcconfig`.
public struct AppEnvironment: Sendable {
    public let apiBaseURL: URL
    public let googleWebClientID: String
    public let googleIOSClientID: String
    public let appVersion: String
    public let registeredURLSchemes: Set<String>

    public init(
        apiBaseURL: URL,
        googleWebClientID: String,
        googleIOSClientID: String,
        appVersion: String,
        registeredURLSchemes: Set<String>
    ) {
        self.apiBaseURL = Self.validatedBaseURL(apiBaseURL)
        self.googleWebClientID = googleWebClientID.trimmingCharacters(in: .whitespacesAndNewlines)
        self.googleIOSClientID = googleIOSClientID.trimmingCharacters(in: .whitespacesAndNewlines)
        self.appVersion = appVersion.isEmpty ? "1.0.0" : appVersion
        self.registeredURLSchemes = Set(registeredURLSchemes.map { $0.lowercased() })
    }

    public var backendHostDisplay: String {
        apiBaseURL.host() ?? apiBaseURL.absoluteString
    }

    /// Reversed Google iOS client ID scheme expected in `CFBundleURLTypes`.
    public var expectedGoogleReversedScheme: String? {
        let suffix = ".apps.googleusercontent.com"
        guard !googleIOSClientID.isEmpty, googleIOSClientID.hasSuffix(suffix) else {
            return nil
        }
        let clientPrefix = String(googleIOSClientID.dropLast(suffix.count))
        guard !clientPrefix.isEmpty else { return nil }
        return "com.googleusercontent.apps.\(clientPrefix)".lowercased()
    }

    public var isGoogleSignInConfigured: Bool {
        guard !googleWebClientID.isEmpty,
              let scheme = expectedGoogleReversedScheme,
              scheme != "com.googleusercontent.apps.unconfigured"
        else {
            return false
        }
        return registeredURLSchemes.contains(scheme)
    }

    public static func fromBundle(_ bundle: Bundle = .main) -> AppEnvironment {
        let rawBaseURL = (bundle.object(forInfoDictionaryKey: "AEROAPIBaseURL") as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let parsedURL = URL(string: rawBaseURL)
            ?? URL(string: "https://aero-backend-muy9.onrender.com/")!

        let webClientID = bundle.object(forInfoDictionaryKey: "GIDServerClientID") as? String ?? ""
        let iosClientID = bundle.object(forInfoDictionaryKey: "GIDClientID") as? String ?? ""
        let version = bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"

        var schemes: Set<String> = []
        if let urlTypes = bundle.object(forInfoDictionaryKey: "CFBundleURLTypes") as? [[String: Any]] {
            for item in urlTypes {
                if let list = item["CFBundleURLSchemes"] as? [String] {
                    schemes.formUnion(list)
                }
            }
        }

        return AppEnvironment(
            apiBaseURL: parsedURL,
            googleWebClientID: webClientID,
            googleIOSClientID: iosClientID,
            appVersion: version,
            registeredURLSchemes: schemes
        )
    }

    /// Rejects insecure `http://` for any non-local host so bearer tokens never traverse cleartext networks.
    private static func validatedBaseURL(_ url: URL) -> URL {
        let scheme = url.scheme?.lowercased()
        let host = url.host()?.lowercased() ?? ""
        let isLocalhost = host == "localhost" || host == "127.0.0.1" || host == "::1"
        if scheme == "https" || (scheme == "http" && isLocalhost) {
            return url
        }
        return URL(string: "https://aero-backend-muy9.onrender.com/")!
    }
}
