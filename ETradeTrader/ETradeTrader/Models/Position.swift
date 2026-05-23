import Foundation

struct Position: Codable, Identifiable, Hashable {
    let positionId: Int64
    let symbolDescription: String
    let dateAcquired: TimeInterval?
    let pricePaid: Double?
    let quantity: Double
    let marketValue: Double?
    let totalCost: Double?
    let totalGain: Double?
    let totalGainPct: Double?
    let daysGain: Double?
    let daysGainPct: Double?
    let pctOfPortfolio: Double?
    let quick: Quick?
    let product: Product?

    struct Quick: Codable, Hashable {
        let lastTrade: Double?
        let lastTradeTime: TimeInterval?
        let change: Double?
        let changePct: Double?
        let volume: Int64?
    }

    struct Product: Codable, Hashable {
        let symbol: String?
        let securityType: String?
    }

    var id: Int64 { positionId }

    /// Prefer the structured symbol from `Product`, fall back to the human
    /// description so we still have something to show.
    var symbol: String { product?.symbol ?? symbolDescription }
    var lastPrice: Double? { quick?.lastTrade }

    enum CodingKeys: String, CodingKey {
        case positionId, symbolDescription, dateAcquired, pricePaid, quantity
        case marketValue, totalCost, totalGain, totalGainPct
        case daysGain, daysGainPct, pctOfPortfolio
        case quick = "Quick"
        case product = "Product"
    }
}

struct PortfolioResponse: Codable {
    struct Root: Codable {
        struct AccountPortfolio: Codable {
            let accountId: String
            let position: [Position]?

            enum CodingKeys: String, CodingKey {
                case accountId
                case position = "Position"
            }
        }
        let accountPortfolio: [AccountPortfolio]?

        enum CodingKeys: String, CodingKey {
            case accountPortfolio = "AccountPortfolio"
        }
    }
    let portfolioResponse: Root

    enum CodingKeys: String, CodingKey {
        case portfolioResponse = "PortfolioResponse"
    }
}
