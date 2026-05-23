import Foundation

struct Account: Codable, Identifiable, Hashable {
    let accountId: String
    let accountIdKey: String
    let accountName: String?
    let accountDesc: String?
    let accountType: String?
    let institutionType: String?
    let accountStatus: String?

    var id: String { accountIdKey }

    var displayName: String {
        if let name = accountName, !name.isEmpty { return name }
        if let desc = accountDesc, !desc.isEmpty { return desc }
        return accountId
    }
}

struct AccountListResponse: Codable {
    struct Root: Codable {
        struct Accounts: Codable {
            let account: [Account]
            enum CodingKeys: String, CodingKey {
                case account = "Account"
            }
        }
        let accounts: Accounts
        enum CodingKeys: String, CodingKey {
            case accounts = "Accounts"
        }
    }
    let accountListResponse: Root

    enum CodingKeys: String, CodingKey {
        case accountListResponse = "AccountListResponse"
    }
}
