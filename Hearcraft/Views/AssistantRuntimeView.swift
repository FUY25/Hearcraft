import SwiftUI

/// Full screen conversation view for interacting with an assistant.
/// Camera starts automatically when enabled in the assistant config.
struct AssistantRuntimeView: View {
    let assistant: AssistantConfig

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var apiKeyStore: APIKeyStore
    @EnvironmentObject private var appState: AppState
    @StateObject private var audioService = AudioService()
    @StateObject private var geminiService = GeminiLiveService()
    @StateObject private var cameraService = CameraService()

    @State private var conversationMessages: [ConversationMessage] = []
    @State private var errorMessage: String?
    @State private var didStartSession = false
    @State private var sessionStartedAt: Date = Date()
    @State private var lastAssistantGoodbyeAt: Date?
    @State private var lastAssistantAudioAt: Date?

    var body: some View {
        ZStack {
            if assistant.capabilities.camera {
                CameraPreviewView(session: cameraService.previewSession)
                    .ignoresSafeArea()
            } else {
                LinearGradient(
                    colors: [
                        Color.hearcraftBackground,
                        accentColor.opacity(0.15),
                        Color.hearcraftBackground
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
            }

            if assistant.capabilities.camera {
                LinearGradient(
                    colors: [
                        Color.hearcraftBackground.opacity(0.9),
                        Color.hearcraftBackground.opacity(0.2),
                        Color.clear
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
            }

            if assistant.capabilities.camera {
                CameraOverlay(
                    name: assistant.name,
                    status: runtimeStatusText,
                    errorMessage: errorMessage
                )
                .padding(.horizontal, 20)
                .padding(.top, 28)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            } else {
                CharacterStage(
                    name: assistant.name,
                    summary: assistant.displayDescription,
                    status: runtimeStatusText,
                    errorMessage: errorMessage,
                    level: audioService.audioLevel,
                    isListening: geminiService.isListening,
                    accent: accentColor
                )
                .padding(.horizontal, 24)
                .padding(.top, 40)
                .padding(.bottom, 24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .gesture(
            DragGesture(minimumDistance: 50)
                .onEnded { value in
                    if value.translation.width < -80 && abs(value.translation.height) < 60 {
                        stopSession()
                        dismiss()
                    }
                }
        )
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

    private var accentColor: Color {
        let palette: [Color] = [
            .hearcraftPrimary,
            .hearcraftSecondary,
            Color(red: 0.88, green: 0.52, blue: 0.25),
            Color(red: 0.32, green: 0.62, blue: 0.52),
            Color(red: 0.22, green: 0.45, blue: 0.85)
        ]
        let index = abs(assistant.name.hashValue) % palette.count
        return palette[index]
    }

    private var runtimeStatusText: String {
        if !geminiService.isConnected {
            return "Connecting..."
        }
        return geminiService.isListening ? "Listening..." : "Ready"
    }

    private func startSession() async {
        errorMessage = nil

        guard let apiKey = apiKeyStore.apiKey, !apiKey.isEmpty else {
            errorMessage = "API key is missing"
            return
        }

        let effectiveSpeed = appState.userProfile.speechSpeed

        let micGranted = await audioService.requestPermission()
        if !micGranted {
            errorMessage = "Microphone permission denied"
            return
        }

        if assistant.capabilities.camera {
            let cameraGranted = await cameraService.requestPermission()
            if !cameraGranted {
                errorMessage = "Camera permission denied"
                return
            }
        }

        geminiService.onAudioReceived = { [weak audioService] data in
            lastAssistantAudioAt = Date()
            audioService?.playAudio(data: data)
        }

        geminiService.onInputTranscription = { text in
            handleRuntimeCommand(text)
        }

        geminiService.onOutputTranscription = { text in
            if isGoodbyePhrase(text) {
                lastAssistantGoodbyeAt = Date()
            }
        }

        geminiService.onTextReceived = { text in
            let message = ConversationMessage(text: text, isUser: false)
            conversationMessages.append(message)
            if isGoodbyePhrase(text) {
                lastAssistantGoodbyeAt = Date()
            }
        }

        geminiService.onError = { error in
            errorMessage = error.localizedDescription
        }

        audioService.onAudioCaptured = { data in
            guard geminiService.isConnected else { return }
            Task { try? await geminiService.sendAudio(data: data) }
        }

        if assistant.capabilities.camera {
            cameraService.onFrameCaptured = { data in
                Task {
                    try? await geminiService.sendVideo(data: data)
                }
            }
        }

        do {
            sessionStartedAt = Date()
            var effectiveAssistant = assistant
            effectiveAssistant.voiceConfig.speechSpeed = effectiveSpeed
            let systemPrompt = PromptBuilder.buildRuntimePrompt(from: effectiveAssistant)
            try await geminiService.connect(
                systemPrompt: systemPrompt,
                speechSpeed: effectiveSpeed,
                responseModality: .audio,
                voiceName: assistant.voiceConfig.voiceName,
                apiKey: apiKey,
                enableTranscription: true,
                enableWebSearch: assistant.capabilities.webSearch,
                allowBargeIn: false
            )
            audioService.setPlaybackRate(effectiveSpeed)

            try audioService.startCapturing()

            if assistant.capabilities.camera {
                try cameraService.start()
            }

            let capabilitySummary = buildCapabilitySummary(from: assistant)
            if let openingLine = extractOpeningLine(from: assistant) {
                if isAutoStartNews(assistant) {
                    try? await geminiService.sendText(
                        text: """
                        Speak first. Start with exactly: “\(openingLine)”
                        Do not add filler like “sure thing” before the opening line.
                        Deliver the full 5-item news briefing immediately after the opening line.
                        If location is missing, ask once and then continue the briefing.
                        """
                    )
                } else {
                    try? await geminiService.sendText(
                        text: """
                        Speak first. Start with exactly: “\(openingLine)”
                        Do not add filler like “sure thing” before the opening line.
                        Then briefly explain how this craft works and mention enabled capabilities: \(capabilitySummary).
                        If the opening line already starts the experience, continue directly from there.
                        """
                    )
                }
            } else {
                try? await geminiService.sendText(
                    text: """
                    Begin the session by greeting the user.
                    Explain how this craft works and mention enabled capabilities: \(capabilitySummary).
                    Then ask what they want to do.
                    """
                )
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func stopSession() {
        audioService.stopCapturing()
        audioService.stopPlayback()
        cameraService.stop()
        geminiService.disconnect()
    }

    private func handleRuntimeCommand(_ text: String) {
        let normalized = VoiceCommandParser.normalized(text)
        guard shouldAllowGoodbyeExit() else { return }
        if VoiceCommandParser.containsPhrase(normalized, phrases: ["goodbye", "good bye", "bye"]) {
            stopSession()
            dismiss()
        }
    }

    private func shouldAllowGoodbyeExit() -> Bool {
        let now = Date()
        if now.timeIntervalSince(sessionStartedAt) < 30 {
            return false
        }
        if let lastAssistantGoodbyeAt, now.timeIntervalSince(lastAssistantGoodbyeAt) < 4 {
            return false
        }
        if let lastAssistantAudioAt, now.timeIntervalSince(lastAssistantAudioAt) < 8 {
            return false
        }
        return true
    }

    private func isGoodbyePhrase(_ text: String) -> Bool {
        let normalized = VoiceCommandParser.normalized(text)
        return VoiceCommandParser.containsPhrase(normalized, phrases: ["goodbye", "good bye", "bye"])
    }

    private func buildCapabilitySummary(from assistant: AssistantConfig) -> String {
        var items: [String] = []
        if assistant.capabilities.camera { items.append("camera") }
        if assistant.capabilities.webSearch { items.append("web search") }
        if assistant.capabilities.location { items.append("GPS location") }
        if assistant.capabilities.googleMaps { items.append("maps") }
        if items.isEmpty { items.append("voice-only conversation") }
        return items.joined(separator: ", ")
    }

    private func extractOpeningLine(from assistant: AssistantConfig) -> String? {
        let lines = assistant.aiConfig.systemPrompt
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        for line in lines {
            if line.lowercased().hasPrefix("opening line:") {
                return line.dropFirst("Opening line:".count).trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        return nil
    }

    private func isAutoStartNews(_ assistant: AssistantConfig) -> Bool {
        if assistant.id == "community-local-news" { return true }
        return assistant.name.lowercased().contains("local news")
    }

}

/// Conversation message model
struct ConversationMessage: Identifiable {
    let id = UUID()
    let text: String
    let isUser: Bool
}

private struct CameraOverlay: View {
    let name: String
    let status: String
    let errorMessage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(name)
                .font(.system(size: 22, weight: .semibold))
                .foregroundColor(.hearcraftText)
                .accessibilityAddTraits(.isHeader)

            Text(status)
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(.hearcraftSecondary)

            Text("Say Goodbye to exit")
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(.hearcraftSecondary)

            if let errorMessage {
                Text("Error: \(errorMessage)")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.red)
            }
        }
        .padding(.vertical, 8)
    }
}

private struct CharacterStage: View {
    let name: String
    let summary: String
    let status: String
    let errorMessage: String?
    let level: Float
    let isListening: Bool
    let accent: Color

    var body: some View {
        VStack(spacing: 28) {
            VStack(alignment: .leading, spacing: 8) {
                Text(name)
                    .font(.system(size: 26, weight: .bold))
                    .foregroundColor(.hearcraftText)
                    .accessibilityAddTraits(.isHeader)

                Text(summary)
                    .font(.system(size: 17, weight: .medium))
                    .foregroundColor(.hearcraftSecondary)
                    .lineLimit(3)

                Text(status)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.hearcraftSecondary)

                Text("Say Goodbye to exit")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.hearcraftSecondary)

                if let errorMessage {
                    Text("Error: \(errorMessage)")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.red)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            ZStack {
                Circle()
                    .stroke(accent.opacity(0.25), lineWidth: 18)
                    .frame(width: 260, height: 260)

                Circle()
                    .fill(accent.opacity(0.12))
                    .frame(width: 210, height: 210)

                Text(initials(from: name))
                    .font(.system(size: 64, weight: .bold))
                    .foregroundColor(accent)
                    .accessibilityHidden(true)

                RuntimeWaveform(level: level, isActive: isListening)
                    .frame(width: 220, height: 90)
                    .accessibilityHidden(true)
            }
        }
    }

    private func initials(from name: String) -> String {
        let parts = name.split(separator: " ")
        if let first = parts.first {
            return String(first.prefix(1)).uppercased()
        }
        return "H"
    }
}

private struct RuntimeWaveform: View {
    let level: Float
    let isActive: Bool

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<16, id: \.self) { index in
                RuntimeWaveformBar(
                    level: level,
                    isActive: isActive,
                    multiplier: barMultiplier(for: index)
                )
            }
        }
    }

    private func barMultiplier(for index: Int) -> CGFloat {
        let phase = CGFloat(index % 6) / 6.0
        return 0.4 + (phase * 0.6)
    }
}

private struct RuntimeWaveformBar: View {
    let level: Float
    let isActive: Bool
    let multiplier: CGFloat

    var body: some View {
        RoundedRectangle(cornerRadius: 2)
            .fill(Color.hearcraftPrimary.opacity(isActive ? 1.0 : 0.3))
            .frame(width: 6, height: barHeight)
            .animation(.easeOut(duration: 0.12), value: barHeight)
    }

    private var barHeight: CGFloat {
        let base: CGFloat = 18
        let maxExtra: CGFloat = 90
        let scaled = CGFloat(min(max(level, 0), 1)) * maxExtra * multiplier
        return isActive ? base + scaled : base
    }
}

struct AssistantRuntimeView_Previews: PreviewProvider {
    static var previews: some View {
        AssistantRuntimeView(
            assistant: AssistantConfig.sampleAssistant
        )
        .environmentObject(APIKeyStore())
    }
}
