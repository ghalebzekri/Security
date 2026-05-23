import Foundation

/// Request payload for previewing/placing a limit-sell order.
struct LimitSellRequest {
    let accountIdKey: String
    let symbol: String
    let quantity: Int
    let limitPrice: Double
    let duration: OrderDuration
    let clientOrderId: String

    init(
        accountIdKey: String,
        symbol: String,
        quantity: Int,
        limitPrice: Double,
        duration: OrderDuration = .goodForDay,
        clientOrderId: String = Self.generateClientOrderId()
    ) {
        self.accountIdKey = accountIdKey
        self.symbol = symbol
        self.quantity = quantity
        self.limitPrice = limitPrice
        self.duration = duration
        self.clientOrderId = clientOrderId
    }

    /// E*Trade requires a unique alphanumeric clientOrderId of ≤ 20 chars per order.
    static func generateClientOrderId() -> String {
        let chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
        return String((0..<20).compactMap { _ in chars.randomElement() })
    }
}

enum OrderDuration: String, CaseIterable, Identifiable {
    case goodForDay = "GOOD_FOR_DAY"
    case goodTillCancel = "GOOD_UNTIL_CANCEL"
    case immediateOrCancel = "IMMEDIATE_OR_CANCEL"
    case fillOrKill = "FILL_OR_KILL"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .goodForDay: return "Good for Day"
        case .goodTillCancel: return "Good 'til Cancel"
        case .immediateOrCancel: return "Immediate or Cancel"
        case .fillOrKill: return "Fill or Kill"
        }
    }
}

// MARK: - Preview / Place response decoding

struct PreviewOrderResponse: Codable {
    struct Root: Codable {
        let orderType: String?
        let previewIds: [PreviewId]?
        let previewTime: TimeInterval?
        let dstFlag: Bool?
        let accountId: String?
        let order: [OrderDetail]?

        enum CodingKeys: String, CodingKey {
            case orderType, previewTime, dstFlag, accountId
            case previewIds = "PreviewIds"
            case order = "Order"
        }
    }

    struct PreviewId: Codable {
        let previewId: Int64
    }

    let previewOrderResponse: Root

    enum CodingKeys: String, CodingKey {
        case previewOrderResponse = "PreviewOrderResponse"
    }
}

struct PlaceOrderResponse: Codable {
    struct Root: Codable {
        let orderType: String?
        let orderIds: [OrderId]?
        let placedTime: TimeInterval?
        let accountId: String?
        let order: [OrderDetail]?

        enum CodingKeys: String, CodingKey {
            case orderType, placedTime, accountId
            case orderIds = "OrderIds"
            case order = "Order"
        }
    }

    struct OrderId: Codable {
        let orderId: Int64
    }

    let placeOrderResponse: Root

    enum CodingKeys: String, CodingKey {
        case placeOrderResponse = "PlaceOrderResponse"
    }
}

struct OrderDetail: Codable {
    let estimatedCommission: Double?
    let estimatedTotalAmount: Double?
    let messages: Messages?
    let instrument: [Instrument]?

    enum CodingKeys: String, CodingKey {
        case estimatedCommission, estimatedTotalAmount
        case messages = "Messages"
        case instrument = "Instrument"
    }

    struct Messages: Codable {
        let message: [Message]?

        enum CodingKeys: String, CodingKey {
            case message = "Message"
        }
    }

    struct Message: Codable {
        let description: String?
        let code: Int?
        let type: String?
    }

    struct Instrument: Codable {
        let symbolDescription: String?
        let orderAction: String?
        let quantityType: String?
        let quantity: Double?
        let filledQuantity: Double?
        let averageExecutionPrice: Double?
        let product: Product?

        enum CodingKeys: String, CodingKey {
            case symbolDescription, orderAction, quantityType, quantity
            case filledQuantity, averageExecutionPrice
            case product = "Product"
        }
    }

    struct Product: Codable {
        let symbol: String?
        let securityType: String?
    }
}
