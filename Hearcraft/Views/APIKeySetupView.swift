import SwiftUI

struct APIKeySetupView: View {
    @EnvironmentObject private var apiKeyStore: APIKeyStore
    @State private var apiKeyInput: String = ""
    @State private var showKey = false
    @State private var errorMessage: String?

    var body: some View {
        ZStack {
            Color.hearcraftBackground
                .ignoresSafeArea()

            VStack(spacing: 24) {
                Spacer()

                Text("Enter Gemini API Key")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(.hearcraftText)
                    .multilineTextAlignment(.center)

                Text("Your key stays on this device and is never committed to GitHub.")
                    .font(.system(size: 16))
                    .foregroundColor(.hearcraftSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)

                VStack(spacing: 12) {
                    if showKey {
                        TextField("AIza...", text: $apiKeyInput)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .padding()
                            .background(Color.white)
                            .cornerRadius(12)
                    } else {
                        SecureField("AIza...", text: $apiKeyInput)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .padding()
                            .background(Color.white)
                            .cornerRadius(12)
                    }

                    Button(action: { showKey.toggle() }) {
                        Text(showKey ? "Hide Key" : "Show Key")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.hearcraftPrimary)
                    }
                }
                .padding(.horizontal, 28)

                if let errorMessage {
                    Text(errorMessage)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.red)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                }

                Button(action: saveKey) {
                    Text("Save Key")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 60)
                        .background(Color.hearcraftPrimary)
                        .cornerRadius(18)
                        .padding(.horizontal, 32)
                }

                Spacer()
            }
        }
    }

    private func saveKey() {
        let trimmed = apiKeyInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            errorMessage = "Please paste your API key"
            return
        }

        do {
            try apiKeyStore.save(trimmed)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

struct APIKeySetupView_Previews: PreviewProvider {
    static var previews: some View {
        APIKeySetupView()
            .environmentObject(APIKeyStore())
    }
}
