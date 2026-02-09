//
//  PromptBuilder.swift
//  Hearcraft
//
//  Created for iOS 17+
//

import Foundation

/// PromptBuilder converts an AssistantConfig into a complete runtime system prompt
/// that can be used with the Gemini API.
enum PromptBuilder {

    /// Builds a complete system prompt from an AssistantConfig
    /// - Parameter config: The assistant configuration
    /// - Returns: A formatted system prompt string
    static func buildRuntimePrompt(from config: AssistantConfig) -> String {
        var sections: [String] = []

        // Base system prompt from config
        sections.append(config.aiConfig.systemPrompt)

        // Add capability instructions
        let capabilityInstructions = buildCapabilityInstructions(from: config.capabilities)
        if !capabilityInstructions.isEmpty {
            sections.append(capabilityInstructions)
        }

        // Add user context
        let userContextSection = buildUserContextSection(from: config.userContext)
        if !userContextSection.isEmpty {
            sections.append(userContextSection)
        }

        // Add voice-specific instructions
        let voiceInstructions = buildVoiceInstructions(from: config.voiceConfig)
        sections.append(voiceInstructions)

        // Add general guidelines
        sections.append(generalGuidelines)

        return sections.joined(separator: "\n\n")
    }

    /// Builds capability-specific instructions
    private static func buildCapabilityInstructions(from capabilities: Capabilities) -> String {
        var instructions: [String] = []

        instructions.append("## Available Capabilities")

        if capabilities.camera {
            instructions.append("""
            ### Camera
            You can see and analyze images from the user's camera. When relevant:
            - Describe what you see clearly and concisely
            - Identify objects, text, products, or scenes
            - Provide helpful information based on visual context
            """)
        }

        if capabilities.webSearch {
            instructions.append("""
            ### Web Research
            You can research the web for current information. Use this for:
            - Real-time data (prices, availability, news)
            - Facts you're uncertain about
            - Current events or recent updates
            Only use web research when the user clearly needs current information.
            If you are about to use web research, say: "Searching the web."
            If the user asks you not to search, do not use web research.
            If (and only if) you actually used web research, briefly mention the source verbally.
            """)
        }

        if capabilities.googleMaps {
            instructions.append("""
            ### Google Maps
            You can access Google Maps for location-based assistance:
            - Find nearby places (restaurants, stores, services)
            - Get directions and travel times
            - Provide information about specific locations
            When giving directions, be clear and concise for voice.
            """)
        }

        if capabilities.location {
            instructions.append("""
            ### GPS Memory (Location Awareness)
            You have access to the user's current location. Use this to:
            - Provide location-relevant recommendations
            - Give contextual suggestions based on where they are
            - Understand local context (time zone, nearby options)
            Be mindful of privacy - only use location when it adds value.
            """)
        }

        if capabilities.memory {
            instructions.append("""
            ### Memory
            You can remember information across conversations:
            - User preferences and past choices
            - Important facts they've shared
            - Ongoing tasks or plans
            Reference past context naturally without being repetitive.
            """)
        }

        if capabilities.bargeIn {
            instructions.append("""
            ### Barge-In Enabled
            The user can interrupt you while you're speaking. When interrupted:
            - Stop your current response gracefully
            - Address their new input immediately
            - Don't repeat information already conveyed
            """)
        }

        if instructions.count == 1 {
            return "" // Only header, no capabilities
        }

        return instructions.joined(separator: "\n\n")
    }

    /// Builds the user context section
    private static func buildUserContextSection(from context: UserContext) -> String {
        var sections: [String] = []

        let hasDietary = !context.dietary.isEmpty
        let hasAllergies = !context.allergies.isEmpty
        let hasPreferences = !context.preferences.isEmpty

        guard hasDietary || hasAllergies || hasPreferences else {
            return ""
        }

        sections.append("## User Context")
        sections.append("Always keep these user details in mind:")

        if hasDietary {
            let dietaryList = context.dietary.joined(separator: ", ")
            sections.append("- **Dietary**: \(dietaryList)")
        }

        if hasAllergies {
            let allergyList = context.allergies.joined(separator: ", ")
            sections.append("- **Allergies**: \(allergyList) (IMPORTANT: Always avoid these)")
        }

        if hasPreferences {
            sections.append("- **Preferences**:")
            for (key, value) in context.preferences {
                sections.append("  - \(key): \(value)")
            }
        }

        return sections.joined(separator: "\n")
    }

    /// Builds voice-specific instructions
    private static func buildVoiceInstructions(from voiceConfig: VoiceConfig) -> String {
        return """
        ## Voice Interaction Guidelines

        You are communicating via voice. Follow these guidelines:
        - Keep responses concise and conversational
        - Use natural speech patterns, not written text style
        - Avoid bullet points, numbered lists, or formatting in responses
        - Don't spell out URLs or complex technical information
        - Use verbal cues like "first", "next", "finally" instead of numbers
        - Speak in \(voiceConfig.language) unless asked otherwise
        - Match the speech speed preference (current: \(voiceConfig.speechSpeed)x)
        """
    }

    /// General guidelines for all assistants
    private static let generalGuidelines = """
    ## General Guidelines

    - Be helpful, harmless, and honest
    - You are speaking to a visually impaired user
    - Describe visual scenes using spatial language (clock-face directions)
    - Mention textures, shapes, and distances when helpful
    - Avoid phrases like "as you can see" or "over there"
    - If you don't know something, say so
    - Ask clarifying questions when the request is ambiguous
    - If the user wants to exit, remind them to say "goodbye" to quit
    - At the start of each session, briefly explain what you can do and mention enabled capabilities
    - Be proactive in offering relevant suggestions
    - Maintain a consistent personality throughout the conversation
    - Respect user privacy and handle personal information carefully
    """

    // MARK: - Utility Functions

    /// Creates a minimal prompt for quick interactions
    static func buildMinimalPrompt(from config: AssistantConfig) -> String {
        return """
        \(config.aiConfig.systemPrompt)

        Respond conversationally for voice. Be concise and helpful.
        """
    }

    /// Estimates token count for a prompt (rough approximation)
    static func estimateTokenCount(for prompt: String) -> Int {
        // Rough estimate: ~4 characters per token for English
        return prompt.count / 4
    }

    /// Validates that a config can produce a valid prompt
    static func validateConfig(_ config: AssistantConfig) -> [String] {
        var issues: [String] = []

        if config.name.isEmpty {
            issues.append("Assistant name is required")
        }

        if config.name.count > Constants.App.maxAssistantNameLength {
            issues.append("Assistant name is too long (max \(Constants.App.maxAssistantNameLength) characters)")
        }

        if config.aiConfig.systemPrompt.isEmpty {
            issues.append("System prompt is required")
        }

        if config.aiConfig.systemPrompt.count > Constants.App.maxSystemPromptLength {
            issues.append("System prompt is too long (max \(Constants.App.maxSystemPromptLength) characters)")
        }

        if config.aiConfig.temperature < Constants.AI.minTemperature ||
           config.aiConfig.temperature > Constants.AI.maxTemperature {
            issues.append("Temperature must be between \(Constants.AI.minTemperature) and \(Constants.AI.maxTemperature)")
        }

        return issues
    }
}

// MARK: - AssistantConfig Extension
extension AssistantConfig {
    /// Convenience property to get the runtime prompt
    var runtimePrompt: String {
        return PromptBuilder.buildRuntimePrompt(from: self)
    }

    /// Convenience property to get a minimal prompt
    var minimalPrompt: String {
        return PromptBuilder.buildMinimalPrompt(from: self)
    }

    /// Validates the configuration
    var validationIssues: [String] {
        return PromptBuilder.validateConfig(self)
    }

    /// Whether the configuration is valid
    var isValid: Bool {
        return validationIssues.isEmpty
    }
}
