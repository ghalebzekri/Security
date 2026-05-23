import Foundation

struct OAuthToken: Codable, Equatable {
    let token: String
    let secret: String
}
