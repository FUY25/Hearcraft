import SwiftUI

/// Create assistant view with voice-guided creation flow.
struct CreateAssistantView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var apiKeyStore: APIKeyStore
    @Environment(\.dismiss) private var dismiss

    @StateObject private var audioService = AudioService()
    @StateObject private var geminiService = GeminiLiveService()

    @State private var errorMessage: String?
    @State private var didStartSession = false
    @State private var createdAssistant: AssistantConfig?
    @State private var showingRuntime = false
    @State private var transcriptEntries: [TranscriptEntry] = []
    @State private var isFinalizing = false
    @State private var lastFinishCueAt: Date?
    @State private var sessionStartedAt: Date?
    @State private var lastLogFileName: String?
    @State private var lastAssistantAudioAt: Date?

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color.hearcraftBackground,
                    Color.hearcraftPrimary.opacity(0.12),
                    Color.hearcraftBackground
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 28) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 12) {
                        Image(systemName: "waveform.circle.fill")
                            .font(.system(size: 30))
                            .foregroundColor(.hearcraftPrimary)
                            .accessibilityHidden(true)

                        Text("Create Craft")
                            .font(.system(size: 28, weight: .bold))
                            .foregroundColor(.hearcraftText)
                            .accessibilityAddTraits(.isHeader)
                    }

                    StatusPill(text: statusText)

                if let assistant = createdAssistant {
                    Text("Created: \(assistant.name). Say Open to start.")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(.hearcraftSecondary)
                } else {
                    Text("Speak naturally. When you’re ready, say: finish.")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(.hearcraftSecondary)
                }

                DebugConnectionPanel(service: geminiService, lastLogFileName: lastLogFileName)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 24)
                .padding(.top, 24)

                Spacer(minLength: 0)

                ZStack {
                    Circle()
                        .stroke(Color.hearcraftPrimary.opacity(0.18), lineWidth: 18)
                        .frame(width: 260, height: 260)

                    Circle()
                        .fill(Color.hearcraftPrimary.opacity(0.08))
                        .frame(width: 210, height: 210)

                    WaveformPlaceholder(level: audioService.audioLevel, isActive: audioService.isCapturing)
                        .frame(width: 220, height: 90)
                        .accessibilityHidden(true)
                }

                Spacer(minLength: 0)

                if let errorMessage {
                    Text("Error: \(errorMessage)")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.red)
                        .padding(.horizontal, 24)
                }
            }

        }
        .safeAreaInset(edge: .bottom) {
            VStack {
                HomeButton {
                    stopSession()
                    dismiss()
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 8)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 6)
            .background(Color.hearcraftBackground.opacity(0.96))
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
        .fullScreenCover(isPresented: $showingRuntime) {
            if let assistant = createdAssistant {
                AssistantRuntimeView(assistant: assistant)
            }
        }
    }

    private var statusText: String {
        if isFinalizing {
            return "Creating..."
        }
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

        let micGranted = await audioService.requestPermission()
        if !micGranted {
            errorMessage = "Microphone permission denied"
            return
        }

        geminiService.onAudioReceived = { [weak audioService] data in
            lastAssistantAudioAt = Date()
            audioService?.playAudio(data: data)
        }

        geminiService.onInputTranscription = { text in
            handleInputTranscription(text)
        }

        geminiService.onOutputTranscription = { text in
            appendTranscript(role: .assistant, text: text)
        }

        geminiService.onTextReceived = { text in
            appendTranscript(role: .assistant, text: text)
        }

        geminiService.onError = { error in
            errorMessage = error.localizedDescription
            sendFinishCueIfNeeded()
        }

        audioService.onAudioCaptured = { data in
            guard geminiService.isConnected else { return }
            Task { try? await geminiService.sendAudio(data: data) }
        }

        do {
            try await geminiService.connect(
                systemPrompt: MetaAIPrompt.creationModePrompt,
                speechSpeed: appState.userProfile.speechSpeed,
                responseModality: .audio,
                voiceName: appState.userProfile.preferredVoice,
                apiKey: apiKey,
                enableTranscription: true,
                enableWebSearch: true,
                allowBargeIn: false
            )
            sessionStartedAt = Date()
            audioService.setPlaybackRate(appState.userProfile.speechSpeed)
            startRecording()
            try? await geminiService.sendText(
                text: """
                Speak first with this narration:
                “I can help you build fun products for work or just for fun. I’ll guide you with a few questions. When we’re done, just say ‘finish.’”
                Then ask your first question. Keep it brief.
                """
            )
        } catch {
            errorMessage = error.localizedDescription
            sendFinishCueIfNeeded()
        }
    }

    private func startRecording() {
        guard errorMessage == nil else { return }
        do {
            try audioService.startCapturing()
        } catch {
            errorMessage = error.localizedDescription
            sendFinishCueIfNeeded()
        }
    }

    private func stopSession() {
        audioService.stopCapturing()
        audioService.stopPlayback()
        geminiService.disconnect()
    }

    private func decodeConfig(from text: String) -> AssistantConfig? {
        guard let jsonString = extractJSON(from: text),
              let data = jsonString.data(using: .utf8),
              let creationConfig = try? JSONDecoder().decode(CreationConfig.self, from: data) else {
            return nil
        }

        var assistant = AssistantConfig(
            name: creationConfig.name,
            creatorId: appState.userProfile.id,
            createdAt: Date(),
            isPublic: false,
            voiceConfig: creationConfig.voiceConfig,
            aiConfig: creationConfig.aiConfig,
            capabilities: creationConfig.capabilities,
            userContext: creationConfig.userContext
        )

        assistant.id = UUID().uuidString
        return assistant
    }

    private func extractJSON(from text: String) -> String? {
        if let startRange = text.range(of: "```json") {
            let afterStart = text[startRange.upperBound...]
            if let endRange = afterStart.range(of: "```") {
                return afterStart[..<endRange.lowerBound]
                    .trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }

        if let startRange = text.range(of: "```") {
            let afterStart = text[startRange.upperBound...]
            if let endRange = afterStart.range(of: "```") {
                return afterStart[..<endRange.lowerBound]
                    .trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }

        if let start = text.firstIndex(of: "{"),
           let end = text.lastIndex(of: "}") {
            let substring = text[start...end]
            return String(substring)
        }

        return nil
    }

    private func appendTranscript(role: TranscriptRole, text: String) {
        guard !isFinalizing else { return }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        transcriptEntries.append(TranscriptEntry(role: role, text: trimmed))
    }

    private func handleInputTranscription(_ text: String) {
        appendTranscript(role: .user, text: text)

        let normalized = VoiceCommandParser.normalized(text)
        if shouldAllowFinishTrigger(),
           VoiceCommandParser.containsPhrase(
            normalized,
            phrases: ["finish", "finish and create", "finish create", "finish & create", "i'm done", "im done", "start building"]
        ) {
            finalizeCreation()
            return
        }

        if createdAssistant != nil, VoiceCommandParser.containsPhrase(normalized, phrases: ["open", "start", "begin"]) {
            showingRuntime = true
            return
        }

        if VoiceCommandParser.containsPhrase(normalized, phrases: ["back", "home", "exit", "cancel"]) {
            stopSession()
            dismiss()
            return
        }

        if VoiceCommandParser.containsPhrase(
            normalized,
            phrases: ["that's all", "thats all", "all set", "ready", "done"]
        ) {
            sendFinishCueIfNeeded()
        }
    }

    private func sendFinishCueIfNeeded() {
        guard createdAssistant == nil, !isFinalizing else { return }
        let now = Date()
        if let last = lastFinishCueAt, now.timeIntervalSince(last) < 8 {
            return
        }
        lastFinishCueAt = now
        Task {
            try? await geminiService.sendText(
                text: "If the user sounds finished or if there was a problem, remind them to say: finish (or say start building)."
            )
        }
    }

    private func shouldAllowFinishTrigger() -> Bool {
        guard let sessionStartedAt else { return false }
        let now = Date()
        if now.timeIntervalSince(sessionStartedAt) < 30 {
            return false
        }
        if let lastAssistantAudioAt, now.timeIntervalSince(lastAssistantAudioAt) < 8 {
            return false
        }
        return true
    }

    private func finalizeCreation() {
        guard !isFinalizing else { return }
        guard let apiKey = apiKeyStore.apiKey, !apiKey.isEmpty else {
            errorMessage = "API key is missing"
            sendFinishCueIfNeeded()
            return
        }

        guard !transcriptEntries.isEmpty else {
            errorMessage = "Please describe your assistant first"
            sendFinishCueIfNeeded()
            return
        }

        isFinalizing = true
        errorMessage = nil

        Task {
            defer { isFinalizing = false }

            do {
                let transcript = transcriptEntries
                    .map { "\($0.role.rawValue): \($0.text)" }
                    .joined(separator: "\n")

                let prompt = """
                You are a configuration generator for Hearcraft.
                Based on the transcript below, produce a single JSON object that matches this schema.
                Return JSON only, no commentary and no code fences.

                Schema:
                {
                  "name": "Assistant Name",
                  "voiceConfig": {
                    "speechSpeed": 1.0,
                    "voiceName": "Puck|Charon|Kore|Fenrir|Aoede",
                    "language": "en-US"
                  },
                  "aiConfig": {
                    "systemPrompt": "A detailed system prompt for the assistant",
                    "thinkingLevel": "low|medium|high|none",
                    "temperature": 0.7
                  },
                  "capabilities": {
                    "camera": false,
                    "webSearch": false,
                    "googleMaps": false,
                    "location": false,
                    "memory": true,
                    "bargeIn": true
                  },
                  "userContext": {
                    "dietary": [],
                    "allergies": [],
                    "preferences": {}
                  }
                }

                Only set webSearch or location to true if the user explicitly asks or clearly implies it.
                Do not ask about tools unless the user's intent implies them.
                Choose voiceName to match the user's desired vibe. Use only:
                Puck, Charon, Kore, Fenrir, Aoede.
                If the user doesn't specify, infer from tone:
                - Calm/soothing: Aoede or Kore
                - Bold/energetic: Fenrir
                - Dramatic/serious: Charon
                - Friendly/neutral: Puck

                Transcript:
                \(transcript)
                """

                let textService = GeminiTextService(
                    apiKey: apiKey,
                    model: Constants.API.geminiStructuredModel
                )

                let response = try await textService.generateContent(prompt: prompt)
                let parsedConfig = decodeConfig(from: response)
                persistCreationLog(
                    transcript: transcript,
                    prompt: prompt,
                    response: response,
                    parsedConfig: parsedConfig
                )

                guard let config = parsedConfig else {
                    errorMessage = "Could not parse the assistant config. Try again."
                    sendFinishCueIfNeeded()
                    return
                }

                createdAssistant = config
                appState.addAssistant(config)
                audioService.stopCapturing()
                stopSession()
                showingRuntime = true
            } catch {
                errorMessage = error.localizedDescription
                sendFinishCueIfNeeded()
            }
        }
    }

    private func persistCreationLog(
        transcript: String,
        prompt: String,
        response: String,
        parsedConfig: AssistantConfig?
    ) {
        let log = CreationLog(
            createdAt: Date(),
            transcript: transcript,
            prompt: prompt,
            response: response,
            parsedConfig: parsedConfig
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601

        guard let data = try? encoder.encode(log) else { return }

        let fileManager = FileManager.default
        let baseURL = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first
        let logsURL = baseURL?.appendingPathComponent("CreationLogs")

        if let logsURL {
            try? fileManager.createDirectory(at: logsURL, withIntermediateDirectories: true)
            let timestamp = CreationLog.filenameDateFormatter.string(from: log.createdAt)
            let fileName = "creation-\(timestamp).json"
            let fileURL = logsURL.appendingPathComponent(fileName)
            try? data.write(to: fileURL, options: [.atomic])
            lastLogFileName = fileName
            print("Creation log saved: \(fileURL.path)")
        }
    }
}

private struct CreationConfig: Decodable {
    let name: String
    let voiceConfig: VoiceConfig
    let aiConfig: AIConfig
    let capabilities: Capabilities
    let userContext: UserContext
}

private struct CreationLog: Codable {
    let createdAt: Date
    let transcript: String
    let prompt: String
    let response: String
    let parsedConfig: AssistantConfig?

    static let filenameDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        return formatter
    }()
}

private enum TranscriptRole: String {
    case user = "USER"
    case assistant = "ASSISTANT"
}

private struct TranscriptEntry {
    let role: TranscriptRole
    let text: String
}

/// Waveform visualization driven by mic level
struct WaveformPlaceholder: View {
    let level: Float
    let isActive: Bool

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<20, id: \.self) { index in
                WaveformBar(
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

/// Small status pill for connection state
struct StatusPill: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 14, weight: .semibold))
            .foregroundColor(.hearcraftPrimary)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Color.hearcraftPrimary.opacity(0.12))
            .cornerRadius(999)
    }
}

/// Large home button for returning to dashboard
struct HomeButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 26, weight: .semibold))
                Text("Home")
                    .font(.system(size: 28, weight: .semibold))
            }
            .foregroundColor(.hearcraftPrimary)
            .frame(maxWidth: .infinity)
            .frame(height: 84)
            .background(Color.white.opacity(0.96))
            .cornerRadius(20)
            .shadow(color: Color.black.opacity(0.12), radius: 12, y: 6)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Return to dashboard")
    }
}

/// Debug overlay for Live API connection state
struct DebugConnectionPanel: View {
    @ObservedObject var service: GeminiLiveService
    let lastLogFileName: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Debug")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.hearcraftSecondary)

            Text("Connected: \(service.isConnected ? "yes" : "no")")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.hearcraftSecondary)

            Text("SetupComplete: \(service.didReceiveSetupComplete ? "yes" : "no")")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.hearcraftSecondary)

            if let lastClose = service.lastCloseInfo {
                Text("Close: \(lastClose)")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.hearcraftSecondary)
            }

            if let lastError = service.lastErrorMessage {
                Text("Error: \(lastError)")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.red)
            }

            if let lastLogFileName {
                Text("Log: \(lastLogFileName)")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.hearcraftSecondary)
            }
        }
        .padding(.top, 8)
    }
}

/// Individual waveform bar
struct WaveformBar: View {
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
        let base: CGFloat = 22
        let maxExtra: CGFloat = 120
        let scaled = CGFloat(min(max(level, 0), 1)) * maxExtra * multiplier
        return isActive ? base + scaled : base
    }
}

struct CreateAssistantView_Previews: PreviewProvider {
    static var previews: some View {
        CreateAssistantView()
            .environmentObject(AppState())
            .environmentObject(APIKeyStore())
    }
}
