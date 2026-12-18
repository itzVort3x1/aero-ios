import Foundation

/// Matches Spring Boot `GlobalExceptionHandler.ApiError` JSON responses.
public struct BackendAPIError: Decodable, Sendable {
    public let code: String?
    public let message: String?
    public let timestamp: String?
    public let details: [String: String]?
}

public enum AeroAPIError: LocalizedError, Equatable, Sendable {
    case httpError(statusCode: Int, message: String?)
    case timeout
    case offline
    case transport(String)
    case invalidResponse

    public var statusCode: Int? {
        if case let .httpError(code, _) = self {
            return code
        }
        return nil
    }

    public var errorDescription: String? {
        switch self {
        case let .httpError(_, message) where !(message ?? "").isEmpty:
            return message
        case let .httpError(code, _):
            return Self.fallbackMessage(for: code)
        case .timeout:
            return "AERO server took too long to respond (it may be waking up). Please try again."
        case .offline:
            return "No internet connection or cannot reach AERO server."
        case let .transport(msg):
            return msg.isEmpty ? "Network error while contacting AERO server. Please retry." : msg
        case .invalidResponse:
            return "Unexpected response from AERO server."
        }
    }

    public static func fallbackMessage(for statusCode: Int) -> String {
        switch statusCode {
        case 400:
            return "Invalid sign-in request."
        case 401, 403:
            return "Google token was rejected by AERO backend. Verify GOOGLE_CLIENT_ID matches."
        case 503:
            return "AERO Google Sign-In is not configured on the server yet."
        case 500 ... 599:
            return "AERO server error (\(statusCode)). Please try again shortly."
        default:
            return "Request failed with HTTP \(statusCode)."
        }
    }
}

public struct APIErrorParser: Sendable {
    private let decoder: JSONDecoder

    public init(decoder: JSONDecoder = JSONDecoder()) {
        self.decoder = decoder
    }

    public func parseHTTPFailure(statusCode: Int, data: Data?) -> AeroAPIError {
        if let data, !data.isEmpty,
           let decoded = try? decoder.decode(BackendAPIError.self, from: data),
           let message = decoded.message?.trimmingCharacters(in: .whitespacesAndNewlines),
           !message.isEmpty {
            return .httpError(statusCode: statusCode, message: message)
        }
        return .httpError(statusCode: statusCode, message: AeroAPIError.fallbackMessage(for: statusCode))
    }

    public func toUserMessage(_ error: Error) -> String {
        if let apiError = error as? AeroAPIError {
            return apiError.errorDescription ?? "Unexpected error while signing in."
        }
        let nsError = error as NSError
        if nsError.domain == NSURLErrorDomain {
            switch nsError.code {
            case NSURLErrorTimedOut:
                return AeroAPIError.timeout.errorDescription!
            case NSURLErrorNotConnectedToInternet, NSURLErrorCannotFindHost, NSURLErrorCannotConnectToHost, NSURLErrorNetworkConnectionLost, NSURLErrorDNSLookupFailed:
                return AeroAPIError.offline.errorDescription!
            default:
                return "Network error while contacting AERO server. Please retry."
            }
        }
        let message = error.localizedDescription.trimmingCharacters(in: .whitespacesAndNewlines)
        return message.isEmpty ? "Unexpected error while signing in." : message
    }
}
