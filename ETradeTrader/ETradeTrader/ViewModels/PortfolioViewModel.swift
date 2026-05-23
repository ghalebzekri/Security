import Foundation

@MainActor
final class PortfolioViewModel: ObservableObject {
    @Published var positions: [Position] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    func load(accountIdKey: String, using session: ETradeSession) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            let creds = try session.credentials()
            positions = try await session.client.fetchPortfolio(
                accountIdKey: accountIdKey,
                credentials: creds
            )
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }
}
