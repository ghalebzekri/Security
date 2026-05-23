import SwiftUI

struct LoginView: View {
    @EnvironmentObject var session: ETradeSession
    @State private var authorizeURL: URL?
    @State private var verifier: String = ""
    @State private var status: String = ""
    @State private var isWorking = false
    @State private var showError = false
    @State private var errorMessage = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Environment") {
                    Picker("API", selection: Binding(
                        get: { session.settings.environment },
                        set: { session.switchEnvironment(to: $0) }
                    )) {
                        ForEach(APIEnvironment.allCases) { env in
                            Text(env.displayName).tag(env)
                        }
                    }
                    .pickerStyle(.segmented)

                    if !hasConsumerCredentials {
                        NavigationLink("Add API credentials…") { SettingsView() }
                    }
                }

                Section("Step 1 — Authorize with E*Trade") {
                    Button {
                        Task { await startAuthorization() }
                    } label: {
                        HStack {
                            Text("Get authorization URL")
                            Spacer()
                            if isWorking { ProgressView() }
                        }
                    }
                    .disabled(!hasConsumerCredentials || isWorking)

                    if let url = authorizeURL {
                        Link(destination: url) {
                            Label("Open E*Trade authorize page", systemImage: "safari")
                        }
                        Text("Sign in on the E*Trade page, accept the terms, then copy the 5-character verifier shown.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Step 2 — Enter the verifier code") {
                    TextField("Verifier (e.g. WX4F7)", text: $verifier)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                    Button("Complete sign-in") {
                        Task { await completeSignIn() }
                    }
                    .disabled(verifier.trimmingCharacters(in: .whitespaces).isEmpty || session.pendingRequestToken == nil || isWorking)
                }

                if !status.isEmpty {
                    Section { Text(status).foregroundStyle(.secondary) }
                }
            }
            .navigationTitle("Sign in to E*Trade")
            .alert("Error", isPresented: $showError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(errorMessage)
            }
        }
    }

    private var hasConsumerCredentials: Bool {
        let env = session.settings.environment
        return !session.settings.consumerKey(for: env).isEmpty &&
               !session.settings.consumerSecret(for: env).isEmpty
    }

    private func startAuthorization() async {
        isWorking = true
        defer { isWorking = false }
        do {
            let url = try await session.beginAuthorization()
            authorizeURL = url
            status = "Open the link, log in, then paste the verifier below."
        } catch {
            present(error: error)
        }
    }

    private func completeSignIn() async {
        isWorking = true
        defer { isWorking = false }
        do {
            try await session.completeAuthorization(verifier: verifier)
            status = "Signed in."
        } catch {
            present(error: error)
        }
    }

    private func present(error: Error) {
        errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        showError = true
    }
}
