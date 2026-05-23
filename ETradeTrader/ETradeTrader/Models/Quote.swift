import Foundation

struct Quote: Codable, Hashable {
    let symbol: String
    let lastTrade: Double?
    let bid: Double?
    let ask: Double?
    let bidSize: Int?
    let askSize: Int?
    let totalVolume: Int64?
    let companyName: String?
    let changeClose: Double?
    let changeClosePercentage: Double?
    let high52: Double?
    let low52: Double?
}

struct QuoteResponse: Codable {
    struct Root: Codable {
        struct QuoteData: Codable {
            struct Product: Codable {
                let symbol: String
            }
            struct All: Codable {
                let lastTrade: Double?
                let bid: Double?
                let ask: Double?
                let bidSize: Int?
                let askSize: Int?
                let totalVolume: Int64?
                let companyName: String?
                let changeClose: Double?
                let changeClosePercentage: Double?
                let high52: Double?
                let low52: Double?
            }
            let product: Product
            let all: All

            enum CodingKeys: String, CodingKey {
                case product = "Product"
                case all = "All"
            }
        }
        let quoteData: [QuoteData]?

        enum CodingKeys: String, CodingKey {
            case quoteData = "QuoteData"
        }
    }
    let quoteResponse: Root

    enum CodingKeys: String, CodingKey {
        case quoteResponse = "QuoteResponse"
    }

    var quotes: [Quote] {
        (quoteResponse.quoteData ?? []).map { qd in
            Quote(
                symbol: qd.product.symbol,
                lastTrade: qd.all.lastTrade,
                bid: qd.all.bid,
                ask: qd.all.ask,
                bidSize: qd.all.bidSize,
                askSize: qd.all.askSize,
                totalVolume: qd.all.totalVolume,
                companyName: qd.all.companyName,
                changeClose: qd.all.changeClose,
                changeClosePercentage: qd.all.changeClosePercentage,
                high52: qd.all.high52,
                low52: qd.all.low52
            )
        }
    }
}
