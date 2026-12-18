import Foundation
import XCTest
@testable import Aero

final class JwtAndNetworkSecurityTests: XCTestCase {
    func testJWTExpiryDecoderExtractsMillisecondsAndRejectsMalformed() {
        let expSeconds: Int64 = 1_900_000_000
        let header = Data(#"{"alg":"HS256","typ":"JWT"}"#.utf8).base64URLEncoded()
        let payload = Data(#"{"sub":"u1","exp":\#(expSeconds)}"#.utf8).base64URLEncoded()
        let jwt = "\(header).\(payload).sig"

        XCTAssertEqual(JWTExpiryDecoder.decodeExpiryEpochMs(jwt: jwt), expSeconds * 1000)
        XCTAssertNil(JWTExpiryDecoder.decodeExpiryEpochMs(jwt: "not-a-jwt"))
        XCTAssertNil(JWTExpiryDecoder.decodeExpiryEpochMs(jwt: "a.!!!invalid!!!.c"))
    }

    func testAppEnvironmentRejectsInsecureRemoteHTTPAndValidatesGoogleScheme() {
        let insecureEnv = AppEnvironment(
            apiBaseURL: URL(string: "http://evil.example.com/")!,
            googleWebClientID: "web-client.apps.googleusercontent.com",
            googleIOSClientID: "12345-abc.apps.googleusercontent.com",
            appVersion: "1.0.0",
            registeredURLSchemes: ["com.googleusercontent.apps.12345-abc"]
        )

        XCTAssertEqual(insecureEnv.apiBaseURL.scheme, "https")
        XCTAssertEqual(insecureEnv.backendHostDisplay, "aero-backend-muy9.onrender.com")
        XCTAssertTrue(insecureEnv.isGoogleSignInConfigured)

        let localEnv = AppEnvironment(
            apiBaseURL: URL(string: "http://localhost:8080/")!,
            googleWebClientID: "web-client.apps.googleusercontent.com",
            googleIOSClientID: "",
            appVersion: "1.0.0",
            registeredURLSchemes: []
        )
        XCTAssertEqual(localEnv.apiBaseURL.absoluteString, "http://localhost:8080/")
        XCTAssertFalse(localEnv.isGoogleSignInConfigured)
    }

    func testRedirectDelegateStripsAuthAcrossHostsAndBlocksHTTPDowngrade() {
        let delegate = AeroURLSessionDelegate()
        let config = URLSessionConfiguration.ephemeral
        let dummySession = URLSession(configuration: config)

        let originalURL = URL(string: "https://aero-backend-muy9.onrender.com/api/trips")!
        var originalReq = URLRequest(url: originalURL)
        originalReq.setValue("Bearer secret-jwt", forHTTPHeaderField: "Authorization")

        let task = dummySession.dataTask(with: originalReq)
        let response = HTTPURLResponse(
            url: originalURL,
            statusCode: 302,
            httpVersion: "HTTP/1.1",
            headerFields: nil
        )!

        // 1. Cross-host redirect must strip Authorization header
        var crossHostReq = URLRequest(url: URL(string: "https://other.example.com/hook")!)
        crossHostReq.setValue("Bearer secret-jwt", forHTTPHeaderField: "Authorization")
        let crossHostExp = expectation(description: "cross host redirect")
        delegate.urlSession(
            dummySession,
            task: task,
            willPerformHTTPRedirection: response,
            newRequest: crossHostReq
        ) { redirected in
            XCTAssertNotNil(redirected)
            XCTAssertNil(redirected?.value(forHTTPHeaderField: "Authorization"))
            crossHostExp.fulfill()
        }

        // 2. HTTPS -> HTTP downgrade redirect must be cancelled
        let downgradeReq = URLRequest(url: URL(string: "http://aero-backend-muy9.onrender.com/api/trips")!)
        let downgradeExp = expectation(description: "downgrade redirect")
        delegate.urlSession(
            dummySession,
            task: task,
            willPerformHTTPRedirection: response,
            newRequest: downgradeReq
        ) { redirected in
            XCTAssertNil(redirected)
            downgradeExp.fulfill()
        }

        wait(for: [crossHostExp, downgradeExp], timeout: 1.0)
        dummySession.invalidateAndCancel()
    }

    func testNetworkClientScopesBearerAndAttachesIOSTelemetryHeaders() async throws {
        let client = AeroNetworkClient(
            baseURL: URL(string: "https://aero-backend-muy9.onrender.com/")!,
            appVersion: "1.0.0-test",
            tokenProvider: { "jwt-secret" }
        )

        let authRequest = try await client.buildRequest(path: "api/auth/google", method: "POST", body: nil)
        XCTAssertNil(authRequest.value(forHTTPHeaderField: "Authorization"))
        XCTAssertEqual(authRequest.value(forHTTPHeaderField: "X-Platform"), "ios")
        XCTAssertEqual(authRequest.value(forHTTPHeaderField: "X-App-Version"), "1.0.0-test")
        XCTAssertNotNil(authRequest.value(forHTTPHeaderField: "X-Request-ID"))

        let tripsRequest = try await client.buildRequest(path: "api/trips", method: "GET", body: nil)
        XCTAssertEqual(tripsRequest.value(forHTTPHeaderField: "Authorization"), "Bearer jwt-secret")
    }

    func testAPIErrorParserMapsNetworkAndServerErrors() {
        let parser = APIErrorParser()
        XCTAssertTrue(parser.toUserMessage(URLError(.timedOut)).contains("waking up"))
        XCTAssertTrue(parser.toUserMessage(URLError(.notConnectedToInternet)).contains("No internet"))

        let jsonError = Data(#"{"code":"SERVICE_UNAVAILABLE","message":"GOOGLE_CLIENT_ID is not configured"}"#.utf8)
        let parsed = parser.parseHTTPFailure(statusCode: 503, data: jsonError)
        XCTAssertEqual(parsed.errorDescription, "GOOGLE_CLIENT_ID is not configured")
    }
}

private extension Data {
    func base64URLEncoded() -> String {
        base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}
