import Foundation

private struct JWTExpPayload: Decodable {
    let exp: Int64?
}

/// Extracts the `exp` claim from an unsigned or signed JWT payload without logging or exposing the token.
public enum JWTExpiryDecoder {
    public static func decodeExpiryEpochMs(jwt: String) -> Int64? {
        let parts = jwt.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count >= 2 else { return nil }
        guard let payloadData = decodeBase64URL(String(parts[1])) else { return nil }
        guard let payload = try? JSONDecoder().decode(JWTExpPayload.self, from: payloadData),
              let exp = payload.exp
        else {
            return nil
        }
        return exp * 1000
    }

    private static func decodeBase64URL(_ input: String) -> Data? {
        var base64 = input
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        let remainder = base64.count % 4
        if remainder > 0 {
            base64.append(String(repeating: "=", count: 4 - remainder))
        }
        return Data(base64Encoded: base64)
    }
}
