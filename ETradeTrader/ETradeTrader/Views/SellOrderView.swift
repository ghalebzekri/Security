import SwiftUI

struct SellOrderView: View {
    @EnvironmentObject var session: ETradeSession
    @StateObject private var viewModel: SellOrderViewModel
    @Environment(\.dismiss) private var dismiss

    init(accountIdKey: String, position: Position) {
        _viewModel = StateObject(wrappedValue: SellOrderViewModel(
            accountIdKey: accountIdKey,
            position: position
        ))
    }

    var body: some View {
        Form {
            positionSection
            inputsSection
            phaseSection
        }
        .navigationTitle("Sell \(viewModel.position.symbol)")
    }

    private var positionSection: some View {
        Section("Position") {
            LabeledContent("Symbol", value: viewModel.position.symbol)
            LabeledContent("Quantity held", value: formattedHeld)
            if let last = viewModel.position.lastPrice {
                LabeledContent("Last trade", value: String(format: "$%.2f", last))
            }
        }
    }

    private var formattedHeld: String {
        let q = viewModel.position.quantity
        if q.truncatingRemainder(dividingBy: 1) == 0 { return String(Int(q)) }
        return String(format: "%.4f", q)
    }

    private var inputsSection: some View {
        Section("Order") {
            HStack {
                Text("Quantity")
                Spacer()
                TextField("0", text: $viewModel.quantityText)
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.trailing)
            }
            HStack {
                Text("Limit price")
                Spacer()
                Text("$")
                TextField("0.00", text: $viewModel.limitPriceText)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
            }
            Picker("Duration", selection: $viewModel.duration) {
                ForEach(OrderDuration.allCases) { d in
                    Text(d.displayName).tag(d)
                }
            }
        }
    }

    @ViewBuilder
    private var phaseSection: some View {
        switch viewModel.phase {
        case .editing:
            Section {
                Button("Preview sell order") {
                    Task { await viewModel.preview(using: session) }
                }
                .disabled(!viewModel.canPreview)
            }
        case .previewing:
            Section { HStack { ProgressView(); Text("Previewing…") } }
        case .previewed(let preview):
            Section("Preview") {
                if let c = preview.estimatedCommission {
                    LabeledContent("Estimated commission", value: String(format: "$%.2f", c))
                }
                if let total = preview.estimatedTotalAmount {
                    LabeledContent("Estimated total credit", value: String(format: "$%.2f", total))
                }
                ForEach(preview.messages, id: \.self) { m in
                    Text(m).font(.footnote).foregroundStyle(.secondary)
                }
            }
            Section {
                Button(role: .destructive) {
                    Task { await viewModel.place(using: session) }
                } label: { Text("Place order") }
                Button("Edit") { viewModel.backToEditing() }
            }
        case .placing:
            Section { HStack { ProgressView(); Text("Placing order…") } }
        case .placed(let confirmation):
            ConfirmationView(confirmation: confirmation, onDone: { dismiss() })
        case .failed(let message):
            Section("Error") {
                Text(message).foregroundStyle(.red)
                Button("Back") { viewModel.backToEditing() }
            }
        }
    }
}

private struct ConfirmationView: View {
    let confirmation: SellOrderViewModel.ConfirmationSummary
    let onDone: () -> Void

    var body: some View {
        Section {
            HStack {
                Image(systemName: "checkmark.seal.fill").foregroundStyle(.green).font(.largeTitle)
                VStack(alignment: .leading) {
                    Text("Order placed").font(.headline)
                    Text("Order #\(confirmation.orderId)").font(.subheadline).foregroundStyle(.secondary)
                }
            }
        }
        Section("Details") {
            LabeledContent("Symbol", value: confirmation.symbol)
            LabeledContent("Side", value: "SELL (Limit)")
            LabeledContent("Quantity", value: String(confirmation.quantity))
            LabeledContent("Limit price", value: String(format: "$%.2f", confirmation.limitPrice))
            LabeledContent("Placed at", value: confirmation.placedAt.formatted(date: .abbreviated, time: .standard))
        }
        if !confirmation.messages.isEmpty {
            Section("Messages") {
                ForEach(confirmation.messages, id: \.self) { Text($0).font(.footnote) }
            }
        }
        Section {
            Button("Done", action: onDone)
        }
    }
}
