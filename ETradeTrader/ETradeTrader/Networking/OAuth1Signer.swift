import Foundation
import CryptoKit
import CommonCrypto

/// OAuth 1.0a signer for E*Trade.
///
/// E*Trade requires HMAC-SHA1 signatures. We avoid `CryptoKit.HMAC<Insecure.SHA1>`
/// since `Insecure.SHA1` lives behind `CryptoKit`'s insecure API and is awkward
/// to use cross-target; instead we drop down to `CommonCrypto`.
struct OAuth1Credentials {
    let consumerKey: String
    let consumerSecret: String
    /// Token + secret only present for two- and three-legged calls. For the
    /// initial request_token call leave both nil.
    let token: String?
    let tokenSecret: String?
}

enum OAuth1Extra {
    case callback(String)
    case verifier(String)
    case none
}

struct OAuth1Signer {

    static func authorizationHeader(
        method: String,
        url: URL,
        queryItems: [URLQueryItem] = [],
        formParams: [String: String] = [:],
        credentials: OAuth1Credentials,
        extra: OAuth1Extra = .none,
        nonce: String = UUID().uuidString.replacingOccurrences(of: "-", with: ""),
        timestamp: String = String(Int(Date().timeIntervalSince1970))
    ) -> String {

        var oauthParams: [String: String] = [
            "oauth_consumer_key": credentials.consumerKey,
            "oauth_nonce": nonce,
            "oauth_signature_method": "HMAC-SHA1",
            "oauth_timestamp": timestamp,
            "oauth_version": "1.0"
        ]
        if let token = credentials.token, !token.isEmpty {
            oauthParams["oauth_token"] = token
        }
        switch extra {
        case .callback(let cb): oauthParams["oauth_callback"] = cb
        case .verifier(let v): oauthParams["oauth_verifier"] = v
        case .none: break
        }

        // Collect every parameter that participates in the signature base string:
        // OAuth params + query string params + form-encoded body params.
        var allParams: [(String, String)] = []
        for (k, v) in oauthParams { allParams.append((k, v)) }
        for q in queryItems { allParams.append((q.name, q.value ?? "")) }
        for (k, v) in formParams { allParams.append((k, v)) }

        let encodedPairs = allParams
            .map { (percentEncode($0.0), percentEncode($0.1)) }
            .sorted { lhs, rhs in
                if lhs.0 == rhs.0 { return lhs.1 < rhs.1 }
                return lhs.0 < rhs.0
            }
            .map { "\($0.0)=\($0.1)" }
            .joined(separator: "&")

        // Base URL: scheme + host + path, no query string.
        var components = URLComponents(url: url, resolvingAgainstBaseURL: false)!
        components.query = nil
        let baseURLString = components.url!.absoluteString

        let baseString = [
            method.uppercased(),
            percentEncode(baseURLString),
            percentEncode(encodedPairs)
        ].joined(separator: "&")

        let signingKey = "\(percentEncode(credentials.consumerSecret))&\(percentEncode(credentials.tokenSecret ?? ""))"

        let signature = hmacSHA1Base64(message: baseString, key: signingKey)
        oauthParams["oauth_signature"] = signature

        let header = "OAuth " + oauthParams
            .sorted { $0.key < $1.key }
            .map { "\(percentEncode($0.key))=\"\(percentEncode($0.value))\"" }
            .joined(separator: ", ")
        return header
    }

    /// RFC 3986 percent-encoding — note `URLQueryAllowedCharacterSet` is too permissive.
    static func percentEncode(_ value: String) -> String {
        let unreserved = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~"
        var allowed = CharacterSet()
        allowed.insert(charactersIn: unreserved)
        return value.addingPercentEncoding(withAllowedCharacters: allowed) ?? value
    }

    private static func hmacSHA1Base64(message: String, key: String) -> String {
        let keyData = Data(key.utf8)
        let messageData = Data(message.utf8)
        var mac = [UInt8](repeating: 0, count: Int(CC_SHA1_DIGEST_LENGTH))
        keyData.withUnsafeBytes { keyPtr in
            messageData.withUnsafeBytes { msgPtr in
                CCHmac(
                    CCHmacAlgorithm(kCCHmacAlgSHA1),
                    keyPtr.baseAddress, keyData.count,
                    msgPtr.baseAddress, messageData.count,
                    &mac
                )
            }
        }
        return Data(mac).base64EncodedString()
    }
}
