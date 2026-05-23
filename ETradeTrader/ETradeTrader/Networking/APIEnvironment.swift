import Foundation

enum APIEnvironment: String, CaseIterable, Identifiable, Codable {
    case sandbox
    case production

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .sandbox: return "Sandbox"
        case .production: return "Production"
        }
    }

    var apiBase: URL {
        switch self {
        case .sandbox: return URL(string: "https://apisb.etrade.com")!
        case .production: return URL(string: "https://api.etrade.com")!
        }
    }

    /// E*Trade uses the same authorize host for both environments, but
    /// distinguishes via query string parameters. The `key` query value
    /// changes (sandbox uses the sandbox consumer key, production the
    /// production one) but the host is shared.
    var authorizeURL: URL {
        URL(string: "https://us.etrade.com/e/t/etws/authorize")!
    }
}
