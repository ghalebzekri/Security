import SwiftUI

struct RootView: View {
    @EnvironmentObject var session: ETradeSession

    var body: some View {
        Group {
            if session.isAuthenticated {
                MainTabView()
            } else {
                LoginView()
            }
        }
    }
}
