//
//  AssistantConfig.swift
//  Hearcraft
//
//  Created for iOS 17+
//

import Foundation

// MARK: - Main Assistant Configuration
struct AssistantConfig: Codable, Identifiable, Hashable {
    var id: String
    var name: String
    var creatorId: String
    var createdAt: Date
    var isPublic: Bool

    var voiceConfig: VoiceConfig
    var aiConfig: AIConfig
    var capabilities: Capabilities
    var userContext: UserContext

    init(
        id: String = UUID().uuidString,
        name: String = "New Assistant",
        creatorId: String = "",
        createdAt: Date = Date(),
        isPublic: Bool = false,
        voiceConfig: VoiceConfig = VoiceConfig(),
        aiConfig: AIConfig = AIConfig(),
        capabilities: Capabilities = Capabilities(),
        userContext: UserContext = UserContext()
    ) {
        self.id = id
        self.name = name
        self.creatorId = creatorId
        self.createdAt = createdAt
        self.isPublic = isPublic
        self.voiceConfig = voiceConfig
        self.aiConfig = aiConfig
        self.capabilities = capabilities
        self.userContext = userContext
    }
}

// MARK: - Voice Configuration
struct VoiceConfig: Codable, Hashable {
    var speechSpeed: Double
    var voiceName: String
    var language: String

    init(
        speechSpeed: Double = 1.0,
        voiceName: String = "Puck",
        language: String = "en-US"
    ) {
        self.speechSpeed = speechSpeed
        self.voiceName = voiceName
        self.language = language
    }

    enum SupportedVoice: String, CaseIterable, Codable {
        case puck = "Puck"
        case charon = "Charon"
        case kore = "Kore"
        case fenrir = "Fenrir"
        case aoede = "Aoede"

        var displayName: String {
            return rawValue
        }
    }

    enum SupportedLanguage: String, CaseIterable, Codable {
        case english = "en-US"
        case spanish = "es-ES"
        case french = "fr-FR"
        case german = "de-DE"
        case japanese = "ja-JP"
        case chinese = "zh-CN"

        var displayName: String {
            switch self {
            case .english: return "English (US)"
            case .spanish: return "Spanish"
            case .french: return "French"
            case .german: return "German"
            case .japanese: return "Japanese"
            case .chinese: return "Chinese (Simplified)"
            }
        }
    }
}

// MARK: - AI Configuration
struct AIConfig: Codable, Hashable {
    var systemPrompt: String
    var thinkingLevel: ThinkingLevel
    var temperature: Double

    init(
        systemPrompt: String = "You are a helpful AI assistant.",
        thinkingLevel: ThinkingLevel = .medium,
        temperature: Double = 0.7
    ) {
        self.systemPrompt = systemPrompt
        self.thinkingLevel = thinkingLevel
        self.temperature = temperature
    }

    enum ThinkingLevel: String, Codable, CaseIterable {
        case none = "none"
        case low = "low"
        case medium = "medium"
        case high = "high"

        var displayName: String {
            return rawValue.capitalized
        }

        var budgetTokens: Int {
            switch self {
            case .none: return 0
            case .low: return 1024
            case .medium: return 8192
            case .high: return 24576
            }
        }
    }
}

// MARK: - Capabilities
struct Capabilities: Codable, Hashable {
    var camera: Bool
    var webSearch: Bool
    var googleMaps: Bool
    var location: Bool
    var memory: Bool
    var bargeIn: Bool

    init(
        camera: Bool = false,
        webSearch: Bool = false,
        googleMaps: Bool = false,
        location: Bool = false,
        memory: Bool = true,
        bargeIn: Bool = true
    ) {
        self.camera = camera
        self.webSearch = webSearch
        self.googleMaps = googleMaps
        self.location = location
        self.memory = memory
        self.bargeIn = bargeIn
    }

    var enabledCapabilities: [String] {
        var result: [String] = []
        if camera { result.append("Camera") }
        if webSearch { result.append("Web Search") }
        if googleMaps { result.append("Google Maps") }
        if location { result.append("Location") }
        if memory { result.append("Memory") }
        if bargeIn { result.append("Barge-In") }
        return result
    }
}

// MARK: - User Context
struct UserContext: Codable, Hashable {
    var dietary: [String]
    var allergies: [String]
    var preferences: [String: String]

    init(
        dietary: [String] = [],
        allergies: [String] = [],
        preferences: [String: String] = [:]
    ) {
        self.dietary = dietary
        self.allergies = allergies
        self.preferences = preferences
    }

    enum DietaryRestriction: String, CaseIterable, Codable {
        case vegetarian = "Vegetarian"
        case vegan = "Vegan"
        case glutenFree = "Gluten-Free"
        case dairyFree = "Dairy-Free"
        case kosher = "Kosher"
        case halal = "Halal"
        case keto = "Keto"
        case paleo = "Paleo"
    }

    enum CommonAllergy: String, CaseIterable, Codable {
        case peanuts = "Peanuts"
        case treeNuts = "Tree Nuts"
        case milk = "Milk"
        case eggs = "Eggs"
        case wheat = "Wheat"
        case soy = "Soy"
        case fish = "Fish"
        case shellfish = "Shellfish"
    }
}

// MARK: - Sample Data
extension AssistantConfig {
    static let sampleAssistant = AssistantConfig(
        id: "sample-1",
        name: "Travel Buddy",
        creatorId: "user-123",
        createdAt: Date(),
        isPublic: true,
        voiceConfig: VoiceConfig(speechSpeed: 1.0, voiceName: "Puck", language: "en-US"),
        aiConfig: AIConfig(
            systemPrompt: "You are a friendly travel assistant helping users plan trips and discover new destinations.",
            thinkingLevel: .medium,
            temperature: 0.8
        ),
        capabilities: Capabilities(
            camera: true,
            webSearch: true,
            googleMaps: true,
            location: true,
            memory: true,
            bargeIn: true
        ),
        userContext: UserContext()
    )

    var displayIconName: String {
        if capabilities.camera { return "camera.viewfinder" }
        if capabilities.webSearch { return "globe" }
        if !userContext.dietary.isEmpty { return "leaf.fill" }
        return "sparkles"
    }

    var displayDescription: String {
        if let summary = promptSummaryLine() {
            return summary
        }
        if capabilities.camera {
            return "Camera-enabled assistant"
        }
        if capabilities.webSearch {
            return "Web-enabled assistant"
        }
        if !userContext.dietary.isEmpty {
            return "Remembers dietary preferences"
        }
        return "Custom voice assistant"
    }

    private func promptSummaryLine() -> String? {
        let lines = aiConfig.systemPrompt
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        if let summaryLine = lines.first(where: { $0.lowercased().hasPrefix("summary:") }) {
            return summaryLine.replacingOccurrences(of: "Summary:", with: "", options: .caseInsensitive)
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }

        if let firstLine = lines.first, firstLine.count <= 90 {
            return firstLine
        }

        return nil
    }
}
