import Foundation

@MainActor
final class AccountsViewModel: ObservableObject {
    @Published var accounts: [Account] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    func load(using session: ETradeSession) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            let creds = try session.credentials()
            accounts = try await session.client.listAccounts(credentials: creds)
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }
}
