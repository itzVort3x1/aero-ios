import OSLog

/// Centralized Apple Unified Logging helper that omits tokens, PII, and credential payloads.
public enum AeroLogger {
    private static let subsystem = "com.aero.travel"

    public static let auth = Logger(subsystem: subsystem, category: "Auth")
    public static let network = Logger(subsystem: subsystem, category: "Network")
    public static let security = Logger(subsystem: subsystem, category: "Security")
}
