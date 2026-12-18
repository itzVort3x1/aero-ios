import Foundation

public struct OAuthLoginRequestDTO: Encodable, Sendable {
    public let idToken: String

    public init(idToken: String) {
        self.idToken = idToken
    }
}

public struct DevLoginRequestDTO: Encodable, Sendable {
    public let email: String
    public let displayName: String

    public init(email: String, displayName: String) {
        self.email = email
        self.displayName = displayName
    }
}

public struct AuthResponseDTO: Decodable, Sendable {
    public let accessToken: String
    public let userId: String
    public let email: String
    public let displayName: String
    public let avatarUrl: String?
}

public struct TripSummaryDTO: Decodable, Sendable {
    public let id: String
    public let title: String
    public let destination: String

    private enum CodingKeys: String, CodingKey {
        case id
        case title
        case destination
    }

    public init(id: String, title: String = "", destination: String = "") {
        self.id = id
        self.title = title
        self.destination = destination
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(String.self, forKey: .id)
        self.title = try container.decodeIfPresent(String.self, forKey: .title) ?? ""
        self.destination = try container.decodeIfPresent(String.self, forKey: .destination) ?? ""
    }
}

/// REST contract matching `aero-backend` `AuthController` and `TripController` endpoints.
public protocol AeroAuthAPIProtocol: Sendable {
    func loginWithGoogle(idToken: String) async throws -> AuthResponseDTO
    func loginWithProvider(_ provider: String, idToken: String) async throws -> AuthResponseDTO
    func devLogin(email: String, displayName: String) async throws -> AuthResponseDTO
    func listMyTrips() async throws -> [TripSummaryDTO]
}

public final class RemoteAeroAuthAPI: AeroAuthAPIProtocol {
    private let networkClient: AeroNetworkClient

    public init(networkClient: AeroNetworkClient) {
        self.networkClient = networkClient
    }

    public func loginWithGoogle(idToken: String) async throws -> AuthResponseDTO {
        try await networkClient.request(
            path: "api/auth/google",
            method: "POST",
            body: OAuthLoginRequestDTO(idToken: idToken)
        )
    }

    public func loginWithProvider(_ provider: String, idToken: String) async throws -> AuthResponseDTO {
        let sanitizedProvider = provider
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? provider
        return try await networkClient.request(
            path: "api/auth/oauth/\(sanitizedProvider)",
            method: "POST",
            body: OAuthLoginRequestDTO(idToken: idToken)
        )
    }

    public func devLogin(email: String, displayName: String) async throws -> AuthResponseDTO {
        try await networkClient.request(
            path: "api/auth/dev-login",
            method: "POST",
            body: DevLoginRequestDTO(email: email, displayName: displayName)
        )
    }

    public func listMyTrips() async throws -> [TripSummaryDTO] {
        try await networkClient.request(path: "api/trips", method: "GET")
    }
}
