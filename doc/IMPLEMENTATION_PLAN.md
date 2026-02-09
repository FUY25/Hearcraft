# Hearcraft Implementation Plan

> **Context:** Solo developer, 24-hour hackathon, iOS (SwiftUI), Firebase backend

---

## Tech Stack

| Layer | Technology |
|-------|------------|
| **Platform** | iOS 17+ |
| **UI Framework** | SwiftUI |
| **AI** | Gemini Live API (`gemini-2.5-flash-native-audio-preview-12-2025`) |
| **Backend** | Firebase (Auth, Firestore, optional Cloud Functions) |
| **Audio** | AVFoundation (microphone), Gemini Live API (native audio) |
| **Camera** | AVFoundation → Gemini Live API video input |
| **Networking** | URLSession WebSocket for Live API |

---

## Project Structure

```
Hearcraft/
├── HearcraftApp.swift              # App entry point
├── Models/
│   ├── AssistantConfig.swift        # Config schema (Codable)
│   ├── UserProfile.swift            # Global user preferences
│   └── AppState.swift               # App-wide state
├── Views/
│   ├── OnboardingView.swift         # First launch setup
│   ├── MainTabView.swift            # Two-tab layout
│   ├── CreateAssistantView.swift    # Creation flow UI
│   ├── AssistantListView.swift      # My assistants + community
│   ├── AssistantRuntimeView.swift   # Active conversation UI
│   └── Components/
│       ├── VoiceButton.swift        # Large talk button
│       ├── WaveformView.swift       # Audio visualization
│       └── AccessibleCard.swift     # Accessible list item
├── Services/
│   ├── GeminiLiveService.swift      # WebSocket connection to Live API
│   ├── AudioService.swift           # Microphone capture & playback
│   ├── CameraService.swift          # Camera capture for Live API
│   ├── ConfigService.swift          # Save/load configs
│   └── FirebaseService.swift        # Auth & Firestore
├── Prompts/
│   ├── MetaAIPrompt.swift           # Creation mode system prompt
│   └── PromptBuilder.swift          # Build runtime prompts from config
├── Utilities/
│   ├── AccessibilityHelpers.swift   # VoiceOver utilities
│   └── HapticManager.swift          # Haptic feedback
└── Resources/
    ├── Assets.xcassets              # App icons, colors
    └── PresetAssistants.json        # Pre-made assistants for demo
```

---

## 24-Hour Timeline

### Hour 0-1: Project Setup
- [ ] Create Xcode project (SwiftUI, iOS 17+)
- [ ] Set up Firebase project (Auth, Firestore)
- [ ] Add Firebase SDK via SPM
- [ ] Configure Gemini API key (secure storage)
- [ ] Set up Git repository

### Hour 1-3: Core Audio & Gemini Connection
- [ ] Implement `AudioService.swift`
  - Microphone capture (16kHz, mono, PCM)
  - Audio playback (24kHz from Gemini)
  - Request microphone permission
- [ ] Implement `GeminiLiveService.swift`
  - WebSocket connection to Live API
  - Send audio chunks
  - Receive and parse responses
  - Handle session setup with `speechConfig`
- [ ] Test: Can speak and get voice response

### Hour 3-5: Creation Flow (Meta-AI)
- [ ] Create `MetaAIPrompt.swift` with system prompt
- [ ] Implement `CreateAssistantView.swift`
  - Large "Start Creating" button
  - Waveform visualization while speaking
  - Display assistant name when complete
- [ ] Parse JSON config from Gemini response
- [ ] Implement `AssistantConfig.swift` model
- [ ] Test: Create an assistant via voice, get config JSON

### Hour 5-7: Config Storage & Retrieval
- [ ] Implement `ConfigService.swift`
  - Save config to Firestore
  - Load user's configs
  - Load community configs (public)
- [ ] Implement `FirebaseService.swift`
  - Anonymous auth (simple for hackathon)
  - Firestore read/write
- [ ] Test: Create assistant, close app, reopen, assistant persists

### Hour 7-9: Runtime Mode
- [ ] Implement `AssistantRuntimeView.swift`
  - Inject saved config as system prompt
  - Full-screen conversation UI
  - Exit button (voice: "exit" or tap)
- [ ] Implement `PromptBuilder.swift`
  - Convert config JSON to system prompt
  - Add capabilities (camera, web search flags)
- [ ] Test: Open saved assistant, have conversation

### Hour 9-11: Camera Integration
- [ ] Implement `CameraService.swift`
  - Camera capture
  - Convert frames for Gemini Live API
- [ ] Add camera toggle to runtime view
- [ ] Send video frames when camera enabled
- [ ] Test: Point at object, assistant describes it

### Hour 11-13: Assistant List & Community
- [ ] Implement `AssistantListView.swift`
  - "My Assistants" section
  - "Community" section
  - Voice-navigable list
- [ ] Implement share functionality
  - Set `is_public: true` in Firestore
- [ ] Add 3-5 pre-made assistants to Firestore
- [ ] Test: Browse community, add assistant to my list

### Hour 13-15: Onboarding & Global Settings
- [ ] Implement `OnboardingView.swift`
  - Voice-guided setup
  - Set speech speed preference
  - Set voice preference
- [ ] Store global settings in UserDefaults
- [ ] Apply settings to all Gemini sessions
- [ ] Test: Complete onboarding, settings persist

### Hour 15-18: Accessibility Polish
- [ ] Add VoiceOver labels to all UI elements
- [ ] Implement `AccessibilityHelpers.swift`
- [ ] Add haptic feedback for actions
- [ ] Test with VoiceOver enabled
- [ ] Ensure 100% eyes-free operation
- [ ] Large touch targets (minimum 48x48pt)
- [ ] High contrast colors

### Hour 18-20: Edge Cases & Stability
- [ ] Handle network errors gracefully
- [ ] Handle Gemini API errors
- [ ] Handle microphone permission denied
- [ ] Handle camera permission denied
- [ ] Add loading states
- [ ] Test: Airplane mode, permission denied scenarios

### Hour 20-22: Demo Preparation
- [ ] Create 5 pre-made assistants in Firestore:
  - Recipe Reader
  - Medicine Checker
  - Shopping Buddy
  - Wardrobe Helper
  - Document Reader
- [ ] Practice demo flow (3 minutes)
- [ ] Record backup video (in case of live demo issues)

### Hour 22-24: Final Testing & Buffer
- [ ] Full end-to-end test
- [ ] Test on physical device (not just simulator)
- [ ] Fix any last-minute bugs
- [ ] Prepare pitch slides if needed
- [ ] Rest before presentation

---

## Key Implementation Details

### 1. Gemini Live API Connection (WebSocket)

```swift
// GeminiLiveService.swift - Core connection

import Foundation

class GeminiLiveService: ObservableObject {
    private var webSocket: URLSessionWebSocketTask?
    private let apiKey: String
    private let model = "gemini-2.5-flash-native-audio-preview-12-2025"

    @Published var isConnected = false
    @Published var isListening = false

    func connect(systemPrompt: String, speechSpeed: Double) async throws {
        let url = URL(string: "wss://generativelanguage.googleapis.com/ws/google.ai.generativelanguage.v1beta.GenerativeService.BidiGenerateContent?key=\(apiKey)")!

        webSocket = URLSession.shared.webSocketTask(with: url)
        webSocket?.resume()

        // Send setup message
        let setup: [String: Any] = [
            "setup": [
                "model": "models/\(model)",
                "generationConfig": [
                    "responseModalities": ["AUDIO"],
                    "speechConfig": [
                        "voiceConfig": [
                            "prebuiltVoiceConfig": [
                                "voiceName": "Kore"
                            ]
                        ]
                    ]
                ],
                "systemInstruction": [
                    "parts": [["text": systemPrompt]]
                ]
            ]
        ]

        try await send(setup)
        isConnected = true
        startReceiving()
    }

    func sendAudio(_ data: Data) async throws {
        let message: [String: Any] = [
            "realtimeInput": [
                "audio": [
                    "data": data.base64EncodedString(),
                    "mimeType": "audio/pcm;rate=16000"
                ]
            ]
        ]
        try await send(message)
    }

    // ... receive handling, disconnect, etc.
}
```

### 2. Audio Capture (AVFoundation)

```swift
// AudioService.swift - Microphone capture

import AVFoundation

class AudioService: ObservableObject {
    private var audioEngine: AVAudioEngine?
    private var inputNode: AVAudioInputNode?

    var onAudioCaptured: ((Data) -> Void)?

    func startCapturing() throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .voiceChat)
        try session.setActive(true)

        audioEngine = AVAudioEngine()
        inputNode = audioEngine?.inputNode

        let format = AVAudioFormat(
            commonFormat: .pcmFormatInt16,
            sampleRate: 16000,
            channels: 1,
            interleaved: true
        )!

        inputNode?.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            let data = self.bufferToData(buffer)
            self.onAudioCaptured?(data)
        }

        try audioEngine?.start()
    }

    func stopCapturing() {
        inputNode?.removeTap(onBus: 0)
        audioEngine?.stop()
    }

    private func bufferToData(_ buffer: AVAudioPCMBuffer) -> Data {
        let audioBuffer = buffer.int16ChannelData![0]
        return Data(bytes: audioBuffer, count: Int(buffer.frameLength) * 2)
    }
}
```

### 3. Config Model

```swift
// AssistantConfig.swift

import Foundation

struct AssistantConfig: Codable, Identifiable {
    var id: String = UUID().uuidString
    var name: String
    var creatorId: String
    var createdAt: Date = Date()
    var isPublic: Bool = false

    var voiceConfig: VoiceConfig
    var aiConfig: AIConfig
    var capabilities: Capabilities
    var userContext: UserContext

    struct VoiceConfig: Codable {
        var speechSpeed: Double = 1.0  // 0.5 - 2.0
        var voiceName: String = "Kore"
        var language: String = "en-US"
    }

    struct AIConfig: Codable {
        var systemPrompt: String
        var thinkingLevel: String = "minimal"
        var temperature: Double = 0.7
    }

    struct Capabilities: Codable {
        var camera: Bool = false
        var webSearch: Bool = false
        var googleMaps: Bool = false
        var location: Bool = false
        var memory: Bool = true
        var bargeIn: Bool = true
    }

    struct UserContext: Codable {
        var dietary: [String] = []
        var allergies: [String] = []
        var preferences: [String: String] = [:]
    }
}
```

### 4. Meta-AI System Prompt

```swift
// MetaAIPrompt.swift

let metaAISystemPrompt = """
You are Hearcraft, a friendly assistant helping visually impaired users create their own AI assistants.

YOUR ROLE:
- Understand what kind of assistant the user wants
- Ask simple, conversational questions to gather preferences
- NEVER use technical jargon (no "system prompt", "API", "parameters", "configuration")
- Generate a complete configuration when you have enough information

QUESTIONS TO NATURALLY DISCOVER (ask one at a time):
1. What should this assistant help with? → becomes the core purpose
2. Should it see through your camera? → camera capability
3. Should it search the internet for current info? → web search
4. Should it know your location for local info? → location/maps
5. Any dietary restrictions, allergies, or preferences to remember? → user context
6. How fast should it speak — slow, normal, or fast? → speech speed
7. What should we call this assistant? → name

CONVERSATION STYLE:
- Warm but efficient
- Ask ONE question at a time, wait for answer
- Offer suggestions when user seems unsure
- Confirm the final configuration before saving

WHEN YOU HAVE ALL INFORMATION, say "Perfect! Let me create [name] for you."
Then output ONLY this JSON (no other text after):

{"name":"...","system_prompt":"...","camera":true/false,"web_search":true/false,"location":true/false,"speech_speed":1.0,"user_context":{"dietary":[],"allergies":[],"preferences":{}}}
"""
```

### 5. Prompt Builder for Runtime

```swift
// PromptBuilder.swift

func buildRuntimePrompt(from config: AssistantConfig) -> String {
    var prompt = config.aiConfig.systemPrompt

    // Add VI-specific instructions
    prompt += """

    IMPORTANT CONTEXT:
    - You are speaking to a visually impaired user
    - Always describe things spatially (use clock-face directions: "at 2 o'clock")
    - Be concise but descriptive
    - Mention textures, sounds, and spatial relationships
    - Never say "as you can see" or reference visual elements the user can't perceive
    """

    // Add user context
    if !config.userContext.dietary.isEmpty {
        prompt += "\n- User dietary restrictions: \(config.userContext.dietary.joined(separator: ", "))"
    }
    if !config.userContext.allergies.isEmpty {
        prompt += "\n- User allergies: \(config.userContext.allergies.joined(separator: ", "))"
    }

    // Add capability instructions
    if config.capabilities.camera {
        prompt += "\n- You can see through the user's camera. Describe what you see when asked."
    }
    if config.capabilities.webSearch {
        prompt += "\n- You can search the web for current information. Use this for prices, news, etc."
    }
    if config.capabilities.location {
        prompt += "\n- You know the user's location. Use this for local recommendations and navigation."
    }

    return prompt
}
```

---

## Firebase Structure

### Firestore Collections

```
users/
  {userId}/
    profile: {
      speechSpeed: 1.5,
      voiceName: "Kore",
      language: "en-US",
      createdAt: timestamp
    }

assistants/
  {assistantId}/
    name: "Shop Buddy"
    creatorId: "user123"
    createdAt: timestamp
    isPublic: true
    voiceConfig: {...}
    aiConfig: {...}
    capabilities: {...}
    userContext: {...}
    metadata: {
      category: "shopping"
      downloads: 42
    }
```

### Security Rules (Basic)

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Users can read/write their own profile
    match /users/{userId} {
      allow read, write: if request.auth.uid == userId;
    }

    // Assistants: owner can write, public ones readable by all
    match /assistants/{assistantId} {
      allow read: if resource.data.isPublic == true || resource.data.creatorId == request.auth.uid;
      allow create: if request.auth.uid != null;
      allow update, delete: if resource.data.creatorId == request.auth.uid;
    }
  }
}
```

---

## Risk Mitigation

| Risk | Mitigation | Time Buffer |
|------|------------|-------------|
| Gemini Live API issues | Test connection in Hour 1-2, have fallback demo video | 2 hours |
| Audio capture problems | Use proven AVFoundation patterns, test early | 1 hour |
| Camera integration complex | Make it "nice to have", demo can work without | 2 hours |
| Firebase auth issues | Use anonymous auth, simplest possible | 30 min |
| VoiceOver bugs | Test every hour with VoiceOver on | Throughout |

---

## Demo Checklist

Before presenting:

- [ ] App opens with voice greeting
- [ ] Can create assistant via voice conversation
- [ ] Created assistant saved and appears in list
- [ ] Can open and use created assistant
- [ ] Camera describes objects (if implemented)
- [ ] Community assistants visible and usable
- [ ] Speech speed setting works
- [ ] Works 100% eyes-free with VoiceOver
- [ ] No crashes in happy path
- [ ] Backup video ready

---

## Dependencies (Swift Package Manager)

```swift
// Package.swift dependencies
dependencies: [
    .package(url: "https://github.com/firebase/firebase-ios-sdk.git", from: "10.0.0"),
]

// Products to include:
// - FirebaseAuth
// - FirebaseFirestore
```

---

## API Keys & Secrets

Store securely (not in git):

```swift
// Secrets.swift (add to .gitignore)
enum Secrets {
    static let geminiAPIKey = "your-api-key-here"
}

// Or use Xcode environment variables / .xcconfig files
```

---

## Post-Hackathon Improvements

If you continue after the hackathon:

1. **Add more capabilities**: Calendar, smart home, custom API integrations
2. **Improve sharing**: Ratings, reviews, featured assistants
3. **Offline mode**: Cache configs, queue actions
4. **Multi-language**: Localize creation flow
5. **Analytics**: Track usage patterns
6. **Monetization**: Premium voices, advanced capabilities

---

*Good luck with the hackathon!*
