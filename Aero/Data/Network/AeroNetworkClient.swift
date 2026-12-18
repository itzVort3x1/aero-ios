import CryptoKit
import Foundation
import Security

/// Hardened URLSession delegate enforcing TLS trust, optional SPKI SHA-256 certificate pinning,
/// and strict redirect header stripping (never forwards `Authorization` across hosts or schemes).
public final class AeroURLSessionDelegate: NSObject, URLSessionDelegate, URLSessionTaskDelegate, Sendable {
    /// Optional SHA-256 base64 public-key hashes keyed by lowercase hostname.
    /// Leave empty for standard system-CA verification; populate with production pins when ready.
    public let pinnedPublicKeyHashesByHost: [String: Set<String>]

    public init(pinnedPublicKeyHashesByHost: [String: Set<String>] = [:]) {
        var normalized: [String: Set<String>] = [:]
        for (host, hashes) in pinnedPublicKeyHashesByHost {
            normalized[host.lowercased()] = hashes
        }
        self.pinnedPublicKeyHashesByHost = normalized
    }

    public func urlSession(
        _ session: URLSession,
        didReceive challenge: URLAuthenticationChallenge,
        completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
    ) {
        guard challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust,
              let serverTrust = challenge.protectionSpace.serverTrust
        else {
            completionHandler(.performDefaultHandling, nil)
            return
        }

        let host = challenge.protectionSpace.host.lowercased()
        var trustError: CFError?
        guard SecTrustEvaluateWithError(serverTrust, &trustError) else {
            AeroLogger.network.error("TLS trust evaluation failed for host \(host, privacy: .private)")
            completionHandler(.cancelAuthenticationChallenge, nil)
            return
        }

        if let expectedPins = pinnedPublicKeyHashesByHost[host], !expectedPins.isEmpty {
            let chain = (SecTrustCopyCertificateChain(serverTrust) as? [SecCertificate]) ?? []
            let matched = chain.contains { cert in
                guard let hash = publicKeySHA256Base64(for: cert) else { return false }
                return expectedPins.contains(hash)
            }
            guard matched else {
                AeroLogger.network.error("TLS pin mismatch for host \(host, privacy: .private)")
                completionHandler(.cancelAuthenticationChallenge, nil)
                return
            }
        }

        completionHandler(.useCredential, URLCredential(trust: serverTrust))
    }

    public func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest,
        completionHandler: @escaping (URLRequest?) -> Void
    ) {
        guard let originalURL = task.originalRequest?.url,
              let nextURL = request.url
        else {
            completionHandler(request)
            return
        }

        // Prevent cross-scheme downgrades or cross-host Bearer token leakage on redirects.
        if originalURL.scheme?.lowercased() == "https", nextURL.scheme?.lowercased() != "https" {
            completionHandler(nil)
            return
        }

        if originalURL.host()?.lowercased() != nextURL.host()?.lowercased() {
            var sanitized = request
            sanitized.setValue(nil, forHTTPHeaderField: "Authorization")
            completionHandler(sanitized)
            return
        }

        completionHandler(request)
    }

    private func publicKeySHA256Base64(for certificate: SecCertificate) -> String? {
        guard let publicKey = SecCertificateCopyKey(certificate),
              let keyData = SecKeyCopyExternalRepresentation(publicKey, nil) as Data?
        else {
            return nil
        }
        let digest = SHA256.hash(data: keyData)
        return Data(digest).base64EncodedString()
    }
}

/// Ephemeral, security-hardened HTTP client for AERO Spring Boot endpoints.
/// - Disables disk URLCache & cookies so JWTs/PII never land in SQLite `Cache.db`.
/// - Injects mobile telemetry headers without PII.
/// - Scopes `Authorization: Bearer` strictly to same-origin protected endpoints (excluding `/api/auth/`).
/// - Triggers `onUnauthorized` when a protected request receives HTTP 401.
public final class AeroNetworkClient: @unchecked Sendable {
    public let baseURL: URL
    private let appVersion: String
    private let session: URLSession
    private let errorParser: APIErrorParser
    private let tokenProvider: @Sendable () async -> String?
    private let onUnauthorized: @Sendable () async -> Void
    private let delegateHold: AeroURLSessionDelegate?

    public init(
        baseURL: URL,
        appVersion: String,
        urlSession: URLSession? = nil,
        pinnedPublicKeyHashesByHost: [String: Set<String>] = [:],
        errorParser: APIErrorParser = APIErrorParser(),
        tokenProvider: @escaping @Sendable () async -> String?,
        onUnauthorized: @escaping @Sendable () async -> Void = {}
    ) {
        self.baseURL = Self.normalizedBaseURL(baseURL)
        self.appVersion = appVersion
        self.errorParser = errorParser
        self.tokenProvider = tokenProvider
        self.onUnauthorized = onUnauthorized

        if let urlSession {
            self.session = urlSession
            self.delegateHold = nil
        } else {
            let configuration = URLSessionConfiguration.ephemeral
            // Render free tier can take 30-50s on cold wake-up.
            configuration.timeoutIntervalForRequest = 60
            configuration.timeoutIntervalForResource = 90
            configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
            configuration.urlCache = nil
            configuration.httpCookieStorage = nil
            configuration.httpShouldSetCookies = false
            configuration.tlsMinimumSupportedProtocolVersion = .TLSv12

            let delegate = AeroURLSessionDelegate(pinnedPublicKeyHashesByHost: pinnedPublicKeyHashesByHost)
            self.delegateHold = delegate
            self.session = URLSession(configuration: configuration, delegate: delegate, delegateQueue: nil)
        }
    }

    public func request<Response: Decodable>(
        path: String,
        method: String = "GET",
        body: (any Encodable)? = nil,
        decoder: JSONDecoder = JSONDecoder()
    ) async throws -> Response {
        let request = try await buildRequest(path: path, method: method, body: body)
        let sentBearer = request.value(forHTTPHeaderField: "Authorization") != nil
        let isAuthRoute = Self.isAuthPath(path)

        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await session.data(for: request)
        } catch let error as NSError {
            if error.domain == NSURLErrorDomain, error.code == NSURLErrorTimedOut {
                throw AeroAPIError.timeout
            }
            if error.domain == NSURLErrorDomain,
               [
                   NSURLErrorNotConnectedToInternet,
                   NSURLErrorCannotFindHost,
                   NSURLErrorCannotConnectToHost,
                   NSURLErrorNetworkConnectionLost,
                   NSURLErrorDNSLookupFailed
               ].contains(error.code) {
                throw AeroAPIError.offline
            }
            throw AeroAPIError.transport("Network error while contacting AERO server. Please retry.")
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw AeroAPIError.invalidResponse
        }

        guard (200 ... 299).contains(httpResponse.statusCode) else {
            if !isAuthRoute && sentBearer && httpResponse.statusCode == 401 {
                await onUnauthorized()
            }
            throw errorParser.parseHTTPFailure(statusCode: httpResponse.statusCode, data: data)
        }

        do {
            return try decoder.decode(Response.self, from: data)
        } catch {
            throw AeroAPIError.invalidResponse
        }
    }

    func buildRequest(
        path: String,
        method: String,
        body: (any Encodable)?
    ) async throws -> URLRequest {
        let trimmed = path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let url = baseURL.appendingPathComponent(trimmed)

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue(appVersion, forHTTPHeaderField: "X-App-Version")
        request.setValue("ios", forHTTPHeaderField: "X-Platform")
        request.setValue(Self.osVersionString, forHTTPHeaderField: "X-OS-Version")
        request.setValue(UUID().uuidString, forHTTPHeaderField: "X-Request-ID")

        if let body {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONEncoder().encode(AnyEncodable(body))
        }

        let isAuthRoute = Self.isAuthPath(path)
        let matchesHost = url.host()?.lowercased() == baseURL.host()?.lowercased()
        let isSecureOrLocal = url.scheme?.lowercased() == "https" || Self.isLocalhost(url.host())
        if !isAuthRoute && matchesHost && isSecureOrLocal, let token = await tokenProvider() {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        return request
    }

    private static func normalizedBaseURL(_ url: URL) -> URL {
        if url.absoluteString.hasSuffix("/") {
            return url
        }
        return URL(string: url.absoluteString + "/") ?? url
    }

    private static func isAuthPath(_ path: String) -> Bool {
        let clean = path.trimmingCharacters(in: CharacterSet(charactersIn: "/")).lowercased()
        return clean == "api/auth" || clean.hasPrefix("api/auth/")
    }

    private static func isLocalhost(_ host: String?) -> Bool {
        guard let lower = host?.lowercased() else { return false }
        return lower == "localhost" || lower == "127.0.0.1" || lower == "::1"
    }

    private static var osVersionString: String {
        ProcessInfo.processInfo.operatingSystemVersionString
    }
}

private struct AnyEncodable: Encodable {
    private let encodeClosure: (Encoder) throws -> Void

    init(_ wrapped: any Encodable) {
        self.encodeClosure = wrapped.encode
    }

    func encode(to encoder: Encoder) throws {
        try encodeClosure(encoder)
    }
}
