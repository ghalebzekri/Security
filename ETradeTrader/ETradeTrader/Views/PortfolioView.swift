import SwiftUI

struct PortfolioView: View {
    @EnvironmentObject var session: ETradeSession
    @StateObject private var viewModel = PortfolioViewModel()
    let account: Account

    var body: some View {
        content
            .navigationTitle(account.displayName)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await viewModel.load(accountIdKey: account.accountIdKey, using: session) }
                    } label: { Image(systemName: "arrow.clockwise") }
                }
            }
            .task { await viewModel.load(accountIdKey: account.accountIdKey, using: session) }
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.isLoading && viewModel.positions.isEmpty {
            ProgressView("Loading portfolio…")
        } else if let err = viewModel.errorMessage {
            ContentUnavailableView {
                Label("Couldn't load positions", systemImage: "exclamationmark.triangle")
            } description: { Text(err) } actions: {
                Button("Retry") {
                    Task { await viewModel.load(accountIdKey: account.accountIdKey, using: session) }
                }
            }
        } else if viewModel.positions.isEmpty {
            ContentUnavailableView("No positions in this account", systemImage: "chart.line.uptrend.xyaxis")
        } else {
            List(viewModel.positions) { position in
                NavigationLink(value: position) {
                    PositionRow(position: position)
                }
            }
            .navigationDestination(for: Position.self) { position in
                SellOrderView(accountIdKey: account.accountIdKey, position: position)
            }
            .refreshable {
                await viewModel.load(accountIdKey: account.accountIdKey, using: session)
            }
        }
    }
}

private struct PositionRow: View {
    let position: Position

    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text(position.symbol).font(.headline)
                Text("Qty \(formatQty(position.quantity))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing) {
                if let last = position.lastPrice {
                    Text(formatPrice(last)).font(.headline)
                }
                if let change = position.daysGain, let pct = position.daysGainPct {
                    Text("\(change >= 0 ? "+" : "")\(formatPrice(change))  (\(String(format: "%.2f", pct))%)")
                        .font(.caption)
                        .foregroundStyle(change >= 0 ? .green : .red)
                }
            }
        }
    }

    private func formatQty(_ q: Double) -> String {
        if q.truncatingRemainder(dividingBy: 1) == 0 { return String(Int(q)) }
        return String(format: "%.4f", q)
    }

    private func formatPrice(_ p: Double) -> String { String(format: "$%.2f", p) }
}
