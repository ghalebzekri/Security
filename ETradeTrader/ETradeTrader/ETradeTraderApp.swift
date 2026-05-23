import SwiftUI

@main
struct ETradeTraderApp: App {
    @StateObject private var session = ETradeSession()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(session)
        }
    }
}
