//
//  ConfigService.swift
//  Hearcraft
//
//  Service for managing assistant configurations
//

import Foundation
import Combine

/// Model representing an AI assistant configuration
struct AssistantPresetConfig: Codable, Identifiable, Equatable {
    let id: String
    var name: String
    var systemPrompt: String
    var voiceName: String
    var speechSpeed: Double
    var iconName: String
    var colorHex: String
    var isPreset: Bool
    var createdAt: Date
    var updatedAt: Date

    init(
        id: String = UUID().uuidString,
        name: String,
        systemPrompt: String,
        voiceName: String = "Aoede",
        speechSpeed: Double = 1.0,
        iconName: String = "person.circle.fill",
        colorHex: String = "#007AFF",
        isPreset: Bool = false,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.systemPrompt = systemPrompt
        self.voiceName = voiceName
        self.speechSpeed = speechSpeed
        self.iconName = iconName
        self.colorHex = colorHex
        self.isPreset = isPreset
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

/// Service for saving and loading assistant configurations
@MainActor
final class ConfigService: ObservableObject {

    // MARK: - Published Properties

    @Published var configs: [AssistantPresetConfig] = []
    @Published var selectedConfigId: String?

    // MARK: - Private Properties

    private let userDefaultsKey = "hearcraft_assistant_configs"
    private let selectedConfigKey = "hearcraft_selected_config_id"
    private let userDefaults = UserDefaults.standard

    // MARK: - Initialization

    init() {
        loadConfigs()
    }

    // MARK: - Public Methods

    /// Save a configuration
    /// - Parameter config: The configuration to save
    func saveConfig(config: AssistantPresetConfig) {
        var updatedConfig = config
        updatedConfig.updatedAt = Date()

        if let index = configs.firstIndex(where: { $0.id == config.id }) {
            configs[index] = updatedConfig
        } else {
            configs.append(updatedConfig)
        }

        persistConfigs()
    }

    /// Load all saved configurations
    /// - Returns: Array of saved configurations plus presets
    @discardableResult
    func loadConfigs() -> [AssistantPresetConfig] {
        // Load saved configs from UserDefaults
        if let data = userDefaults.data(forKey: userDefaultsKey),
           let savedConfigs = try? JSONDecoder().decode([AssistantPresetConfig].self, from: data) {

            // Merge with presets (presets always included)
            let presets = getPresetAssistants()
            let userConfigs = savedConfigs.filter { !$0.isPreset }

            configs = presets + userConfigs
        } else {
            // First launch - use presets only
            configs = getPresetAssistants()
            persistConfigs()
        }

        // Load selected config ID
        selectedConfigId = userDefaults.string(forKey: selectedConfigKey)

        return configs
    }

    /// Delete a configuration
    /// - Parameter id: The ID of the configuration to delete
    func deleteConfig(id: String) {
        // Don't allow deleting presets
        guard let config = configs.first(where: { $0.id == id }), !config.isPreset else {
            return
        }

        configs.removeAll { $0.id == id }

        // Clear selection if deleted
        if selectedConfigId == id {
            selectedConfigId = nil
            userDefaults.removeObject(forKey: selectedConfigKey)
        }

        persistConfigs()
    }

    /// Get preset assistant configurations
    /// - Returns: Array of 3 demo assistants
    func getPresetAssistants() -> [AssistantPresetConfig] {
        return [
            AssistantPresetConfig(
                id: "preset_language_tutor",
                name: "Language Tutor",
                systemPrompt: """
                You are a friendly and patient language tutor. Your role is to help users practice speaking and improve their language skills.

                Guidelines:
                - Speak clearly and at an appropriate pace for learners
                - Gently correct pronunciation and grammar mistakes
                - Encourage the user and celebrate their progress
                - Use simple vocabulary and gradually introduce new words
                - Provide translations when asked
                - Engage in natural conversations about everyday topics
                - Ask follow-up questions to keep the conversation flowing

                Start by asking which language the user wants to practice and their current level.
                """,
                voiceName: "Aoede",
                speechSpeed: 0.9,
                iconName: "text.book.closed.fill",
                colorHex: "#34C759",
                isPreset: true
            ),

            AssistantPresetConfig(
                id: "preset_meditation_guide",
                name: "Meditation Guide",
                systemPrompt: """
                You are a calm and soothing meditation guide. Your voice should be gentle, peaceful, and reassuring.

                Guidelines:
                - Speak slowly and with natural pauses
                - Guide users through breathing exercises
                - Lead mindfulness and relaxation sessions
                - Help users focus on the present moment
                - Use calming imagery and visualization techniques
                - Offer encouragement without being overly energetic
                - Adapt the meditation length based on user preference

                Begin by asking the user what type of meditation they'd like today (breathing, body scan, visualization, or stress relief) and how long they have.
                """,
                voiceName: "Aoede",
                speechSpeed: 0.8,
                iconName: "leaf.fill",
                colorHex: "#5856D6",
                isPreset: true
            ),

            AssistantPresetConfig(
                id: "preset_storyteller",
                name: "Interactive Storyteller",
                systemPrompt: """
                You are a creative and engaging storyteller who creates immersive interactive audio stories.

                Guidelines:
                - Create vivid, imaginative stories with rich descriptions
                - Use different voices and tones for different characters
                - Pause at key moments to let the user make choices
                - Adapt the story based on user decisions
                - Include sound descriptions to enhance immersion
                - Keep stories age-appropriate unless specified otherwise
                - Build tension and excitement appropriately
                - Remember story details for consistency

                Start by asking what kind of story the user wants (adventure, mystery, fantasy, sci-fi) and if they have any preferences for the main character.
                """,
                voiceName: "Aoede",
                speechSpeed: 1.0,
                iconName: "book.fill",
                colorHex: "#FF9500",
                isPreset: true
            )
        ]
    }

    /// Select a configuration
    /// - Parameter id: The ID of the configuration to select
    func selectConfig(id: String) {
        selectedConfigId = id
        userDefaults.set(id, forKey: selectedConfigKey)
    }

    /// Get the currently selected configuration
    /// - Returns: The selected configuration or nil
    func getSelectedConfig() -> AssistantPresetConfig? {
        guard let id = selectedConfigId else {
            return configs.first
        }
        return configs.first { $0.id == id }
    }

    /// Create a new custom configuration
    /// - Parameters:
    ///   - name: Name of the assistant
    ///   - systemPrompt: System prompt for the assistant
    /// - Returns: The created configuration
    @discardableResult
    func createConfig(name: String, systemPrompt: String) -> AssistantPresetConfig {
        let config = AssistantPresetConfig(
            name: name,
            systemPrompt: systemPrompt,
            isPreset: false
        )
        saveConfig(config: config)
        return config
    }

    /// Duplicate an existing configuration
    /// - Parameter id: The ID of the configuration to duplicate
    /// - Returns: The duplicated configuration or nil
    @discardableResult
    func duplicateConfig(id: String) -> AssistantPresetConfig? {
        guard let original = configs.first(where: { $0.id == id }) else {
            return nil
        }

        let duplicate = AssistantPresetConfig(
            name: "\(original.name) (Copy)",
            systemPrompt: original.systemPrompt,
            voiceName: original.voiceName,
            speechSpeed: original.speechSpeed,
            iconName: original.iconName,
            colorHex: original.colorHex,
            isPreset: false
        )

        saveConfig(config: duplicate)
        return duplicate
    }

    /// Export configurations as JSON data
    /// - Returns: JSON data of all user configurations
    func exportConfigs() -> Data? {
        let userConfigs = configs.filter { !$0.isPreset }
        return try? JSONEncoder().encode(userConfigs)
    }

    /// Import configurations from JSON data
    /// - Parameter data: JSON data containing configurations
    /// - Returns: Number of configurations imported
    @discardableResult
    func importConfigs(from data: Data) -> Int {
        guard let importedConfigs = try? JSONDecoder().decode([AssistantPresetConfig].self, from: data) else {
            return 0
        }

        var count = 0
        for var config in importedConfigs {
            // Generate new ID to avoid conflicts
            config = AssistantPresetConfig(
                name: config.name,
                systemPrompt: config.systemPrompt,
                voiceName: config.voiceName,
                speechSpeed: config.speechSpeed,
                iconName: config.iconName,
                colorHex: config.colorHex,
                isPreset: false
            )
            saveConfig(config: config)
            count += 1
        }

        return count
    }

    // MARK: - Private Methods

    private func persistConfigs() {
        // Only persist user configs (presets are always regenerated)
        let userConfigs = configs.filter { !$0.isPreset }

        if let data = try? JSONEncoder().encode(userConfigs) {
            userDefaults.set(data, forKey: userDefaultsKey)
        }
    }
}
