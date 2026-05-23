import Foundation
import SwiftUI

/// App-wide state container. Owns the `AppSettings`, the `ETradeClient`
/// (rebuilt whenever the environment changes), and the `isAuthenticated`
/// flag the UI watches to swap between login and the main tab view.
@MainActor
final class ETradeSession: ObservableObject {
    @Published var settings: AppSettings
    @Published private(set) var client: ETradeClient
    @Published var isAuthenticated: Bool
    @Published var pendingRequestToken: OAuthToken?

    init() {
        let settings = AppSettings()
        self.settings = settings
        self.client = ETradeClient(environment: settings.environment)
        self.isAuthenticated = settings.accessToken(for: settings.environment) != nil
    }

    var currentEnvironment: APIEnvironment { settings.environment }

    /// Builds an `OAuth1Credentials` value from the current consumer creds and
    /// the persisted access token. Throws if either piece is missing.
    func credentials() throws -> OAuth1Credentials {
        let env = settings.environment
        let key = settings.consumerKey(for: env)
        let secret = settings.consumerSecret(for: env)
        guard !key.isEmpty, !secret.isEmpty else { throw ETradeError.missingConsumerCredentials }
        guard let token = settings.accessToken(for: env) else { throw ETradeError.notAuthenticated }
        return OAuth1Credentials(
            consumerKey: key,
            consumerSecret: secret,
            token: token.token,
            tokenSecret: token.secret
        )
    }

    // MARK: - Sign-in flow

    /// Step 1: request a temporary token and build the authorize URL the user
    /// must open in Safari to grant access.
    func beginAuthorization() async throws -> URL {
        let env = settings.environment
        let key = settings.consumerKey(for: env)
        let secret = settings.consumerSecret(for: env)
        guard !key.isEmpty, !secret.isEmpty else { throw ETradeError.missingConsumerCredentials }
        let requestToken = try await client.fetchRequestToken(
            consumerKey: key,
            consumerSecret: secret
        )
        pendingRequestToken = requestToken
        var components = URLComponents(url: env.authorizeURL, resolvingAgainstBaseURL: false)!
        components.queryItems = [
            URLQueryItem(name: "key", value: key),
            URLQueryItem(name: "token", value: requestToken.token)
        ]
        return components.url!
    }

    /// Step 2: exchange the verifier code (shown to the user on the E*Trade
    /// authorize page) for a long-lived access token, persist it, and flip
    /// `isAuthenticated`.
    func completeAuthorization(verifier: String) async throws {
        let env = settings.environment
        let key = settings.consumerKey(for: env)
        let secret = settings.consumerSecret(for: env)
        guard let requestToken = pendingRequestToken else {
            throw ETradeError.message("No pending request token. Restart the sign-in flow.")
        }
        let accessToken = try await client.fetchAccessToken(
            consumerKey: key,
            consumerSecret: secret,
            requestToken: requestToken,
            verifier: verifier.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        settings.setAccessToken(accessToken, for: env)
        pendingRequestToken = nil
        isAuthenticated = true
    }

    func signOut() {
        settings.clearAccessToken(for: settings.environment)
        pendingRequestToken = nil
        isAuthenticated = false
    }

    func switchEnvironment(to env: APIEnvironment) {
        settings.environment = env
        client = ETradeClient(environment: env)
        isAuthenticated = settings.accessToken(for: env) != nil
    }
}
