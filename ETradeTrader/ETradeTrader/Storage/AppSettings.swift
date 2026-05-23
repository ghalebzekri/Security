import Foundation

/// Persisted user preferences and credentials. Consumer key/secret default to
/// the values baked into Info.plist via xcconfig but can be overridden in
/// Settings; the runtime override and the OAuth access token live in the Keychain.
final class AppSettings: ObservableObject {

    private enum DefaultsKey {
        static let environment = "etrade.environment"
    }

    private enum KeychainKey {
        static func consumerKey(_ env: APIEnvironment) -> String { "consumerKey.\(env.rawValue)" }
        static func consumerSecret(_ env: APIEnvironment) -> String { "consumerSecret.\(env.rawValue)" }
        static func accessToken(_ env: APIEnvironment) -> String { "accessToken.\(env.rawValue)" }
        static func accessSecret(_ env: APIEnvironment) -> String { "accessSecret.\(env.rawValue)" }
    }

    private let defaults: UserDefaults
    private let keychain: KeychainStore

    @Published var environment: APIEnvironment {
        didSet {
            defaults.set(environment.rawValue, forKey: DefaultsKey.environment)
        }
    }

    init(defaults: UserDefaults = .standard, keychain: KeychainStore = KeychainStore()) {
        self.defaults = defaults
        self.keychain = keychain
        let raw = defaults.string(forKey: DefaultsKey.environment) ?? APIEnvironment.sandbox.rawValue
        self.environment = APIEnvironment(rawValue: raw) ?? .sandbox
    }

    // MARK: - Consumer credentials (key + secret)

    /// Fallback default from xcconfig / Info.plist if the user hasn't entered
    /// their own. Looks up `ETRADE_CONSUMER_KEY_SANDBOX`, etc.
    private func bundleDefault(_ key: String) -> String? {
        guard let v = Bundle.main.object(forInfoDictionaryKey: key) as? String,
              !v.isEmpty,
              v != "$(\(key))" else { return nil }
        return v
    }

    func consumerKey(for env: APIEnvironment) -> String {
        if let v = keychain.string(for: KeychainKey.consumerKey(env)) { return v }
        let infoKey = env == .sandbox ? "ETRADE_CONSUMER_KEY_SANDBOX" : "ETRADE_CONSUMER_KEY_PRODUCTION"
        return bundleDefault(infoKey) ?? ""
    }

    func consumerSecret(for env: APIEnvironment) -> String {
        if let v = keychain.string(for: KeychainKey.consumerSecret(env)) { return v }
        let infoKey = env == .sandbox ? "ETRADE_CONSUMER_SECRET_SANDBOX" : "ETRADE_CONSUMER_SECRET_PRODUCTION"
        return bundleDefault(infoKey) ?? ""
    }

    func setConsumerKey(_ value: String, for env: APIEnvironment) {
        if value.isEmpty { keychain.delete(key: KeychainKey.consumerKey(env)) }
        else { keychain.setString(value, for: KeychainKey.consumerKey(env)) }
        objectWillChange.send()
    }

    func setConsumerSecret(_ value: String, for env: APIEnvironment) {
        if value.isEmpty { keychain.delete(key: KeychainKey.consumerSecret(env)) }
        else { keychain.setString(value, for: KeychainKey.consumerSecret(env)) }
        objectWillChange.send()
    }

    // MARK: - Access token

    func accessToken(for env: APIEnvironment) -> OAuthToken? {
        guard let token = keychain.string(for: KeychainKey.accessToken(env)),
              let secret = keychain.string(for: KeychainKey.accessSecret(env)) else { return nil }
        return OAuthToken(token: token, secret: secret)
    }

    func setAccessToken(_ token: OAuthToken?, for env: APIEnvironment) {
        if let token = token {
            keychain.setString(token.token, for: KeychainKey.accessToken(env))
            keychain.setString(token.secret, for: KeychainKey.accessSecret(env))
        } else {
            keychain.delete(key: KeychainKey.accessToken(env))
            keychain.delete(key: KeychainKey.accessSecret(env))
        }
        objectWillChange.send()
    }

    func clearAccessToken(for env: APIEnvironment) {
        setAccessToken(nil, for: env)
    }
}
