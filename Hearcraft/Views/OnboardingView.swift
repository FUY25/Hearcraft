import SwiftUI

/// Voice-only onboarding for first-time users.
struct OnboardingView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var apiKeyStore: APIKeyStore

    @StateObject private var audioService = AudioService()
    @StateObject private var geminiService = GeminiLiveService()

    @State private var didStartSession = false
    @State private var errorMessage: String?

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color.hearcraftBackground,
                    Color.hearcraftPrimary.opacity(0.12)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(alignment: .leading, spacing: 10) {
                Text("Onboarding")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundColor(.hearcraftText)
                    .accessibilityAddTraits(.isHeader)

                Text("Say Start to continue")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.hearcraftSecondary)

                Text("Say speed 1x, 2x, 3x, or 5x")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.hearcraftSecondary)

                if let errorMessage {
                    Text("Error: \(errorMessage)")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.red)
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 28)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .onAppear {
            if !didStartSession {
                didStartSession = true
                Task { await startSession() }
            }
        }
        .onDisappear {
            stopSession()
        }
    }

    private func startSession() async {
        errorMessage = nil

        guard let apiKey = apiKeyStore.apiKey, !apiKey.isEmpty else {
            errorMessage = "API key is missing"
            return
        }

        let micGranted = await audioService.requestPermission()
        if !micGranted {
            errorMessage = "Microphone permission denied"
            return
        }

        geminiService.onAudioReceived = { [weak audioService] data in
            audioService?.playAudio(data: data)
        }

        geminiService.onInputTranscription = { text in
            handleOnboardingCommand(text)
        }

        geminiService.onError = { error in
            errorMessage = error.localizedDescription
        }

        audioService.onAudioCaptured = { data in
            Task {
                try? await geminiService.sendAudio(data: data)
            }
        }

        do {
            try await geminiService.connect(
                systemPrompt: """
                You are Hearcraft Onboarding. Keep responses short and clear.
                Teach the user the command: "finish."
                Ask them to say "Start" when they are ready to continue.
                If they ask for speed, confirm 1x, 2x, 3x, or 5x.
                """,
                speechSpeed: appState.userProfile.speechSpeed,
                responseModality: .audio,
                voiceName: appState.userProfile.preferredVoice,
                apiKey: apiKey,
                enableTranscription: true,
                enableWebSearch: false
            )

            audioService.setPlaybackRate(appState.userProfile.speechSpeed)
            try audioService.startCapturing()
            try? await geminiService.sendText(
                text: """
                Welcome to Hearcraft. This is voice-only.
                When you are ready to finish creating a craft later, say: finish.
                You can say speed 1x, 2x, 3x, or 5x.
                When you're ready, say Start.
                """
            )
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func stopSession() {
        audioService.stopCapturing()
        audioService.stopPlayback()
        geminiService.disconnect()
    }

    private func handleOnboardingCommand(_ text: String) {
        let normalized = VoiceCommandParser.normalized(text)

        if let number = VoiceCommandParser.extractNumber(normalized) {
            let speed: Double?
            switch number {
            case 1: speed = 1.0
            case 2: speed = 2.0
            case 3: speed = 3.0
            case 5: speed = 5.0
            default: speed = nil
            }

            if let speed {
                appState.updateUserProfile(speechSpeed: speed)
                audioService.setPlaybackRate(speed)
                Task { try? await geminiService.sendText(text: "Okay. I'll use \(number)x speed.") }
                return
            }
        }

        if VoiceCommandParser.containsPhrase(normalized, phrases: ["slow", "normal", "default"]) {
            appState.updateUserProfile(speechSpeed: 1.0)
            audioService.setPlaybackRate(1.0)
            Task { try? await geminiService.sendText(text: "Okay. Normal speed.") }
            return
        }

        if VoiceCommandParser.containsPhrase(normalized, phrases: ["fast", "faster"]) {
            appState.updateUserProfile(speechSpeed: 3.0)
            audioService.setPlaybackRate(3.0)
            Task { try? await geminiService.sendText(text: "Okay. Fast speed.") }
            return
        }

        if VoiceCommandParser.containsPhrase(normalized, phrases: ["start", "continue", "ready", "begin"]) {
            stopSession()
            appState.completeOnboarding()
        }
    }
}

struct OnboardingView_Previews: PreviewProvider {
    static var previews: some View {
        OnboardingView()
            .environmentObject(AppState())
            .environmentObject(APIKeyStore())
    }
}
