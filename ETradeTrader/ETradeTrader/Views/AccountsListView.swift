import SwiftUI

struct AccountsListView: View {
    @EnvironmentObject var session: ETradeSession
    @StateObject private var viewModel = AccountsViewModel()

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Accounts (\(session.currentEnvironment.displayName))")
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            Task { await viewModel.load(using: session) }
                        } label: { Image(systemName: "arrow.clockwise") }
                    }
                }
        }
        .task { await viewModel.load(using: session) }
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.isLoading && viewModel.accounts.isEmpty {
            ProgressView("Loading accounts…")
        } else if let err = viewModel.errorMessage {
            ContentUnavailableView {
                Label("Couldn't load accounts", systemImage: "exclamationmark.triangle")
            } description: {
                Text(err)
            } actions: {
                Button("Retry") { Task { await viewModel.load(using: session) } }
            }
        } else if viewModel.accounts.isEmpty {
            ContentUnavailableView("No accounts", systemImage: "tray")
        } else {
            List(viewModel.accounts) { account in
                NavigationLink(value: account) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(account.displayName).font(.headline)
                        if let desc = account.accountDesc, desc != account.displayName {
                            Text(desc).font(.subheadline).foregroundStyle(.secondary)
                        }
                        HStack(spacing: 8) {
                            if let type = account.accountType { Text(type).font(.caption2).foregroundStyle(.secondary) }
                            if let status = account.accountStatus { Text(status).font(.caption2).foregroundStyle(.secondary) }
                        }
                    }
                }
            }
            .navigationDestination(for: Account.self) { account in
                PortfolioView(account: account)
            }
            .refreshable { await viewModel.load(using: session) }
        }
    }
}
