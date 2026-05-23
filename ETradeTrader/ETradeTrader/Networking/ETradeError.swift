import Foundation

enum ETradeError: LocalizedError {
    case missingConsumerCredentials
    case notAuthenticated
    case invalidResponse
    case http(status: Int, body: String)
    case decoding(Error)
    case underlying(Error)
    case message(String)

    var errorDescription: String? {
        switch self {
        case .missingConsumerCredentials:
            return "Consumer key/secret are not configured. Set them in Settings."
        case .notAuthenticated:
            return "Not signed in to E*Trade. Tap Sign In to authorize."
        case .invalidResponse:
            return "Received an unexpected response from E*Trade."
        case .http(let status, let body):
            return "E*Trade returned HTTP \(status): \(body)"
        case .decoding(let err):
            return "Could not decode E*Trade response: \(err.localizedDescription)"
        case .underlying(let err):
            return err.localizedDescription
        case .message(let msg):
            return msg
        }
    }
}
