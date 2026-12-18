import Foundation
import LocalAuthentication

public enum BiometricAuthResult: Equatable, Sendable {
    case authenticated
    case cancelled
    case unavailable(String)
    case failed(String)
}

/// Port wrapping LocalAuthentication so biometric gates remain testable without hardware prompts.
public protocol BiometricAuthenticating: Sendable {
    func authenticate(reason: String) async -> BiometricAuthResult
}

/// Face ID / Touch ID authenticator with automatic device passcode fallback per Apple HIG.
public struct LocalBiometricAuthenticator: BiometricAuthenticating {
    public init() {}

    public func authenticate(reason: String) async -> BiometricAuthResult {
        let context = LAContext()
        context.localizedCancelTitle = "Cancel"

        var authError: NSError?
        let policy: LAPolicy = .deviceOwnerAuthentication
        guard context.canEvaluatePolicy(policy, error: &authError) else {
            return .unavailable(mapUnavailableReason(authError))
        }

        do {
            let success = try await context.evaluatePolicy(policy, localizedReason: reason)
            return success ? .authenticated : .failed("Biometric verification did not succeed.")
        } catch let error as LAError {
            switch error.code {
            case .userCancel, .systemCancel, .appCancel:
                return .cancelled
            case .biometryNotAvailable, .biometryNotEnrolled, .passcodeNotSet:
                return .unavailable(mapUnavailableReason(error as NSError))
            case .biometryLockout:
                return .failed("Face ID / Touch ID is locked. Unlock with your device passcode first.")
            default:
                return .failed("Authentication failed. Please try again.")
            }
        } catch {
            return .failed("Authentication failed. Please try again.")
        }
    }

    private func mapUnavailableReason(_ error: NSError?) -> String {
        guard let laError = error as? LAError else {
            return "Configure Face ID, Touch ID, or a device passcode in iOS Settings to enable pass lock."
        }
        switch laError.code {
        case .biometryNotEnrolled:
            return "Enroll Face ID or Touch ID (or set a device passcode) in iOS Settings first."
        case .passcodeNotSet:
            return "Set a device passcode in iOS Settings to enable offline QR pass lock."
        default:
            return "Biometric authentication is not available on this device."
        }
    }
}
