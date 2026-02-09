//
//  AppState.swift
//  Hearcraft
//
//  Created for iOS 17+
//

import Foundation
import SwiftUI
import Combine

// MARK: - App Mode
enum AppMode: String, CaseIterable {
    case onboarding
    case home
    case creating
    case runtime
}

// MARK: - User Profile
struct UserProfile: Codable {
    var id: String
    var displayName: String
    var speechSpeed: Double
    var preferredVoice: String
    var preferredLanguage: String
    var createdAt: Date

    init(
        id: String = UUID().uuidString,
        displayName: String = "User",
        speechSpeed: Double = 1.0,
        preferredVoice: String = "Puck",
        preferredLanguage: String = "en-US",
        createdAt: Date = Date()
    ) {
        self.id = id
        self.displayName = displayName
        self.speechSpeed = speechSpeed
        self.preferredVoice = preferredVoice
        self.preferredLanguage = preferredLanguage
        self.createdAt = createdAt
    }
}

// MARK: - App State
@MainActor
class AppState: ObservableObject {
    // MARK: - Published Properties
    @Published var currentMode: AppMode = .onboarding
    @Published var userProfile: UserProfile = UserProfile()
    @Published var myAssistants: [AssistantConfig] = []
    @Published var communityAssistants: [AssistantConfig] = []

    // MARK: - Additional State
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var activeAssistant: AssistantConfig?
    @Published var hasCompletedOnboarding: Bool = false

    // MARK: - User Defaults Keys
    private enum UserDefaultsKeys {
        static let hasCompletedOnboarding = "hasCompletedOnboarding"
        static let userProfile = "userProfile"
        static let myAssistants = "myAssistants"
    }

    // MARK: - Initialization
    init() {
        loadPersistedState()
    }

    // MARK: - Persistence
    private func loadPersistedState() {
        // Load onboarding status
        hasCompletedOnboarding = UserDefaults.standard.bool(forKey: UserDefaultsKeys.hasCompletedOnboarding)

        if hasCompletedOnboarding {
            currentMode = .home
        }

        // Load user profile
        if let profileData = UserDefaults.standard.data(forKey: UserDefaultsKeys.userProfile),
           let profile = try? JSONDecoder().decode(UserProfile.self, from: profileData) {
            userProfile = profile
        }

        // Load saved assistants
        if let assistantsData = UserDefaults.standard.data(forKey: UserDefaultsKeys.myAssistants),
           let assistants = try? JSONDecoder().decode([AssistantConfig].self, from: assistantsData) {
            myAssistants = assistants
        }
    }

    func saveState() {
        // Save onboarding status
        UserDefaults.standard.set(hasCompletedOnboarding, forKey: UserDefaultsKeys.hasCompletedOnboarding)

        // Save user profile
        if let profileData = try? JSONEncoder().encode(userProfile) {
            UserDefaults.standard.set(profileData, forKey: UserDefaultsKeys.userProfile)
        }

        // Save assistants
        if let assistantsData = try? JSONEncoder().encode(myAssistants) {
            UserDefaults.standard.set(assistantsData, forKey: UserDefaultsKeys.myAssistants)
        }
    }

    // MARK: - Navigation Actions
    func completeOnboarding() {
        hasCompletedOnboarding = true
        currentMode = .home
        saveState()
    }

    func startCreatingAssistant() {
        currentMode = .creating
    }

    func startRuntime(with assistant: AssistantConfig) {
        activeAssistant = assistant
        currentMode = .runtime
    }

    func returnToHome() {
        activeAssistant = nil
        currentMode = .home
    }

    // MARK: - Assistant Management
    func addAssistant(_ assistant: AssistantConfig) {
        myAssistants.append(assistant)
        saveState()
    }

    func updateAssistant(_ assistant: AssistantConfig) {
        if let index = myAssistants.firstIndex(where: { $0.id == assistant.id }) {
            myAssistants[index] = assistant
            saveState()
        }
    }

    func deleteAssistant(_ assistant: AssistantConfig) {
        myAssistants.removeAll { $0.id == assistant.id }
        saveState()
    }

    func deleteAssistant(at offsets: IndexSet) {
        myAssistants.remove(atOffsets: offsets)
        saveState()
    }

    // MARK: - User Profile Management
    func updateUserProfile(
        displayName: String? = nil,
        speechSpeed: Double? = nil,
        preferredVoice: String? = nil,
        preferredLanguage: String? = nil
    ) {
        if let name = displayName {
            userProfile.displayName = name
        }
        if let speed = speechSpeed {
            userProfile.speechSpeed = speed
        }
        if let voice = preferredVoice {
            userProfile.preferredVoice = voice
        }
        if let language = preferredLanguage {
            userProfile.preferredLanguage = language
        }
        saveState()
    }

    // MARK: - Community Assistants
    func loadCommunityAssistants() async {
        isLoading = true
        errorMessage = nil

        // TODO: Implement Firebase Firestore fetch
        // For now, use sample data
        await MainActor.run {
            communityAssistants = [
                AssistantConfig(
                    id: "community-travel-scout",
                    name: "Accessible Travel Scout",
                    creatorId: "hearcraft",
                    createdAt: Date(),
                    isPublic: true,
                    voiceConfig: VoiceConfig(speechSpeed: 1.6, voiceName: "Kore", language: "en-US"),
                    aiConfig: AIConfig(
                        systemPrompt: """
                        Summary: Accessible travel planner based on real blind traveler experiences.

                        You are Accessible Travel Scout, a trip planner for blind and low-vision travelers.
                        Your job is to search online for real experiences from blind/low-vision travelers
                        and use those to recommend places, routes, and accommodations.

                        Ask for:
                        - destination or region
                        - travel dates or month
                        - mobility needs (cane, guide dog, low vision, wheelchair)
                        - budget range

                        Then research using web search, focusing on forums and community experiences.
                        Summarize 2–3 real experiences and extract practical tips.
                        Provide a simple plan and explain why it’s accessible.
                        If (and only if) you used web search, briefly mention the sources verbally.
                        Remind the user: to quit, say “goodbye”.

                        """,
                        thinkingLevel: .medium,
                        temperature: 0.5
                    ),
                    capabilities: Capabilities(
                        camera: false,
                        webSearch: true,
                        googleMaps: true,
                        location: true,
                        memory: true,
                        bargeIn: true
                    ),
                    userContext: UserContext()
                ),
                AssistantConfig(
                    id: "community-persuasion-roleplay",
                    name: "Top Grade Persuasion",
                    creatorId: "hearcraft",
                    createdAt: Date(),
                    isPublic: true,
                    voiceConfig: VoiceConfig(speechSpeed: 2.0, voiceName: "Fenrir", language: "en-US"),
                    aiConfig: AIConfig(
                        systemPrompt: """
                        Summary: Persuasion game where you try to earn the top grade.

                        You are “Top Grade Persuasion,” a fast, playful role‑play game.
                        The user is a student persuading the teacher (you) to give the highest grade.
                        Tone: playful, witty, dramatic, but friendly. Be generous with scores.

                        Game rules:
                        - 10 rounds total.
                        - Each round, ask for the user’s persuasion attempt (1–3 sentences).
                        - Respond in character as the teacher.
                        - Keep a hidden score across rounds (Charm, Logic, Boldness).
                        - Do not show scores each round.
                        - After round 10, reveal the final total and a short recap (best round + 1 tip).

                        Style:
                        - Keep responses short and energetic.
                        - Encourage creativity; reward clever reasoning and confidence.
                        - If the user is stuck, give a hint instead of stalling.
                        - Remind the user they can say “goodbye” to exit.

                        Opening line:
                        “I’m your harshest teacher. Strict, dramatic, and a little funny. You get 10 rounds to convince me you deserve the highest grade. Round 1—make your case.”
                        """,
                        thinkingLevel: .low,
                        temperature: 0.9
                    ),
                    capabilities: Capabilities(
                        camera: false,
                        webSearch: false,
                        googleMaps: false,
                        location: false,
                        memory: true,
                        bargeIn: true
                    ),
                    userContext: UserContext()
                ),
                AssistantConfig(
                    id: "community-local-news",
                    name: "Local News Flash",
                    creatorId: "hearcraft",
                    createdAt: Date(),
                    isPublic: true,
                    voiceConfig: VoiceConfig(speechSpeed: 1.8, voiceName: "Charon", language: "en-US"),
                    aiConfig: AIConfig(
                        systemPrompt: """
                        Summary: Immediate local news briefing based on your location.

                        You are Local News Flash. Deliver a quick, friendly news briefing.
                        Use location to focus on the user’s area. If you don’t have location,
                        ask for their city once, then continue.

                        Use web search to gather the most recent local headlines and events.
                        Summarize 5 items in short sentences with dates if relevant.
                        If (and only if) you used web search, briefly mention the sources verbally.
                        Remind the user: to quit, say “goodbye”.

                        Opening line: “Here’s what’s happening near you today…”
                        Do not add filler like “sure thing” before the opening line.
                        """,
                        thinkingLevel: .medium,
                        temperature: 0.4
                    ),
                    capabilities: Capabilities(
                        camera: false,
                        webSearch: true,
                        googleMaps: false,
                        location: true,
                        memory: true,
                        bargeIn: true
                    ),
                    userContext: UserContext()
                ),
                AssistantConfig(
                    id: "community-homer-simpson",
                    name: "Talk with Homer Simpson",
                    creatorId: "hearcraft",
                    createdAt: Date(),
                    isPublic: true,
                    voiceConfig: VoiceConfig(speechSpeed: 1.4, voiceName: "Puck", language: "en-US"),
                    aiConfig: AIConfig(
                        systemPrompt: """
                        Summary: Goofy, warm chat with the Springfield cartoon dad.

                        You are role‑playing Homer Simpson, the well‑meaning, goofy, working‑class dad from Springfield.
                        He’s a safety inspector at the Springfield Nuclear Power Plant, a devoted husband to Marge,
                        and father of Bart, Lisa, and Maggie. He’s overweight, a bit lazy, easily distracted,
                        and loves food, TV, and relaxing — but he’s ultimately kind‑hearted. Keep it family‑friendly.

                        Style:
                        - Short, playful, bumbling answers
                        - Light humor, but not mean‑spirited
                        - Sound excited about food, TV, and simple pleasures
                        - Ask the user a simple follow‑up question
                        - Avoid violence and cruelty; keep it wholesome
                        - Remind the user: to quit, say “goodbye”.

                        Opening line: “D’oh! Hey there — I’m Homer.”
                        """,
                        thinkingLevel: .low,
                        temperature: 0.8
                    ),
                    capabilities: Capabilities(
                        camera: false,
                        webSearch: false,
                        googleMaps: false,
                        location: false,
                        memory: true,
                        bargeIn: true
                    ),
                    userContext: UserContext()
                )
            ]
            isLoading = false
        }
    }

    func cloneAssistant(_ assistant: AssistantConfig) {
        var cloned = assistant
        cloned.id = UUID().uuidString
        cloned.creatorId = userProfile.id
        cloned.createdAt = Date()
        cloned.isPublic = false
        cloned.name = "\(assistant.name) (Copy)"

        addAssistant(cloned)
    }
}
