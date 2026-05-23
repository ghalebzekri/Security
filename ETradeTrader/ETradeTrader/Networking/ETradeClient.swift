import Foundation

/// Networking client for E*Trade's REST API. All public methods are async and
/// throw `ETradeError`. Callers supply the environment, consumer credentials,
/// and (where required) access token via `OAuth1Credentials`.
final class ETradeClient {
    let environment: APIEnvironment
    private let session: URLSession
    private let decoder: JSONDecoder

    init(environment: APIEnvironment, session: URLSession = .shared) {
        self.environment = environment
        self.session = session
        self.decoder = JSONDecoder()
    }

    // MARK: - OAuth

    /// Step 1 of the 3-legged OAuth flow. Returns the temporary request token.
    func fetchRequestToken(consumerKey: String, consumerSecret: String) async throws -> OAuthToken {
        let url = environment.apiBase.appendingPathComponent("/oauth/request_token")
        let creds = OAuth1Credentials(
            consumerKey: consumerKey,
            consumerSecret: consumerSecret,
            token: nil,
            tokenSecret: nil
        )
        let header = OAuth1Signer.authorizationHeader(
            method: "GET",
            url: url,
            credentials: creds,
            extra: .callback("oob")
        )
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue(header, forHTTPHeaderField: "Authorization")
        let data = try await performExpectingFormBody(request: request)
        return try parseTokenForm(data: data)
    }

    /// Step 3 of the 3-legged OAuth flow. Exchanges the request token + user's
    /// verifier code for the long-lived access token.
    func fetchAccessToken(
        consumerKey: String,
        consumerSecret: String,
        requestToken: OAuthToken,
        verifier: String
    ) async throws -> OAuthToken {
        let url = environment.apiBase.appendingPathComponent("/oauth/access_token")
        let creds = OAuth1Credentials(
            consumerKey: consumerKey,
            consumerSecret: consumerSecret,
            token: requestToken.token,
            tokenSecret: requestToken.secret
        )
        let header = OAuth1Signer.authorizationHeader(
            method: "GET",
            url: url,
            credentials: creds,
            extra: .verifier(verifier)
        )
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue(header, forHTTPHeaderField: "Authorization")
        let data = try await performExpectingFormBody(request: request)
        return try parseTokenForm(data: data)
    }

    /// Renew an inactive (but not expired) access token. E*Trade access tokens
    /// expire at midnight US Eastern, but become inactive after 2 hours of no
    /// use. Call this when a request fails with 401 before forcing a re-login.
    func renewAccessToken(
        consumerKey: String,
        consumerSecret: String,
        accessToken: OAuthToken
    ) async throws {
        let url = environment.apiBase.appendingPathComponent("/oauth/renew_access_token")
        let creds = OAuth1Credentials(
            consumerKey: consumerKey,
            consumerSecret: consumerSecret,
            token: accessToken.token,
            tokenSecret: accessToken.secret
        )
        let header = OAuth1Signer.authorizationHeader(
            method: "GET",
            url: url,
            credentials: creds
        )
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue(header, forHTTPHeaderField: "Authorization")
        _ = try await performExpectingFormBody(request: request)
    }

    // MARK: - Accounts & portfolio

    func listAccounts(credentials: OAuth1Credentials) async throws -> [Account] {
        let url = environment.apiBase.appendingPathComponent("/v1/accounts/list")
        let response: AccountListResponse = try await getJSON(url: url, credentials: credentials)
        return response.accountListResponse.accounts.account
    }

    func fetchPortfolio(accountIdKey: String, credentials: OAuth1Credentials) async throws -> [Position] {
        let url = environment.apiBase.appendingPathComponent("/v1/accounts/\(accountIdKey)/portfolio")
        do {
            let response: PortfolioResponse = try await getJSON(url: url, credentials: credentials)
            return response.portfolioResponse.accountPortfolio?.flatMap { $0.position ?? [] } ?? []
        } catch ETradeError.http(let status, _) where status == 204 {
            return []
        }
    }

    func fetchQuotes(symbols: [String], credentials: OAuth1Credentials) async throws -> [Quote] {
        guard !symbols.isEmpty else { return [] }
        let joined = symbols.joined(separator: ",")
        let url = environment.apiBase.appendingPathComponent("/v1/market/quote/\(joined)")
        let response: QuoteResponse = try await getJSON(url: url, credentials: credentials)
        return response.quotes
    }

    // MARK: - Orders

    func previewLimitSell(
        request: LimitSellRequest,
        credentials: OAuth1Credentials
    ) async throws -> PreviewOrderResponse {
        let url = environment.apiBase
            .appendingPathComponent("/v1/accounts/\(request.accountIdKey)/orders/preview")
        let body = makeLimitSellPayload(request: request, wrapper: "PreviewOrderRequest")
        return try await postXMLExpectingJSON(url: url, body: body, credentials: credentials)
    }

    func placeLimitSell(
        request: LimitSellRequest,
        previewId: Int64,
        credentials: OAuth1Credentials
    ) async throws -> PlaceOrderResponse {
        let url = environment.apiBase
            .appendingPathComponent("/v1/accounts/\(request.accountIdKey)/orders/place")
        let body = makeLimitSellPayload(request: request, wrapper: "PlaceOrderRequest", previewId: previewId)
        return try await postXMLExpectingJSON(url: url, body: body, credentials: credentials)
    }

    // MARK: - Internals

    private func makeLimitSellPayload(
        request: LimitSellRequest,
        wrapper: String,
        previewId: Int64? = nil
    ) -> String {
        let previewIdsBlock: String
        if let pid = previewId {
            previewIdsBlock = "<PreviewIds><previewId>\(pid)</previewId></PreviewIds>"
        } else {
            previewIdsBlock = ""
        }
        return """
        <\(wrapper)>
            <orderType>EQ</orderType>
            <clientOrderId>\(request.clientOrderId)</clientOrderId>
            \(previewIdsBlock)
            <Order>
                <allOrNone>false</allOrNone>
                <priceType>LIMIT</priceType>
                <orderTerm>\(request.duration.rawValue)</orderTerm>
                <marketSession>REGULAR</marketSession>
                <stopPrice></stopPrice>
                <limitPrice>\(request.limitPrice)</limitPrice>
                <Instrument>
                    <Product>
                        <securityType>EQ</securityType>
                        <symbol>\(request.symbol)</symbol>
                    </Product>
                    <orderAction>SELL</orderAction>
                    <quantityType>QUANTITY</quantityType>
                    <quantity>\(request.quantity)</quantity>
                </Instrument>
            </Order>
        </\(wrapper)>
        """
    }

    private func getJSON<T: Decodable>(url: URL, credentials: OAuth1Credentials) async throws -> T {
        let header = OAuth1Signer.authorizationHeader(
            method: "GET",
            url: url,
            credentials: credentials
        )
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue(header, forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        let data = try await performExpectingJSON(request: request)
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw ETradeError.decoding(error)
        }
    }

    private func postXMLExpectingJSON<T: Decodable>(
        url: URL,
        body: String,
        credentials: OAuth1Credentials
    ) async throws -> T {
        // Signature does not cover XML body (per E*Trade docs), only oauth params + query string.
        let header = OAuth1Signer.authorizationHeader(
            method: "POST",
            url: url,
            credentials: credentials
        )
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(header, forHTTPHeaderField: "Authorization")
        request.setValue("application/xml", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("application/json", forHTTPHeaderField: "consumerKey")
        request.httpBody = body.data(using: .utf8)
        let data = try await performExpectingJSON(request: request)
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw ETradeError.decoding(error)
        }
    }

    private func performExpectingJSON(request: URLRequest) async throws -> Data {
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw ETradeError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else {
            let body = String(data: data, encoding: .utf8) ?? ""
            throw ETradeError.http(status: http.statusCode, body: body)
        }
        return data
    }

    private func performExpectingFormBody(request: URLRequest) async throws -> Data {
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw ETradeError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else {
            let body = String(data: data, encoding: .utf8) ?? ""
            throw ETradeError.http(status: http.statusCode, body: body)
        }
        return data
    }

    private func parseTokenForm(data: Data) throws -> OAuthToken {
        guard let body = String(data: data, encoding: .utf8) else { throw ETradeError.invalidResponse }
        var values: [String: String] = [:]
        for pair in body.split(separator: "&") {
            let parts = pair.split(separator: "=", maxSplits: 1).map(String.init)
            guard parts.count == 2 else { continue }
            values[parts[0]] = parts[1].removingPercentEncoding ?? parts[1]
        }
        guard let token = values["oauth_token"], let secret = values["oauth_token_secret"] else {
            throw ETradeError.message("Token response missing oauth_token or oauth_token_secret. Raw: \(body)")
        }
        return OAuthToken(token: token, secret: secret)
    }
}
