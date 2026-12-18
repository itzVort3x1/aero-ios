import Foundation
import XCTest
@testable import Aero

final class RemoteAuthRepositoryTests: XCTestCase {
    private var sessionStore: InMemorySessionStore!
    private var repository: RemoteAuthRepository!

    override func setUp() {
        super.setUp()
        MockURLProtocol.reset()
        sessionStore = InMemorySessionStore()

        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockURLProtocol.self]
        let mockSession = URLSession(configuration: config)

        final class RepoBox: @unchecked Sendable {
            var repo: RemoteAuthRepository?
        }
        let box = RepoBox()

        let client = AeroNetworkClient(
            baseURL: URL(string: "https://aero-backend-muy9.onrender.com/")!,
            appVersion: "1.0.0-test",
            urlSession: mockSession,
            tokenProvider: { await box.repo?.currentSession?.accessToken },
            onUnauthorized: { await box.repo?.handleUnauthorized() }
        )
        let api = RemoteAeroAuthAPI(networkClient: client)

        repository = RemoteAuthRepository(
            strategies: [
                RemoteGoogleAuthStrategy(authAPI: api),
                RemoteDevAuthStrategy(authAPI: api),
                GuestDemoAuthStrategy()
            ],
            sessionStore: sessionStore,
            authAPI: api
        )
        box.repo = repository
    }

    override func tearDown() {
        MockURLProtocol.reset()
        super.tearDown()
    }

    func testGoogleSignInExchangesTokenStoresSessionAndAuthorizesTrips() async {
        let futureExpSec = Int64(Date().timeIntervalSince1970) + 3600
        let fakeJwt = buildUnsignedJWT(expSeconds: futureExpSec)

        MockURLProtocol.enqueue(
            statusCode: 200,
            jsonBody: """
            {
              "accessToken": "\(fakeJwt)",
              "userId": "8f2b0d30-2c44-4fa9-9f7e-48a8e3828200",
              "email": "traveler@aero.app",
              "displayName": "AERO Traveler"
            }
            """
        )
        MockURLProtocol.enqueue(
            statusCode: 200,
            jsonBody: #"[{"id":"trip-1","title":"Kyoto","destination":"Kyoto"},{"id":"trip-2","title":"Osaka","destination":"Kyoto"}]"#
        )

        let result = await repository.signIn(.googleIdToken("google-id-token-xyz"))
        guard case let .success(session) = result else {
            return XCTFail("Expected success")
        }

        XCTAssertEqual(session.user.displayName, "AERO Traveler")
        XCTAssertEqual(session.user.email, "traveler@aero.app")
        XCTAssertEqual(session.accessToken, fakeJwt)
        XCTAssertEqual(session.expiresAtEpochMs, futureExpSec * 1000)

        let saved = await sessionStore.loadSession()
        XCTAssertEqual(saved, session)

        let summaryResult = await repository.fetchPassportTripSummary()
        let summary = try? summaryResult.get()
        XCTAssertEqual(summary, PassportTripSummary(tripCount: 2, cityCount: 1))

        let requests = MockURLProtocol.takeRequests()
        XCTAssertEqual(requests.count, 2)
        XCTAssertEqual(requests[0].url?.path, "/api/auth/google")
        XCTAssertEqual(requests[0].value(forHTTPHeaderField: "X-Platform"), "ios")
        XCTAssertNil(requests[0].value(forHTTPHeaderField: "Authorization"))
        XCTAssertEqual(requests[1].url?.path, "/api/trips")
        XCTAssertEqual(requests[1].value(forHTTPHeaderField: "Authorization"), "Bearer \(fakeJwt)")
    }

    func testProtected401PurgesSessionAndEmitsExpiredEvent() async {
        let futureExpSec = Int64(Date().timeIntervalSince1970) + 3600
        let fakeJwt = buildUnsignedJWT(expSeconds: futureExpSec)

        MockURLProtocol.enqueue(
            statusCode: 200,
            jsonBody: """
            {
              "accessToken": "\(fakeJwt)",
              "userId": "u1",
              "email": "traveler@aero.app",
              "displayName": "AERO Traveler"
            }
            """
        )
        MockURLProtocol.enqueue(statusCode: 401, jsonBody: "")

        _ = await repository.signIn(.googleIdToken("google-id-token"))
        let preCurrent = await repository.currentSession
        XCTAssertNotNil(preCurrent)

        let streamTask = Task { () -> String? in
            var iterator = repository.sessionExpiredStream.makeAsyncIterator()
            return await iterator.next()
        }

        let summaryResult = await repository.fetchPassportTripSummary()
        if case .success = summaryResult {
            XCTFail("Expected 401 failure")
        }

        let postCurrent = await repository.currentSession
        let storedAfter401 = await sessionStore.loadSession()
        XCTAssertNil(postCurrent)
        XCTAssertNil(storedAfter401)

        let emitted = await streamTask.value
        XCTAssertEqual(emitted, RemoteAuthRepository.sessionExpiredMessage)
    }

    func testProtected403DoesNotPurgeSession() async {
        let futureExpSec = Int64(Date().timeIntervalSince1970) + 3600
        let fakeJwt = buildUnsignedJWT(expSeconds: futureExpSec)

        MockURLProtocol.enqueue(
            statusCode: 200,
            jsonBody: """
            {
              "accessToken": "\(fakeJwt)",
              "userId": "u1",
              "email": "traveler@aero.app",
              "displayName": "AERO Traveler"
            }
            """
        )
        MockURLProtocol.enqueue(statusCode: 403, jsonBody: "")

        _ = await repository.signIn(.googleIdToken("google-id-token"))
        let result = await repository.verifyAuthenticatedTrips()
        if case .success = result {
            XCTFail("Expected 403 failure")
        }

        let current = await repository.currentSession
        let stored = await sessionStore.loadSession()
        XCTAssertNotNil(current)
        XCTAssertNotNil(stored)
    }

    func testGoogleSignInMapsBackendJSONErrorCleanly() async {
        MockURLProtocol.enqueue(
            statusCode: 503,
            jsonBody: #"{"code":"SERVICE_UNAVAILABLE","message":"GOOGLE_CLIENT_ID is not configured"}"#
        )

        let result = await repository.signIn(.googleIdToken("bad-token"))
        XCTAssertEqual(result, .failure("GOOGLE_CLIENT_ID is not configured"))
        let stored = await sessionStore.loadSession()
        XCTAssertNil(stored)
    }

    func testRestoreSessionClearsExpiredSessionAndLoadsValidSession() async {
        let expired = AuthSession(
            user: AeroUser(id: "u1", displayName: "Expired", email: "expired@aero.app"),
            provider: .google,
            accessToken: "old.jwt.token",
            expiresAtEpochMs: Int64(Date().timeIntervalSince1970 * 1000) - 10_000
        )
        await sessionStore.saveSession(expired)

        let restoredExpired = await repository.restoreSession()
        XCTAssertNil(restoredExpired)
        let storedAfterExpired = await sessionStore.loadSession()
        XCTAssertNil(storedAfterExpired)

        let valid = AuthSession(
            user: expired.user,
            provider: .google,
            accessToken: "fresh.jwt.token",
            expiresAtEpochMs: Int64(Date().timeIntervalSince1970 * 1000) + 60_000
        )
        await sessionStore.saveSession(valid)

        let restoredValid = await repository.restoreSession()
        XCTAssertEqual(restoredValid, valid)

        await repository.signOut()
        let afterSignOut = await sessionStore.loadSession()
        XCTAssertNil(afterSignOut)
    }

    func testAvatarURLRequiresHTTPSAndBackfillsOnlyWhenMissing() async {
        let futureExpSec = Int64(Date().timeIntervalSince1970) + 3600
        let fakeJwt = buildUnsignedJWT(expSeconds: futureExpSec)

        // 1. Insecure http:// fallback is ignored; HTTPS fallback populates avatarUrl when backend omits it.
        MockURLProtocol.enqueue(
            statusCode: 200,
            jsonBody: """
            {
              "accessToken": "\(fakeJwt)",
              "userId": "u-http",
              "email": "traveler@aero.app",
              "displayName": "AERO Traveler"
            }
            """
        )
        let insecureResult = await repository.signIn(
            .googleIdToken("tok-http", avatarUrl: "http://example.com/avatar.jpg")
        )
        guard case let .success(insecureSession) = insecureResult else {
            return XCTFail("Expected success")
        }
        XCTAssertNil(insecureSession.user.avatarUrl)

        // Backfill missing avatarUrl with HTTPS photo URL
        let httpsPhoto = "https://lh3.googleusercontent.com/a/photo=s192"
        let backfilled = await repository.updateAvatarURLIfMissing(httpsPhoto)
        XCTAssertEqual(backfilled?.user.avatarUrl, httpsPhoto)
        let savedBackfill = await sessionStore.loadSession()
        XCTAssertEqual(savedBackfill?.user.avatarUrl, httpsPhoto)

        // Subsequent update does not overwrite existing avatarUrl
        let existingPhoto = await repository.updateAvatarURLIfMissing("https://lh3.googleusercontent.com/a/other=s192")
        XCTAssertEqual(existingPhoto?.user.avatarUrl, httpsPhoto)
    }

    private func buildUnsignedJWT(expSeconds: Int64) -> String {
        func base64URL(_ text: String) -> String {
            Data(text.utf8).base64EncodedString()
                .replacingOccurrences(of: "+", with: "-")
                .replacingOccurrences(of: "/", with: "_")
                .replacingOccurrences(of: "=", with: "")
        }
        return "\(base64URL(#"{"alg":"HS256","typ":"JWT"}"#)).\(base64URL(#"{"sub":"user-1","exp":\#(expSeconds)}"#)).sig"
    }
}
