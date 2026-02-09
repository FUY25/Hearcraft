//
//  Constants.swift
//  Hearcraft
//
//  Created for iOS 17+
//

import Foundation

enum Constants {
    // MARK: - API Keys
    enum API {
        static let geminiBaseURL = "https://generativelanguage.googleapis.com/v1beta"
        static let geminiModel = "gemini-2.5-flash-native-audio-preview-12-2025"
        static let geminiStructuredModel = "gemini-3-flash-preview"
    }

    // MARK: - Firebase Collections
    enum Firebase {
        static let usersCollection = "users"
        static let assistantsCollection = "assistants"
        static let publicAssistantsCollection = "publicAssistants"
    }

    // MARK: - Voice Settings
    enum Voice {
        static let defaultVoice = "Puck"
        static let defaultLanguage = "en-US"
        static let minSpeechSpeed: Double = 0.5
        static let maxSpeechSpeed: Double = 2.0
        static let defaultSpeechSpeed: Double = 1.0

        static let availableVoices = ["Puck", "Charon", "Kore", "Fenrir", "Aoede"]
    }

    // MARK: - AI Settings
    enum AI {
        static let defaultTemperature: Double = 0.7
        static let minTemperature: Double = 0.0
        static let maxTemperature: Double = 2.0

        static let defaultThinkingLevel = "medium"
        static let maxOutputTokens = 8192
    }

    // MARK: - App Settings
    enum App {
        static let appName = "Hearcraft"
        static let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        static let buildNumber = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"

        static let maxAssistantNameLength = 50
        static let maxSystemPromptLength = 10000
    }

    // MARK: - Animation Durations
    enum Animation {
        static let quick: Double = 0.2
        static let standard: Double = 0.3
        static let slow: Double = 0.5
    }

    // MARK: - Storage Keys
    enum StorageKeys {
        static let hasCompletedOnboarding = "hasCompletedOnboarding"
        static let userProfile = "userProfile"
        static let myAssistants = "myAssistants"
        static let lastSyncDate = "lastSyncDate"
    }
}
