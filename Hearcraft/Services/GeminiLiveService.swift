//
//  GeminiLiveService.swift
//  Hearcraft
//
//  WebSocket service for Gemini Live API real-time audio conversations
//

import Foundation
import Combine

/// Service for managing WebSocket connection to Gemini Live API
@MainActor
final class GeminiLiveService: NSObject, ObservableObject {

    // MARK: - Published Properties

    @Published var isConnected: Bool = false
    @Published var isListening: Bool = false
    @Published var lastResponse: String = ""
    @Published var lastErrorMessage: String?
    @Published var lastCloseInfo: String?
    @Published var didReceiveSetupComplete: Bool = false

    // MARK: - Callbacks

    /// Called when audio data is received from the API
    var onAudioReceived: ((Data) -> Void)?

    /// Called when text response is received
    var onTextReceived: ((String) -> Void)?

    /// Called when input audio transcription is received
    var onInputTranscription: ((String) -> Void)?

    /// Called when output audio transcription is received
    var onOutputTranscription: ((String) -> Void)?

    /// Called when an error occurs
    var onError: ((Error) -> Void)?

    /// Called when web search grounding metadata is received
    var onSearchEvent: (() -> Void)?

    // MARK: - Private Properties

    private let model = Constants.API.geminiModel
    private let baseURL = "wss://generativelanguage.googleapis.com/ws/google.ai.generativelanguage.v1beta.GenerativeService.BidiGenerateContent"

    private var webSocketTask: URLSessionWebSocketTask?
    private var urlSession: URLSession?
    private var isSetupComplete = false
    private var currentSystemPrompt: String = ""
    private var currentSpeechSpeed: Double = 1.0
    private var currentResponseModality: ResponseModality = .audio
    private var isTranscriptionEnabled: Bool = false
    private var isWebSearchEnabled: Bool = false
    private var allowBargeIn: Bool = true
    private var currentVoiceName: String = "Aoede"
    private var vadConfig = VADConfig()
    private var lastSearchCueAt: Date?

    // MARK: - Initialization

    override init() {
        super.init()
    }

    // MARK: - Public Methods

    /// Connect to Gemini Live API with system prompt and speech configuration
    /// - Parameters:
    ///   - systemPrompt: The system instruction for the AI assistant
    ///   - speechSpeed: Speech rate multiplier (0.5 to 2.0)
    ///   - responseModality: Output modality (audio or text)
    ///   - apiKey: Gemini API key
    func connect(
        systemPrompt: String,
        speechSpeed: Double = 1.0,
        responseModality: ResponseModality = .audio,
        voiceName: String = "Aoede",
        apiKey: String,
        enableTranscription: Bool = false,
        enableWebSearch: Bool = false,
        allowBargeIn: Bool = true
    ) async throws {
        guard !isConnected else { return }

        currentSystemPrompt = systemPrompt
        currentSpeechSpeed = speechSpeed
        currentResponseModality = responseModality
        isTranscriptionEnabled = enableTranscription
        isWebSearchEnabled = enableWebSearch
        self.allowBargeIn = allowBargeIn
        currentVoiceName = voiceName

        // Build URL with API key
        guard var urlComponents = URLComponents(string: baseURL) else {
            throw GeminiError.invalidURL
        }
        urlComponents.queryItems = [URLQueryItem(name: "key", value: apiKey)]

        guard let url = urlComponents.url else {
            throw GeminiError.invalidURL
        }

        // Create WebSocket connection
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 30
        configuration.timeoutIntervalForResource = 300

        urlSession = URLSession(configuration: configuration, delegate: self, delegateQueue: nil)

        var request = URLRequest(url: url)
        request.timeoutInterval = 30

        webSocketTask = urlSession?.webSocketTask(with: request)
        webSocketTask?.resume()

        // Wait for connection
        try await Task.sleep(nanoseconds: 500_000_000) // 0.5 second

        // Send setup message
        try await sendSetupMessage()

        isConnected = true
        isSetupComplete = true

        // Start receiving messages
        startReceiving()
    }

    /// Disconnect from the API
    func disconnect() {
        webSocketTask?.cancel(with: .goingAway, reason: nil)
        webSocketTask = nil
        urlSession?.invalidateAndCancel()
        urlSession = nil

        isConnected = false
        isListening = false
        isSetupComplete = false
        didReceiveSetupComplete = false
    }

    /// Send audio data to the API
    /// - Parameter data: PCM audio data (16-bit, 16kHz, mono)
    func sendAudio(data: Data) async throws {
        guard isConnected, isSetupComplete else {
            throw GeminiError.notConnected
        }

        isListening = true

        let base64Audio = data.base64EncodedString()

        let message: [String: Any] = [
            "realtimeInput": [
                "audio": [
                    "mimeType": "audio/pcm;rate=16000",
                    "data": base64Audio
                ]
            ]
        ]

        try await sendJSON(message)
    }

    /// Mark the start of user activity (optional)
    func sendActivityStart() async throws {
        guard isConnected, isSetupComplete else {
            throw GeminiError.notConnected
        }

        let message: [String: Any] = [
            "realtimeInput": [
                "activityStart": [:]
            ]
        ]

        try await sendJSON(message)
    }

    /// Mark the end of a user speaking turn
    func sendActivityEnd() async throws {
        guard isConnected, isSetupComplete else {
            throw GeminiError.notConnected
        }

        let message: [String: Any] = [
            "realtimeInput": [
                "activityEnd": [:]
            ]
        ]

        try await sendJSON(message)
    }

    /// Send a single video frame to the API
    /// - Parameters:
    ///   - data: Encoded image data (e.g., JPEG)
    ///   - mimeType: MIME type for the image data
    func sendVideo(data: Data, mimeType: String = "image/jpeg") async throws {
        guard isConnected, isSetupComplete else {
            throw GeminiError.notConnected
        }

        let base64Image = data.base64EncodedString()

        let message: [String: Any] = [
            "realtimeInput": [
                "video": [
                    "mimeType": mimeType,
                    "data": base64Image
                ]
            ]
        ]

        try await sendJSON(message)
    }

    /// Send text message to the API
    /// - Parameter text: Text message to send
    func sendText(text: String) async throws {
        guard isConnected, isSetupComplete else {
            throw GeminiError.notConnected
        }

        let message: [String: Any] = [
            "clientContent": [
                "turns": [
                    [
                        "role": "user",
                        "parts": [
                            ["text": text]
                        ]
                    ]
                ],
                "turnComplete": true
            ]
        ]

        try await sendJSON(message)
    }

    // MARK: - Private Methods

    private func sendSetupMessage() async throws {
        var setupPayload: [String: Any] = [
            "setup": [
                "model": "models/\(model)",
                "generationConfig": [
                    "responseModalities": [currentResponseModality.rawValue],
                    "speechConfig": [
                        "voiceConfig": [
                            "prebuiltVoiceConfig": [
                                "voiceName": currentVoiceName
                            ]
                        ]
                    ]
                ],
                "systemInstruction": [
                    "parts": [
                        ["text": currentSystemPrompt]
                    ]
                ]
            ]
        ]

        if isTranscriptionEnabled {
            if var setup = setupPayload["setup"] as? [String: Any] {
                setup["inputAudioTranscription"] = [:]
                setup["outputAudioTranscription"] = [:]
                setupPayload["setup"] = setup
            }
        }

        if isWebSearchEnabled {
            if var setup = setupPayload["setup"] as? [String: Any] {
                setup["tools"] = [
                    ["google_search": [:]]
                ]
                setupPayload["setup"] = setup
            }
        }

        if var setup = setupPayload["setup"] as? [String: Any] {
            setup["realtimeInputConfig"] = [
                "automaticActivityDetection": [
                    "disabled": false,
                    "startOfSpeechSensitivity": vadConfig.startSensitivity,
                    "endOfSpeechSensitivity": vadConfig.endSensitivity,
                    "prefixPaddingMs": vadConfig.prefixPaddingMs,
                    "silenceDurationMs": vadConfig.silenceDurationMs
                ],
                "activityHandling": allowBargeIn
                    ? "START_OF_ACTIVITY_INTERRUPTS"
                    : "NO_INTERRUPTION"
            ]
            setupPayload["setup"] = setup
        }

        try await sendJSON(setupPayload)

        // Wait for setup confirmation
        try await Task.sleep(nanoseconds: 300_000_000) // 0.3 second
    }

    private func sendJSON(_ dictionary: [String: Any]) async throws {
        let jsonData = try JSONSerialization.data(withJSONObject: dictionary)
        guard let jsonString = String(data: jsonData, encoding: .utf8) else {
            throw GeminiError.encodingError
        }

        let message = URLSessionWebSocketTask.Message.string(jsonString)
        try await webSocketTask?.send(message)
    }

    private func startReceiving() {
        webSocketTask?.receive { [weak self] result in
            Task { @MainActor in
                self?.handleReceiveResult(result)
            }
        }
    }

    private func handleReceiveResult(_ result: Result<URLSessionWebSocketTask.Message, Error>) {
        switch result {
        case .success(let message):
            handleMessage(message)
            // Continue receiving
            startReceiving()

        case .failure(let error):
            handleError(error)
        }
    }

    private func handleMessage(_ message: URLSessionWebSocketTask.Message) {
        switch message {
        case .string(let text):
            parseTextMessage(text)
        case .data(let data):
            if let text = String(data: data, encoding: .utf8) {
                parseTextMessage(text)
            }
        @unknown default:
            break
        }
    }

    private func parseTextMessage(_ text: String) {
        guard let data = text.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return
        }

        // Handle setup complete
        if let _ = json["setupComplete"] {
            isSetupComplete = true
            didReceiveSetupComplete = true
            return
        }

        // Handle server content (audio/text responses)
        if let serverContent = json["serverContent"] as? [String: Any] {
            parseServerContent(serverContent)
        }

        // Handle tool calls if needed
        if let toolCall = json["toolCall"] as? [String: Any] {
            handleToolCall(toolCall)
        }
    }

    private func parseServerContent(_ content: [String: Any]) {
        // Check if model turn is complete
        if let turnComplete = content["turnComplete"] as? Bool, turnComplete {
            isListening = false
        }

        if content["groundingMetadata"] != nil {
            triggerSearchCue()
        }

        if let inputTranscription = content["inputTranscription"] as? [String: Any],
           let text = inputTranscription["text"] as? String {
            onInputTranscription?(text)
        }

        if let outputTranscription = content["outputTranscription"] as? [String: Any],
           let text = outputTranscription["text"] as? String {
            onOutputTranscription?(text)
        }

        // Parse model turn parts
        guard let modelTurn = content["modelTurn"] as? [String: Any],
              let parts = modelTurn["parts"] as? [[String: Any]] else {
            return
        }

        for part in parts {
            // Handle text response
            if let text = part["text"] as? String {
                lastResponse = text
                onTextReceived?(text)
            }

            // Handle audio response
            if let inlineData = part["inlineData"] as? [String: Any],
               let base64Data = inlineData["data"] as? String,
               let audioData = Data(base64Encoded: base64Data) {
                onAudioReceived?(audioData)
            }
        }
    }

    private func handleToolCall(_ toolCall: [String: Any]) {
        // Placeholder for future tool call handling
        print("Tool call received: \(toolCall)")
    }

    private func triggerSearchCue() {
        let now = Date()
        if let last = lastSearchCueAt, now.timeIntervalSince(last) < 3 {
            return
        }
        lastSearchCueAt = now
        onSearchEvent?()
    }

    private func handleError(_ error: Error) {
        isConnected = false
        isListening = false
        lastErrorMessage = error.localizedDescription
        onError?(error)
    }
}

// MARK: - URLSessionWebSocketDelegate

extension GeminiLiveService: URLSessionWebSocketDelegate {

    nonisolated func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask, didOpenWithProtocol protocol: String?) {
        Task { @MainActor in
            self.isConnected = true
        }
    }

    nonisolated func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask, didCloseWith closeCode: URLSessionWebSocketTask.CloseCode, reason: Data?) {
        Task { @MainActor in
            self.isConnected = false
            self.isListening = false
            if let reason, let reasonText = String(data: reason, encoding: .utf8) {
                self.lastCloseInfo = "code=\(closeCode.rawValue) reason=\(reasonText)"
            } else {
                self.lastCloseInfo = "code=\(closeCode.rawValue)"
            }
        }
    }

    nonisolated func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        if let error = error {
            Task { @MainActor in
                self.handleError(error)
            }
        }
    }
}

// MARK: - Error Types

enum GeminiError: LocalizedError {
    case invalidURL
    case notConnected
    case encodingError
    case connectionFailed
    case setupFailed

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid API URL"
        case .notConnected:
            return "Not connected to Gemini API"
        case .encodingError:
            return "Failed to encode message"
        case .connectionFailed:
            return "WebSocket connection failed"
        case .setupFailed:
            return "Failed to setup session"
        }
    }
}

enum ResponseModality: String {
    case audio = "AUDIO"
    case text = "TEXT"
}

struct VADConfig {
    var startSensitivity: String = "START_SENSITIVITY_HIGH"
    var endSensitivity: String = "END_SENSITIVITY_HIGH"
    var prefixPaddingMs: Int = 40
    var silenceDurationMs: Int = 120
}
