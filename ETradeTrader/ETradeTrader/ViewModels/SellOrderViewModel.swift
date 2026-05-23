import Foundation

@MainActor
final class SellOrderViewModel: ObservableObject {
    enum Phase: Equatable {
        case editing
        case previewing
        case previewed(PreviewSummary)
        case placing
        case placed(ConfirmationSummary)
        case failed(String)
    }

    struct PreviewSummary: Equatable {
        let previewId: Int64
        let estimatedCommission: Double?
        let estimatedTotalAmount: Double?
        let messages: [String]
    }

    struct ConfirmationSummary: Equatable {
        let orderId: Int64
        let symbol: String
        let quantity: Int
        let limitPrice: Double
        let placedAt: Date
        let messages: [String]
    }

    @Published var phase: Phase = .editing
    @Published var quantityText: String
    @Published var limitPriceText: String
    @Published var duration: OrderDuration = .goodForDay

    let position: Position
    let accountIdKey: String
    private var currentRequest: LimitSellRequest?

    init(accountIdKey: String, position: Position) {
        self.accountIdKey = accountIdKey
        self.position = position
        self.quantityText = String(Int(position.quantity))
        if let last = position.lastPrice {
            self.limitPriceText = String(format: "%.2f", last)
        } else {
            self.limitPriceText = ""
        }
    }

    var quantity: Int? { Int(quantityText) }
    var limitPrice: Double? { Double(limitPriceText) }

    var canPreview: Bool {
        guard let q = quantity, q > 0, q <= Int(position.quantity),
              let p = limitPrice, p > 0 else { return false }
        if case .previewing = phase { return false }
        if case .placing = phase { return false }
        return true
    }

    func preview(using session: ETradeSession) async {
        guard let q = quantity, let p = limitPrice else { return }
        phase = .previewing
        do {
            let creds = try session.credentials()
            let req = LimitSellRequest(
                accountIdKey: accountIdKey,
                symbol: position.symbol,
                quantity: q,
                limitPrice: p,
                duration: duration
            )
            currentRequest = req
            let resp = try await session.client.previewLimitSell(request: req, credentials: creds)
            let pid = resp.previewOrderResponse.previewIds?.first?.previewId ?? 0
            let order = resp.previewOrderResponse.order?.first
            let messages = (order?.messages?.message ?? []).compactMap { $0.description }
            phase = .previewed(PreviewSummary(
                previewId: pid,
                estimatedCommission: order?.estimatedCommission,
                estimatedTotalAmount: order?.estimatedTotalAmount,
                messages: messages
            ))
        } catch {
            phase = .failed((error as? LocalizedError)?.errorDescription ?? error.localizedDescription)
        }
    }

    func place(using session: ETradeSession) async {
        guard case .previewed(let preview) = phase,
              let req = currentRequest else { return }
        phase = .placing
        do {
            let creds = try session.credentials()
            let resp = try await session.client.placeLimitSell(
                request: req,
                previewId: preview.previewId,
                credentials: creds
            )
            let orderId = resp.placeOrderResponse.orderIds?.first?.orderId ?? 0
            let order = resp.placeOrderResponse.order?.first
            let messages = (order?.messages?.message ?? []).compactMap { $0.description }
            phase = .placed(ConfirmationSummary(
                orderId: orderId,
                symbol: req.symbol,
                quantity: req.quantity,
                limitPrice: req.limitPrice,
                placedAt: Date(),
                messages: messages
            ))
        } catch {
            phase = .failed((error as? LocalizedError)?.errorDescription ?? error.localizedDescription)
        }
    }

    func backToEditing() {
        phase = .editing
    }
}
