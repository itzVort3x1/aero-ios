import Foundation
import XCTest
@testable import Aero

final class KeychainSessionStoreTests: XCTestCase {
    private var defaultsSuiteName: String!
    private var testDefaults: UserDefaults!

    override func setUp() {
        super.setUp()
        defaultsSuiteName = "com.aero.travel.tests.\(UUID().uuidString)"
        testDefaults = UserDefaults(suiteName: defaultsSuiteName)
    }

    override func tearDown() {
        testDefaults.removePersistentDomain(forName: defaultsSuiteName)
        super.tearDown()
    }

    func testSaveAndLoadSessionRoundTripsCleanly() async {
        let storage = InMemoryKeychainStorage()
        let store = KeychainSessionStore(storage: storage, userDefaults: testDefaults)
        let session = AuthSession(
            user: AeroUser(id: "user-123", displayName: "Sarah Lin", email: "sarah.lin@gmail.com"),
            provider: .google,
            accessToken: "super.secret.jwt.token",
            expiresAtEpochMs: 4_000_000_000_000
        )

        await store.saveSession(session)
        let loaded = await store.loadSession()
        XCTAssertEqual(loaded, session)

        await store.clearSession()
        let afterClear = await store.loadSession()
        XCTAssertNil(afterClear)
    }

    func testLoadSessionWipesCorruptPayload() async {
        let storage = InMemoryKeychainStorage()
        let store = KeychainSessionStore(storage: storage, userDefaults: testDefaults)
        await store.saveSession(FakeAuthRepository.sampleSession)

        storage.seedRawEntry(
            Data("corrupt-non-json".utf8),
            service: KeychainSessionStore.defaultService,
            account: KeychainSessionStore.defaultAccount
        )

        let loaded = await store.loadSession()
        XCTAssertNil(loaded)
        XCTAssertNil(
            storage.rawEntry(
                service: KeychainSessionStore.defaultService,
                account: KeychainSessionStore.defaultAccount
            )
        )
    }

    func testLoadSessionPreservesEntryWhenDeviceIsLocked() async {
        let storage = InMemoryKeychainStorage()
        let store = KeychainSessionStore(storage: storage, userDefaults: testDefaults)
        let session = FakeAuthRepository.sampleSession

        await store.saveSession(session)

        storage.simulateDeviceLocked = true
        let whileLocked = await store.loadSession()
        XCTAssertNil(whileLocked)

        storage.simulateDeviceLocked = false
        let afterUnlock = await store.loadSession()
        XCTAssertEqual(afterUnlock, session)
    }

    func testFreshInstallPurgesOrphanedKeychainEntry() async {
        let storage = InMemoryKeychainStorage()
        // Simulate an orphaned Keychain item left behind from a previous uninstall.
        let orphanSession = FakeAuthRepository.sampleSession
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .millisecondsSince1970
        let orphanData = try! encoder.encode(orphanSession)
        storage.seedRawEntry(
            orphanData,
            service: KeychainSessionStore.defaultService,
            account: KeychainSessionStore.defaultAccount
        )

        // Fresh UserDefaults without the install marker should wipe the orphaned Keychain session.
        let store = KeychainSessionStore(storage: storage, userDefaults: testDefaults)
        let loaded = await store.loadSession()
        XCTAssertNil(loaded)
        XCTAssertNil(
            storage.rawEntry(
                service: KeychainSessionStore.defaultService,
                account: KeychainSessionStore.defaultAccount
            )
        )
    }
}
