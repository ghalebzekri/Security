import SwiftUI

struct MainTabView: View {
    var body: some View {
        TabView {
            AccountsListView()
                .tabItem { Label("Accounts", systemImage: "creditcard") }

            SettingsView()
                .tabItem { Label("Settings", systemImage: "gear") }
        }
    }
}
