import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var session: ETradeSession
    @State private var consumerKey: String = ""
    @State private var consumerSecret: String = ""
    @State private var saveMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Environment") {
                    Picker("API", selection: Binding(
                        get: { session.settings.environment },
                        set: { newValue in
                            session.switchEnvironment(to: newValue)
                            loadCurrentEnvCredentials()
                        }
                    )) {
                        ForEach(APIEnvironment.allCases) { env in
                            Text(env.displayName).tag(env)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section {
                    TextField("Consumer key", text: $consumerKey)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    SecureField("Consumer secret", text: $consumerSecret)
                    Button("Save credentials") { saveCredentials() }
                } header: {
                    Text("E*Trade API credentials (\(session.currentEnvironment.displayName))")
                } footer: {
                    Text("Stored in the iOS Keychain. Defaults are read from Info.plist if these fields are blank.")
                }

                if let msg = saveMessage {
                    Section { Text(msg).foregroundStyle(.secondary) }
                }

                Section {
                    if session.isAuthenticated {
                        Button(role: .destructive) {
                            session.signOut()
                        } label: { Text("Sign out") }
                    } else {
                        Text("Not signed in").foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Settings")
            .onAppear(perform: loadCurrentEnvCredentials)
        }
    }

    private func loadCurrentEnvCredentials() {
        let env = session.settings.environment
        consumerKey = session.settings.consumerKey(for: env)
        consumerSecret = session.settings.consumerSecret(for: env)
        saveMessage = nil
    }

    private func saveCredentials() {
        let env = session.settings.environment
        session.settings.setConsumerKey(consumerKey, for: env)
        session.settings.setConsumerSecret(consumerSecret, for: env)
        saveMessage = "Saved."
    }
}
